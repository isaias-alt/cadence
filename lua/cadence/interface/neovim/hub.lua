local workspace_mod = require("cadence.interface.neovim.workspace")
local key_notation = require("cadence.core.key_notation")

local M = {}

local menu_hl_ns = vim.api.nvim_create_namespace("cadence_hub_menu")
local result_hl_ns = vim.api.nvim_create_namespace("cadence_hub_result")
local target_hl_ns = vim.api.nvim_create_namespace("cadence_hub_target")
local instance_counter = 0

local TABS = {
  { id = "exercises", label = "[1] Exercises" },
  { id = "curriculum", label = "[2] Curriculum" },
  { id = "progress", label = "[3] Progress" },
  { id = "environment", label = "[4] Environment" },
}

local STATUS_LABEL = {
  successful = "SUCCESSFUL",
  partially_successful = "PARTIALLY SUCCESSFUL",
  inconclusive = "INCONCLUSIVE",
  unsuccessful = "UNSUCCESSFUL",
}

local STATUS_HL = {
  successful = "DiagnosticOk",
  partially_successful = "DiagnosticWarn",
  inconclusive = "DiagnosticWarn",
  unsuccessful = "DiagnosticError",
}

local function create_readonly_buf()
  local buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_set_option_value("buftype", "nofile", { buf = buf })
  vim.api.nvim_set_option_value("bufhidden", "hide", { buf = buf })
  vim.api.nvim_set_option_value("swapfile", false, { buf = buf })
  vim.api.nvim_set_option_value("modeline", false, { buf = buf })
  vim.api.nvim_set_option_value("modifiable", false, { buf = buf })
  return buf
end

local function write_readonly(buf, ns, lines, highlights)
  if not buf or not vim.api.nvim_buf_is_valid(buf) then
    return
  end
  vim.api.nvim_set_option_value("modifiable", true, { buf = buf })
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  for _, hl in ipairs(highlights or {}) do
    local text = lines[hl.line + 1] or ""
    if hl.line >= 0 and hl.line < #lines then
      local start_col = hl.start_col or 0
      local end_col = math.min(hl.end_col or #text, #text)
      pcall(vim.api.nvim_buf_set_extmark, buf, ns, hl.line, start_col, {
        end_col = end_col,
        hl_group = hl.hl_group,
      })
    end
  end
  vim.api.nvim_set_option_value("modifiable", false, { buf = buf })
end

local function lines_match_exact(a, b)
  if type(a) ~= "table" or type(b) ~= "table" or #a ~= #b then
    return false
  end
  for i = 1, #a do
    if a[i] ~= b[i] then
      return false
    end
  end
  return true
end

local function exercise_badge(stats)
  if stats and stats.successful > 0 then
    return "[x]", "DiagnosticOk"
  end
  if stats and stats.attempts > 0 then
    return "[~]", "DiagnosticWarn"
  end
  return "[ ]", "Comment"
end

local function topic_badge(status)
  if status == "completed" then
    return "[x]", "DiagnosticOk"
  end
  if status == "skippable" then
    return "[s]", "DiagnosticInfo"
  end
  if status == "in_progress" then
    return "[~]", "DiagnosticWarn"
  end
  return "[ ]", "Comment"
end

local function render_tab_bar(active_tab)
  local parts = {}
  local highlights = {}
  local col = 0
  for i, tab in ipairs(TABS) do
    if i > 1 then
      table.insert(parts, "   ")
      col = col + 3
    end
    table.insert(parts, tab.label)
    table.insert(highlights, {
      line = 0,
      start_col = col,
      end_col = col + #tab.label,
      hl_group = tab.id == active_tab and "Title" or "Comment",
    })
    col = col + #tab.label
  end
  return table.concat(parts), highlights
end

local function add_line(lines, highlights, text, hl_group)
  table.insert(lines, text)
  if hl_group then
    table.insert(highlights, { line = #lines - 1, hl_group = hl_group })
  end
end

function M.new(cadence, hub_opts)
  hub_opts = hub_opts or {}
  local on_close_callback = hub_opts.on_close
  local ws = nil
  local menu_buf = nil
  local result_buf = nil
  local menu_aug = nil
  local mode = "closed"
  local active_tab = "exercises"
  local line_entries = {}
  local result_actions = {}
  local last_selected_exercise_id = nil
  local last_selected_topic = nil
  local last_exercise_id = nil
  local last_live_status_text = nil
  local closing_workspace = false
  local suppress_on_close = false

  local hub = {}

  local function format_practice_controls()
    local km = cadence.keymaps()
    local check_hint = km.check or ":CadenceCheck"
    local hint_key = km.hint or ":CadenceHint"
    local retry_key = km.retry or ":CadenceRetry"
    local cancel_key = km.cancel or ":CadenceCancel"
    return string.format("Check %s | Hint %s | Retry %s | Back %s", check_hint, hint_key, retry_key, cancel_key)
  end

  local function render_exercise_preview(exercise_id)
    local ex = nil
    for _, item in ipairs(cadence.list_exercises()) do
      if item.id == exercise_id then
        ex = item
        break
      end
    end
    if not ex then
      ws:set_right_content({ "Select an exercise and press <CR> to start." }, {
        { line = 0, hl_group = "Comment" },
      }, { title = "Preview", footer = "" })
      return
    end

    local stats = cadence.exercise_stats(ex.id)
    local attempts = cadence.attempts(ex.id)
    local best_score = nil
    for _, a in ipairs(attempts) do
      if type(a.score) == "number" and (best_score == nil or a.score > best_score) then
        best_score = a.score
      end
    end

    local lines = {}
    local hls = {}
    add_line(lines, hls, ex.title, "Title")
    add_line(
      lines,
      hls,
      string.format("%s  |  %s  |  diff %d/5  |  id: %s", ex.topic, ex.evaluation_mode, ex.difficulty, ex.id),
      "Comment"
    )
    add_line(lines, hls, "")

    add_line(lines, hls, "OBJECTIVE", "Title")
    add_line(lines, hls, ex.description ~= "" and ex.description or "Achieve the target state.")
    add_line(lines, hls, "")

    add_line(lines, hls, "INITIAL", "Title")
    for _, l in ipairs(ex.initial_state.lines) do
      add_line(lines, hls, "  " .. l, "Comment")
    end
    add_line(lines, hls, "")

    add_line(lines, hls, "TARGET", "Title")
    for _, l in ipairs(ex.target_state.lines) do
      add_line(lines, hls, "  " .. l, "DiagnosticOk")
    end
    if ex.target_state.cursor then
      add_line(
        lines,
        hls,
        string.format("  Cursor: line %d, col %d", ex.target_state.cursor[1], ex.target_state.cursor[2]),
        "DiagnosticInfo"
      )
    end
    if ex.target_state.fold_closed_at then
      add_line(lines, hls, "  Fold closed at line " .. tostring(ex.target_state.fold_closed_at), "DiagnosticInfo")
    end
    if ex.target_state.fold_open_at then
      add_line(lines, hls, "  Fold open at line " .. tostring(ex.target_state.fold_open_at), "DiagnosticInfo")
    end
    if ex.target_state.window_count then
      add_line(lines, hls, "  Windows: " .. tostring(ex.target_state.window_count), "DiagnosticInfo")
    end
    if ex.target_state.active_window_lines then
      add_line(lines, hls, "  Active split: " .. ex.target_state.active_window_lines[1], "DiagnosticInfo")
    end
    if ex.target_state.active_buffer_lines then
      add_line(lines, hls, "  Active buffer: " .. ex.target_state.active_buffer_lines[1], "DiagnosticInfo")
    end
    if ex.target_state.tab_count then
      add_line(lines, hls, "  Tabs: " .. tostring(ex.target_state.tab_count), "DiagnosticInfo")
    end
    if ex.target_state.active_tab_lines then
      add_line(lines, hls, "  Active tab: " .. ex.target_state.active_tab_lines[1], "DiagnosticInfo")
    end
    add_line(lines, hls, "")

    local key_notes = key_notation.for_exercise(ex)
    if #key_notes > 0 then
      add_line(lines, hls, "KEYS", "Title")
      for _, entry in ipairs(key_notes) do
        add_line(lines, hls, string.format("  %s = %s", entry.token, entry.label), "DiagnosticInfo")
      end
      add_line(lines, hls, "")
    end

    add_line(lines, hls, "HISTORY", "Title")
    if stats.attempts == 0 then
      add_line(lines, hls, "  Not attempted yet.", "Comment")
    else
      local score_part = best_score and string.format(" | best %d/100", best_score) or ""
      add_line(
        lines,
        hls,
        string.format(
          "  Attempts: %d | Clean: %d | Last: %s%s",
          stats.attempts,
          stats.successful,
          tostring(stats.last_status),
          score_part
        )
      )
    end

    ws:set_right_content(lines, hls, {
      title = "Preview: " .. ex.id,
      footer = "<CR> Start",
    })
  end

  local function render_topic_preview(topic)
    local overview = cadence.curriculum()
    local topic_info = nil
    for _, item in ipairs(overview) do
      if item.topic == topic then
        topic_info = item
        break
      end
    end
    if not topic_info then
      return
    end

    local lines = {}
    local hls = {}
    add_line(lines, hls, topic_info.topic, "Title")
    add_line(
      lines,
      hls,
      string.format(
        "Stage: %s | Status: %s | Completed: %d/%d",
        topic_info.optional and "optional" or topic_info.stage,
        topic_info.status,
        topic_info.completed_exercises,
        topic_info.total_exercises
      ),
      "Comment"
    )
    if #topic_info.prerequisites > 0 then
      add_line(
        lines,
        hls,
        "Prerequisites: " .. table.concat(topic_info.prerequisites, ", "),
        topic_info.prerequisites_met and "DiagnosticOk" or "DiagnosticWarn"
      )
    end
    add_line(lines, hls, "")
    add_line(lines, hls, "EXERCISES", "Title")
    for _, ex in ipairs(cadence.list_exercises({ topic = topic })) do
      local badge, badge_hl = exercise_badge(cadence.exercise_stats(ex.id))
      local row = #lines
      table.insert(lines, string.format("  %s %s (%s)", badge, ex.title, ex.id))
      table.insert(hls, { line = row, start_col = 2, end_col = 5, hl_group = badge_hl })
    end

    ws:set_right_content(lines, hls, {
      title = "Topic: " .. topic,
      footer = "<CR> Practice topic",
    })
  end

  local function render_progress_preview()
    local attempts = cadence.attempts()
    local lines = {}
    local hls = {}
    add_line(lines, hls, "RECENT ATTEMPTS", "Title")
    add_line(lines, hls, "")
    if #attempts == 0 then
      add_line(lines, hls, "  No attempts recorded yet.", "Comment")
    else
      local limit = math.max(1, #attempts - 14)
      for i = #attempts, limit, -1 do
        local a = attempts[i]
        local score_txt = type(a.score) == "number" and string.format(" %d/100", a.score) or ""
        add_line(
          lines,
          hls,
          string.format("  #%d %s  [%s]%s (%s)", a.attempt_id, a.exercise_id, a.status, score_txt, a.evidence_confidence),
          STATUS_HL[a.status]
        )
      end
    end
    ws:set_right_content(lines, hls, {
      title = "Attempt History",
      footer = "R Review",
    })
  end

  local function render_environment_preview()
    local report = cadence.inspect_environment()
    local lines = {}
    local hls = {}
    add_line(lines, hls, "KEYMAP COMPATIBILITY", "Title")
    add_line(lines, hls, "")
    add_line(lines, hls, "Cadence never overwrites your Neovim keymaps.")
    add_line(lines, hls, "RHS and expr mappings are expanded automatically.")
    add_line(lines, hls, "Lua callback mappings are opaque unless declared.")
    add_line(lines, hls, "")
    if report.undeclared_opaque_count > 0 then
      add_line(
        lines,
        hls,
        string.format("%d undeclared opaque callback conflict(s) detected.", report.undeclared_opaque_count),
        "DiagnosticWarn"
      )
      add_line(lines, hls, "Declare them in setup({ semantic_mappings = { ... } }).", "Comment")
    else
      add_line(lines, hls, "No undeclared opaque conflicts on core keys.", "DiagnosticOk")
    end
    add_line(lines, hls, "")
    add_line(lines, hls, "KEY NOTATION", "Title")
    for _, line in ipairs(key_notation.reference_lines()) do
      add_line(lines, hls, "  " .. line, "Comment")
    end
    ws:set_right_content(lines, hls, {
      title = "Environment Notes",
      footer = "",
    })
  end

  local function update_menu_preview()
    if mode ~= "menu" or not ws or not ws:is_open() then
      return
    end
    if active_tab == "progress" then
      render_progress_preview()
      return
    end
    if active_tab == "environment" then
      render_environment_preview()
      return
    end
    local cursor = vim.api.nvim_win_get_cursor(ws:left_win())
    local entry = line_entries[cursor[1]]
    if not entry then
      if active_tab == "exercises" then
        render_exercise_preview(last_selected_exercise_id)
      elseif active_tab == "curriculum" and last_selected_topic then
        render_topic_preview(last_selected_topic)
      end
      return
    end
    if entry.kind == "exercise" then
      last_selected_exercise_id = entry.id
      render_exercise_preview(entry.id)
    elseif entry.kind == "topic" then
      last_selected_topic = entry.topic
      render_topic_preview(entry.topic)
    end
  end

  local function render_menu_tab()
    if not ws or not ws:is_open() then
      return
    end
    line_entries = {}
    local lines = {}
    local hls = {}

    local tab_line, tab_hls = render_tab_bar(active_tab)
    table.insert(lines, tab_line)
    for _, h in ipairs(tab_hls) do
      table.insert(hls, h)
    end
    add_line(lines, hls, string.rep("-", 52), "NonText")

    local target_row = 3

    if active_tab == "exercises" then
      local first_ex_row = nil
      local selected_row = nil
      for _, topic_entry in ipairs(cadence.topics()) do
        local ex_list = cadence.list_exercises({ topic = topic_entry.topic })
        local done_count = 0
        for _, ex in ipairs(ex_list) do
          if cadence.exercise_stats(ex.id).successful > 0 then
            done_count = done_count + 1
          end
        end
        add_line(lines, hls, string.format("%s (%d/%d)", topic_entry.topic, done_count, #ex_list), "Directory")
        for _, ex in ipairs(ex_list) do
          local badge, badge_hl = exercise_badge(cadence.exercise_stats(ex.id))
          local row_0 = #lines
          table.insert(lines, string.format("  %s %s", badge, ex.title))
          table.insert(hls, { line = row_0, start_col = 2, end_col = 5, hl_group = badge_hl })
          local row_1 = #lines
          line_entries[row_1] = { kind = "exercise", id = ex.id }
          if not first_ex_row then
            first_ex_row = row_1
          end
          if last_selected_exercise_id == ex.id then
            selected_row = row_1
          end
        end
      end
      target_row = selected_row or first_ex_row or 3
      if line_entries[target_row] then
        last_selected_exercise_id = line_entries[target_row].id
      end
    elseif active_tab == "curriculum" then
      local first_topic_row = nil
      local selected_row = nil
      for _, item in ipairs(cadence.curriculum()) do
        local badge, badge_hl = topic_badge(item.status)
        local tag = item.optional and "optional" or item.stage
        local row_0 = #lines
        table.insert(
          lines,
          string.format("  %s %-22s %d/%d  [%s]", badge, item.topic, item.completed_exercises, item.total_exercises, tag)
        )
        table.insert(hls, { line = row_0, start_col = 2, end_col = 5, hl_group = badge_hl })
        local row_1 = #lines
        line_entries[row_1] = { kind = "topic", topic = item.topic }
        if not first_topic_row then
          first_topic_row = row_1
        end
        if last_selected_topic == item.topic then
          selected_row = row_1
        end
      end
      target_row = selected_row or first_topic_row or 3
      if line_entries[target_row] then
        last_selected_topic = line_entries[target_row].topic
      end
    elseif active_tab == "progress" then
      local summary = cadence.progress()
      add_line(lines, hls, "Progress Summary", "Title")
      add_line(
        lines,
        hls,
        string.format(
          "  Attempts: %d  |  Completed: %d/%d",
          summary.total_attempts,
          summary.exercises_completed,
          summary.exercises_attempted
        )
      )
      add_line(lines, hls, "")
      add_line(lines, hls, "Skills", "Title")
      if #summary.skills == 0 then
        add_line(lines, hls, "  Practice exercises to build skill measurements.", "Comment")
      else
        for _, entry in ipairs(summary.skills) do
          add_line(
            lines,
            hls,
            string.format("  %-22s %-14s (%d/%d clean)", entry.skill, entry.state, entry.clean_successes, entry.attempts)
          )
        end
      end
      if #summary.weak_areas > 0 then
        add_line(lines, hls, "")
        add_line(lines, hls, "Needs Review: " .. table.concat(summary.weak_areas, ", "), "DiagnosticWarn")
      end
    elseif active_tab == "environment" then
      local report = cadence.inspect_environment()
      add_line(lines, hls, "Neovim " .. report.neovim_version, "Title")
      add_line(
        lines,
        hls,
        string.format(
          "  Declared semantic mappings: %d  |  Undeclared opaque: %d",
          report.declared_semantic_count,
          report.undeclared_opaque_count
        ),
        report.undeclared_opaque_count > 0 and "DiagnosticWarn" or "DiagnosticOk"
      )
      add_line(lines, hls, "")
      add_line(lines, hls, "Options", "Title")
      local opt_names = {}
      for name in pairs(report.options or {}) do
        table.insert(opt_names, name)
      end
      table.sort(opt_names)
      for _, name in ipairs(opt_names) do
        add_line(lines, hls, string.format("  %s = %s", name, tostring(report.options[name])), "Comment")
      end
      add_line(lines, hls, "")
      add_line(lines, hls, "Shadowed Core Keys", "Title")
      if #report.conflicts == 0 then
        add_line(lines, hls, "  None detected.", "DiagnosticOk")
      else
        for _, conflict in ipairs(report.conflicts) do
          local extra = conflict.rhs and (" -> " .. conflict.rhs) or ""
          add_line(
            lines,
            hls,
            string.format("  %s (%s)%s", conflict.lhs, conflict.kind, extra),
            conflict.kind == "opaque_lua_callback" and "DiagnosticWarn" or "DiagnosticInfo"
          )
        end
      end
    end

    write_readonly(menu_buf, menu_hl_ns, lines, hls)
    local footer = active_tab == "progress"
        and "1-4 Tabs  R Review  X Reset  q Close"
      or "<CR> Start  1-4 Tabs  R Review  q Close"
    ws:set_left_buf(menu_buf, {
      number = true,
      relativenumber = true,
      cursorline = true,
      wrap = false,
      title = "Cadence",
      footer = footer,
    })
    ws:focus_left()
    pcall(vim.api.nvim_win_set_cursor, ws:left_win(), { math.min(target_row, #lines), 0 })
    update_menu_preview()
  end

  local function activate_menu_selection()
    if mode ~= "menu" or not ws or not ws:is_open() then
      return
    end
    local cursor = vim.api.nvim_win_get_cursor(ws:left_win())
    local entry = line_entries[cursor[1]]
    if not entry then
      return
    end
    if entry.kind == "exercise" then
      cadence.start(entry.id)
    elseif entry.kind == "topic" then
      local list = cadence.list_exercises({ topic = entry.topic })
      local pick = list[1]
      for _, ex in ipairs(list) do
        if cadence.exercise_stats(ex.id).successful == 0 then
          pick = ex
          break
        end
      end
      if pick then
        cadence.start(pick.id)
      end
    end
  end

  local function bind_menu_keymaps(buf)
    local map_opts = { buffer = buf, silent = true, nowait = true }
    vim.keymap.set("n", "<CR>", activate_menu_selection, map_opts)
    vim.keymap.set("n", "1", function()
      active_tab = "exercises"
      render_menu_tab()
    end, map_opts)
    vim.keymap.set("n", "2", function()
      active_tab = "curriculum"
      render_menu_tab()
    end, map_opts)
    vim.keymap.set("n", "3", function()
      active_tab = "progress"
      render_menu_tab()
    end, map_opts)
    vim.keymap.set("n", "4", function()
      active_tab = "environment"
      render_menu_tab()
    end, map_opts)
    vim.keymap.set("n", "<Tab>", function()
      for i, tab in ipairs(TABS) do
        if tab.id == active_tab then
          active_tab = TABS[(i % #TABS) + 1].id
          break
        end
      end
      render_menu_tab()
    end, map_opts)
    vim.keymap.set("n", "R", function()
      cadence.review()
    end, map_opts)
    vim.keymap.set("n", "X", function()
      vim.ui.select({ "Cancel", "Reset all progress" }, {
        prompt = "Delete all Cadence progress history?",
      }, function(choice)
        if choice == "Reset all progress" then
          cadence.reset_progress()
        end
      end)
    end, map_opts)
    vim.keymap.set("n", "q", function()
      hub:close()
    end, map_opts)
    vim.keymap.set("n", "<Esc>", function()
      hub:close()
    end, map_opts)
  end

  local function bind_result_keymaps(buf)
    local map_opts = { buffer = buf, silent = true, nowait = true }
    vim.keymap.set("n", "<CR>", function()
      if not ws or not ws:is_open() then
        return
      end
      local row = vim.api.nvim_win_get_cursor(ws:left_win())[1]
      local action = result_actions[row]
      if action then
        action()
      end
    end, map_opts)
    vim.keymap.set("n", "n", function()
      cadence.next()
    end, map_opts)
    vim.keymap.set("n", "r", function()
      cadence.retry()
    end, map_opts)
    vim.keymap.set("n", "R", function()
      cadence.review()
    end, map_opts)
    vim.keymap.set("n", "m", function()
      hub:show_menu()
    end, map_opts)
    vim.keymap.set("n", "<BS>", function()
      hub:show_menu()
    end, map_opts)
    vim.keymap.set("n", "q", function()
      hub:close()
    end, map_opts)
    vim.keymap.set("n", "<Esc>", function()
      hub:close()
    end, map_opts)
  end

  local function ensure_buffers()
    if not menu_buf or not vim.api.nvim_buf_is_valid(menu_buf) then
      menu_buf = create_readonly_buf()
      bind_menu_keymaps(menu_buf)
      instance_counter = instance_counter + 1
      menu_aug = vim.api.nvim_create_augroup("CadenceHubMenu_" .. tostring(instance_counter), { clear = true })
      vim.api.nvim_create_autocmd("CursorMoved", {
        group = menu_aug,
        buffer = menu_buf,
        callback = function()
          update_menu_preview()
        end,
      })
    end
    if not result_buf or not vim.api.nvim_buf_is_valid(result_buf) then
      result_buf = create_readonly_buf()
      bind_result_keymaps(result_buf)
    end
  end

  local function highlight_navigation_target(buf, exercise)
    if not buf or not vim.api.nvim_buf_is_valid(buf) then
      return
    end
    vim.api.nvim_buf_clear_namespace(buf, target_hl_ns, 0, -1)
    local cursor = exercise.target_state.cursor
    if not cursor or not lines_match_exact(exercise.initial_state.lines, exercise.target_state.lines) then
      return
    end
    local row_0 = cursor[1] - 1
    local col_0 = cursor[2]
    local line = exercise.target_state.lines[cursor[1]] or ""
    if row_0 >= 0 and col_0 >= 0 and col_0 < #line then
      pcall(vim.api.nvim_buf_set_extmark, buf, target_hl_ns, row_0, col_0, {
        end_col = col_0 + 1,
        hl_group = "Search",
      })
    end
  end

  function hub:is_open()
    return ws ~= nil and ws:is_open()
  end

  function hub:mode()
    return self:is_open() and mode or "closed"
  end

  function hub:workspace()
    return ws
  end

  function hub:open(opts)
    opts = opts or {}
    if opts.tab then
      active_tab = opts.tab
    end
    if not ws then
      ws = workspace_mod.new({
        on_close = function()
          if closing_workspace then
            return
          end
          closing_workspace = true
          mode = "closed"
          if cadence.status() == "active" then
            pcall(cadence.cancel)
          end
          if menu_aug ~= nil then
            pcall(vim.api.nvim_del_augroup_by_id, menu_aug)
            menu_aug = nil
          end
          if menu_buf and vim.api.nvim_buf_is_valid(menu_buf) then
            pcall(vim.api.nvim_buf_delete, menu_buf, { force = true })
          end
          if result_buf and vim.api.nvim_buf_is_valid(result_buf) then
            pcall(vim.api.nvim_buf_delete, result_buf, { force = true })
          end
          menu_buf = nil
          result_buf = nil
          closing_workspace = false
          if not suppress_on_close and type(on_close_callback) == "function" then
            pcall(on_close_callback)
          end
        end,
      })
    end

    ensure_buffers()
    if not ws:is_open() then
      ws:open({
        left_title = "Cadence",
        right_title = "Preview",
      })
    end
    if not opts.skip_menu then
      self:show_menu()
    end
    return true
  end

  function hub:show_menu(tab)
    if not self:is_open() then
      return
    end
    if tab then
      active_tab = tab
    end
    ensure_buffers()
    mode = "menu"
    render_menu_tab()
  end

  local function format_live_status(live_outcome, event_count)
    local base = cadence.auto_check_enabled()
        and "In progress (auto-check on Normal mode)"
      or "In progress (manual check)"
    if not live_outcome or (event_count or 0) == 0 then
      return base, "Comment"
    end
    if live_outcome.mode_match == false then
      return "Mode mismatch (" .. tostring(live_outcome.actual_mode) .. "); return to Normal with <Esc>", "DiagnosticInfo"
    end
    if live_outcome.lines_match == false then
      return "Lines mismatch - press u to undo, :CadenceRetry, or :CadenceCheck", "DiagnosticWarn"
    end
    if live_outcome.cursor_match == false and live_outcome.actual_cursor and live_outcome.expected_cursor then
      return string.format(
        "Cursor mismatch (at %d,%d; target %d,%d)",
        live_outcome.actual_cursor[1],
        live_outcome.actual_cursor[2],
        live_outcome.expected_cursor[1],
        live_outcome.expected_cursor[2]
      ), "DiagnosticInfo"
    end
    if live_outcome.fold_match == false then
      return "Fold state mismatch - use zc/zo or :CadenceRetry", "DiagnosticInfo"
    end
    if live_outcome.window_match == false then
      return "Window layout mismatch - check splits or :CadenceRetry", "DiagnosticInfo"
    end
    if live_outcome.buffer_match == false then
      return "Active buffer mismatch - switch/edit target buffer or :CadenceRetry", "DiagnosticInfo"
    end
    if live_outcome.tab_match == false then
      return "Tab layout mismatch - check tab pages or :CadenceRetry", "DiagnosticInfo"
    end
    if live_outcome.correct then
      return "Target state matched - awaiting operation/check", "DiagnosticOk"
    end
    return base, "Comment"
  end

  function hub:render_practice_brief(info, live_outcome, event_count)
    if not self:is_open() then
      return
    end
    local ex = info.exercise
    local lines = {}
    local hls = {}

    add_line(lines, hls, ex.title, "Title")
    add_line(
      lines,
      hls,
      string.format("%s  |  %s  |  diff %d/5", ex.topic, ex.evaluation_mode, ex.difficulty),
      "Comment"
    )
    add_line(lines, hls, "")

    add_line(lines, hls, "OBJECTIVE", "Title")
    add_line(lines, hls, ex.description ~= "" and ex.description or "Achieve the target state.")
    add_line(lines, hls, "")

    add_line(lines, hls, "TARGET", "Title")
    for _, l in ipairs(ex.target_state.lines) do
      add_line(lines, hls, "  " .. l, "DiagnosticOk")
    end
    if ex.target_state.cursor then
      add_line(
        lines,
        hls,
        string.format("  Cursor: line %d, col %d", ex.target_state.cursor[1], ex.target_state.cursor[2]),
        "DiagnosticInfo"
      )
    end
    if ex.target_state.fold_closed_at then
      add_line(lines, hls, "  Fold closed at line " .. tostring(ex.target_state.fold_closed_at), "DiagnosticInfo")
    end
    if ex.target_state.fold_open_at then
      add_line(lines, hls, "  Fold open at line " .. tostring(ex.target_state.fold_open_at), "DiagnosticInfo")
    end
    if ex.target_state.window_count then
      add_line(lines, hls, "  Windows: " .. tostring(ex.target_state.window_count), "DiagnosticInfo")
    end
    if ex.target_state.active_window_lines then
      add_line(lines, hls, "  Active split: " .. ex.target_state.active_window_lines[1], "DiagnosticInfo")
    end
    if ex.target_state.active_buffer_lines then
      add_line(lines, hls, "  Active buffer: " .. ex.target_state.active_buffer_lines[1], "DiagnosticInfo")
    end
    if ex.target_state.tab_count then
      add_line(lines, hls, "  Tabs: " .. tostring(ex.target_state.tab_count), "DiagnosticInfo")
    end
    if ex.target_state.active_tab_lines then
      add_line(lines, hls, "  Active tab: " .. ex.target_state.active_tab_lines[1], "DiagnosticInfo")
    end

    local key_notes = key_notation.for_exercise(ex, info.revealed_hints)
    if #key_notes > 0 then
      add_line(lines, hls, "")
      add_line(lines, hls, "KEYS", "Title")
      for _, entry in ipairs(key_notes) do
        add_line(lines, hls, string.format("  %s = %s", entry.token, entry.label), "DiagnosticInfo")
      end
    end

    if info.adaptation and info.adaptation.banner_notes and #info.adaptation.banner_notes > 0 then
      add_line(lines, hls, "")
      add_line(lines, hls, "ADAPTATION", "Title")
      for _, note in ipairs(info.adaptation.banner_notes) do
        add_line(lines, hls, "  " .. note.text, note.kind == "warn" and "DiagnosticWarn" or "DiagnosticInfo")
      end
    end

    local total_hints = #(ex.hints or {})
    if total_hints > 0 then
      add_line(lines, hls, "")
      add_line(lines, hls, "HINTS", "Title")
      local revealed = info.revealed_hints or {}
      for i, hint in ipairs(revealed) do
        add_line(lines, hls, string.format("  %d/%d: %s", i, total_hints, hint), "DiagnosticHint")
      end
      if #revealed < total_hints then
        add_line(
          lines,
          hls,
          string.format("  Run :CadenceHint (%d remaining)", total_hints - #revealed),
          "Comment"
        )
      end
    end

    add_line(lines, hls, "")
    add_line(lines, hls, "STATUS", "Title")
    local status_text, status_hl = format_live_status(live_outcome, event_count)
    last_live_status_text = status_text
    add_line(lines, hls, "  " .. status_text, status_hl)

    ws:set_right_content(lines, hls, {
      title = "Exercise Brief",
      footer = ex.id,
    })
  end

  function hub:refresh_practice_status(info, live_outcome, event_count)
    if mode ~= "practice" or not self:is_open() or not info then
      return
    end
    local status_text = format_live_status(live_outcome, event_count)
    if status_text == last_live_status_text then
      return
    end
    self:render_practice_brief(info, live_outcome, event_count)
  end

  function hub:enter_practice(info, exercise_buf)
    if not self:is_open() then
      return
    end
    mode = "practice"
    last_exercise_id = info.exercise.id
    last_selected_exercise_id = info.exercise.id
    highlight_navigation_target(exercise_buf, info.exercise)
    ws:set_left_buf(exercise_buf, {
      number = true,
      relativenumber = true,
      cursorline = true,
      wrap = false,
      title = info.exercise.title,
      footer = format_practice_controls(),
    })
    self:render_practice_brief(info)
    ws:focus_left()
  end

  function hub:enter_result(result)
    if not self:is_open() then
      return
    end
    ensure_buffers()
    mode = "result"
    last_exercise_id = result.exercise_id
    last_selected_exercise_id = result.exercise_id

    local right_lines = {}
    local right_hls = {}
    local label = STATUS_LABEL[result.status] or string.upper(result.status)
    local hl = STATUS_HL[result.status] or "Title"
    local score_total = result.score and result.score.total or 0

    add_line(right_lines, right_hls, string.format("%s  (%d/100)", label, score_total), hl)
    add_line(right_lines, right_hls, string.rep("-", 44), "NonText")
    add_line(
      right_lines,
      right_hls,
      string.format(
        "Outcome: %s  |  Operation: %s  |  Confidence: %s",
        result.outcome.correct and "ok" or "fail",
        result.operation.status,
        result.evidence_confidence
      )
    )
    if result.score and result.score.dimensions then
      local d = result.score.dimensions
      local op_score = d.operation ~= nil and tostring(d.operation) or "n/a"
      add_line(
        right_lines,
        right_hls,
        string.format(
          "Scores -> outcome:%d  op:%s  precision:%d  efficiency:%d",
          d.outcome,
          op_score,
          d.precision,
          d.efficiency
        ),
        "Comment"
      )
    end
    add_line(right_lines, right_hls, "")
    add_line(right_lines, right_hls, "FEEDBACK", "Title")
    for _, line in ipairs(result.feedback or {}) do
      add_line(right_lines, right_hls, "  - " .. line)
    end

    if not result.outcome.correct then
      add_line(right_lines, right_hls, "")
      add_line(right_lines, right_hls, "EXPECTED", "Title")
      for _, l in ipairs(result.outcome.expected_lines or {}) do
        add_line(right_lines, right_hls, "  " .. l, "DiagnosticOk")
      end
      add_line(right_lines, right_hls, "ACTUAL", "Title")
      for _, l in ipairs(result.outcome.actual_lines or {}) do
        add_line(right_lines, right_hls, "  " .. l, "DiagnosticError")
      end
    end

    ws:set_right_content(right_lines, right_hls, {
      title = "Evaluation Result",
      footer = string.format("%d/100", score_total),
    })

    result_actions = {}
    local left_lines = {}
    local left_hls = {}
    add_line(left_lines, left_hls, string.format("%s - %s", result.exercise_id, label), hl)
    add_line(left_lines, left_hls, string.rep("-", 44), "NonText")
    add_line(left_lines, left_hls, "")

    local next_row = nil
    local retry_row = nil

    local next_ex = cadence.peek_next_exercise()
    if next_ex then
      local r = #left_lines + 1
      add_line(left_lines, left_hls, string.format("  [n] Next: %s (%s)", next_ex.title, next_ex.id), "Title")
      result_actions[r] = function()
        cadence.next()
      end
      next_row = r
    end

    do
      local r = #left_lines + 1
      add_line(left_lines, left_hls, "  [r] Retry this exercise")
      result_actions[r] = function()
        cadence.retry()
      end
      retry_row = r
    end

    do
      local r = #left_lines + 1
      add_line(left_lines, left_hls, "  [R] Start recommended review")
      result_actions[r] = function()
        cadence.review()
      end
    end

    do
      local r = #left_lines + 1
      add_line(left_lines, left_hls, "  [m] Back to exercises menu")
      result_actions[r] = function()
        hub:show_menu("exercises")
      end
    end

    do
      local r = #left_lines + 1
      add_line(left_lines, left_hls, "  [q] Close Cadence", "Comment")
      result_actions[r] = function()
        hub:close()
      end
    end

    write_readonly(result_buf, result_hl_ns, left_lines, left_hls)
    ws:set_left_buf(result_buf, {
      number = false,
      relativenumber = false,
      cursorline = true,
      wrap = false,
      title = "Completed",
      footer = "n Next  r Retry  m Menu  q Close",
    })
    ws:focus_left()
    local default_row = (result.status == "successful" and next_row) or retry_row or 4
    pcall(vim.api.nvim_win_set_cursor, ws:left_win(), { default_row, 0 })
  end

  function hub:suspend()
    if ws and ws:is_open() then
      local prev_closing = closing_workspace
      closing_workspace = true
      local ok, err = pcall(ws.close, ws)
      mode = "closed"
      closing_workspace = prev_closing
      if not ok then
        error(err, 0)
      end
    end
  end

  function hub:close(close_opts)
    local prev_suppress = suppress_on_close
    if close_opts and close_opts.silent == true then
      suppress_on_close = true
    end
    local ok = true
    local err = nil
    if ws and ws:is_open() then
      ok, err = pcall(ws.close, ws)
    else
      mode = "closed"
    end
    suppress_on_close = prev_suppress
    if not ok then
      error(err, 0)
    end
  end

  return hub
end

return M

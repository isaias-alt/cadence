local version = require("cadence.integration.neovim.version")
local state_observer = require("cadence.integration.neovim.state_observer")
local input_observer_mod = require("cadence.integration.neovim.input_observer")
local keymap_inspector = require("cadence.integration.neovim.keymap_inspector")
local env_inspector = require("cadence.integration.neovim.env_inspector")

local M = {}

local diag_ns = vim.api.nvim_create_namespace("cadence_exercise_diagnostics")

local DIAG_SEVERITY = {
  error = vim.diagnostic.severity.ERROR,
  warn = vim.diagnostic.severity.WARN,
  info = vim.diagnostic.severity.INFO,
  hint = vim.diagnostic.severity.HINT,
}

local SAVED_WIN_OPTIONS = {
  "foldenable",
  "foldmethod",
  "foldlevel",
  "spell",
  "list",
}

local function snapshot_win_options(win)
  local saved = {}
  for _, name in ipairs(SAVED_WIN_OPTIONS) do
    saved[name] = vim.api.nvim_get_option_value(name, { win = win })
  end
  return saved
end

local function restore_win_options(win, options)
  if not options or not vim.api.nvim_win_is_valid(win) then
    return
  end
  for name, value in pairs(options) do
    pcall(vim.api.nvim_set_option_value, name, value, { win = win })
  end
end

local function clamp_cursor(buf, cursor)
  local line_count = vim.api.nvim_buf_line_count(buf)
  local row = math.max(1, math.min(cursor[1], line_count))
  local line = vim.api.nvim_buf_get_lines(buf, row - 1, row, false)[1] or ""
  local max_col = #line > 0 and (#line - 1) or 0
  local col = math.max(0, math.min(cursor[2], max_col))
  return { row, col }
end

function M.new(opts)
  opts = opts or {}
  local observer = input_observer_mod.new()
  local saved_env = nil
  local exercise_buf = nil
  local exercise_win = nil
  local exercise_tab = nil
  local exercise_baseline_tabs = nil
  local exercise_bufs = {}
  local target_win = opts.target_win or nil
  local ignore_keymaps = opts.ignore_keymaps or {}

  local adapter = {}

  function adapter.set_ignore_keymaps(map_set)
    ignore_keymaps = map_set or {}
  end

  function adapter.set_target_win(win)
    target_win = win
  end

  function adapter.inspect_conflicts(relevant_keys)
    return keymap_inspector.inspect(exercise_buf, relevant_keys)
  end

  function adapter.inspect_user_mappings()
    return env_inspector.list_user_rhs_mappings()
  end

  function adapter.prepare_exercise(exercise)
    local supported, version_err = version.assert_supported()
    if not supported then
      return false, version_err
    end

    local is_isolated_tab = exercise.initial_state.isolated_tab == true
      or (exercise.initial_state.tabs ~= nil and #exercise.initial_state.tabs > 0)
    local prev_tab = vim.api.nvim_get_current_tabpage()
    local win = nil
    local prev_buf = nil
    local prev_cursor = nil
    local prev_win_options = nil
    local extra_bufs = {}
    local owned_bufs = {}
    local baseline_tabs = nil
    local baseline_bufs = nil

    if is_isolated_tab then
      baseline_tabs = {}
      for _, t in ipairs(vim.api.nvim_list_tabpages()) do
        baseline_tabs[t] = true
      end
      baseline_bufs = {}
      for _, b in ipairs(vim.api.nvim_list_bufs()) do
        baseline_bufs[b] = true
      end
      local orig_win = vim.api.nvim_get_current_win()
      vim.cmd("tabnew")
      local tab_initial_buf = vim.api.nvim_get_current_buf()
      win = vim.api.nvim_get_current_win()
      saved_env = {
        isolated_tab = true,
        prev_tab = prev_tab,
        prev_win = orig_win,
        exercise_tab = vim.api.nvim_get_current_tabpage(),
        baseline_tabs = baseline_tabs,
        baseline_bufs = baseline_bufs,
        extra_bufs = extra_bufs,
        quickfix = nil,
        loclist = nil,
        switchbuf = nil,
      }
      table.insert(extra_bufs, tab_initial_buf)
    else
      win = (target_win and vim.api.nvim_win_is_valid(target_win))
        and target_win
        or vim.api.nvim_get_current_win()
      if vim.api.nvim_get_current_win() ~= win then
        vim.api.nvim_set_current_win(win)
      end
      prev_buf = vim.api.nvim_win_get_buf(win)
      prev_cursor = vim.api.nvim_win_get_cursor(win)
      prev_win_options = snapshot_win_options(win)

      saved_env = {
        isolated_tab = false,
        win = win,
        prev_buf = prev_buf,
        prev_cursor = prev_cursor,
        win_options = prev_win_options,
        extra_bufs = extra_bufs,
        quickfix = nil,
        loclist = nil,
        switchbuf = nil,
      }
    end

    local has_alt_buf = exercise.initial_state.alternate_buffer ~= nil
    local buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_set_option_value("buftype", "nofile", { buf = buf })
    vim.api.nvim_set_option_value("bufhidden", has_alt_buf and "hide" or "wipe", { buf = buf })
    vim.api.nvim_set_option_value("swapfile", false, { buf = buf })
    vim.api.nvim_set_option_value("modeline", false, { buf = buf })
    vim.api.nvim_set_option_value("modifiable", true, { buf = buf })
    table.insert(owned_bufs, buf)

    if exercise.initial_state.buffer_options then
      for name, value in pairs(exercise.initial_state.buffer_options) do
        vim.api.nvim_set_option_value(name, value, { buf = buf })
      end
    end

    vim.api.nvim_win_set_buf(win, buf)
    vim.api.nvim_set_option_value("foldenable", false, { win = win })

    local prev_ul = vim.api.nvim_get_option_value("undolevels", { buf = buf })
    vim.api.nvim_set_option_value("undolevels", -1, { buf = buf })
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, exercise.initial_state.lines)
    vim.api.nvim_set_option_value("undolevels", prev_ul, { buf = buf })

    if has_alt_buf then
      local alt_buf = vim.api.nvim_create_buf(false, true)
      vim.api.nvim_set_option_value("buftype", "nofile", { buf = alt_buf })
      vim.api.nvim_set_option_value("bufhidden", "hide", { buf = alt_buf })
      vim.api.nvim_set_option_value("swapfile", false, { buf = alt_buf })
      vim.api.nvim_set_option_value("modeline", false, { buf = alt_buf })
      vim.api.nvim_set_option_value("modifiable", true, { buf = alt_buf })
      local alt_ul = vim.api.nvim_get_option_value("undolevels", { buf = alt_buf })
      vim.api.nvim_set_option_value("undolevels", -1, { buf = alt_buf })
      vim.api.nvim_buf_set_lines(alt_buf, 0, -1, false, exercise.initial_state.alternate_buffer.lines)
      vim.api.nvim_set_option_value("undolevels", alt_ul, { buf = alt_buf })
      table.insert(extra_bufs, alt_buf)
      table.insert(owned_bufs, alt_buf)
      vim.api.nvim_win_call(win, function()
        vim.cmd("silent keepjumps buffer " .. tostring(alt_buf))
        vim.cmd("silent keepjumps buffer " .. tostring(buf))
      end)
    end

    if is_isolated_tab and exercise.initial_state.splits and #exercise.initial_state.splits > 0 then
      for _, split in ipairs(exercise.initial_state.splits) do
        vim.cmd(split.direction == "horizontal" and "botright new" or "botright vnew")
        local split_buf = vim.api.nvim_get_current_buf()
        vim.api.nvim_set_option_value("buftype", "nofile", { buf = split_buf })
        vim.api.nvim_set_option_value("bufhidden", "wipe", { buf = split_buf })
        vim.api.nvim_set_option_value("swapfile", false, { buf = split_buf })
        vim.api.nvim_set_option_value("modeline", false, { buf = split_buf })
        vim.api.nvim_buf_set_lines(split_buf, 0, -1, false, split.lines)
        table.insert(extra_bufs, split_buf)
        table.insert(owned_bufs, split_buf)
      end
      if vim.api.nvim_win_is_valid(win) then
        vim.api.nvim_set_current_win(win)
      end
    end

    if is_isolated_tab and exercise.initial_state.tabs and #exercise.initial_state.tabs > 0 then
      for _, tab_spec in ipairs(exercise.initial_state.tabs) do
        vim.cmd("tabnew")
        local tab_placeholder = vim.api.nvim_get_current_buf()
        local tab_win = vim.api.nvim_get_current_win()
        local tab_buf = vim.api.nvim_create_buf(false, true)
        vim.api.nvim_set_option_value("buftype", "nofile", { buf = tab_buf })
        vim.api.nvim_set_option_value("bufhidden", "wipe", { buf = tab_buf })
        vim.api.nvim_set_option_value("swapfile", false, { buf = tab_buf })
        vim.api.nvim_set_option_value("modeline", false, { buf = tab_buf })
        vim.api.nvim_set_option_value("modifiable", true, { buf = tab_buf })
        local tab_ul = vim.api.nvim_get_option_value("undolevels", { buf = tab_buf })
        vim.api.nvim_set_option_value("undolevels", -1, { buf = tab_buf })
        vim.api.nvim_buf_set_lines(tab_buf, 0, -1, false, tab_spec.lines)
        vim.api.nvim_set_option_value("undolevels", tab_ul, { buf = tab_buf })
        vim.api.nvim_win_set_buf(tab_win, tab_buf)
        table.insert(extra_bufs, tab_placeholder)
        table.insert(extra_bufs, tab_buf)
        table.insert(owned_bufs, tab_buf)
      end
      if saved_env.exercise_tab and vim.api.nvim_tabpage_is_valid(saved_env.exercise_tab) then
        vim.api.nvim_set_current_tabpage(saved_env.exercise_tab)
      end
      if vim.api.nvim_win_is_valid(win) then
        vim.api.nvim_set_current_win(win)
      end
    end

    if exercise.initial_state.window_options then
      for name, value in pairs(exercise.initial_state.window_options) do
        vim.api.nvim_set_option_value(name, value, { win = win })
      end
    end

    if exercise.initial_state.quickfix and #exercise.initial_state.quickfix > 0 then
      saved_env.quickfix = vim.fn.getqflist({ all = 1 })
      saved_env.switchbuf = vim.api.nvim_get_option_value("switchbuf", {})
      vim.api.nvim_set_option_value("switchbuf", "useopen", {})
      local qf_items = {}
      for _, item in ipairs(exercise.initial_state.quickfix) do
        table.insert(qf_items, {
          bufnr = buf,
          lnum = item.lnum,
          col = item.col,
          text = item.text,
        })
      end
      vim.fn.setqflist({}, "r", { title = "Cadence", items = qf_items })
    end

    if exercise.initial_state.loclist and #exercise.initial_state.loclist > 0 then
      saved_env.loclist = {
        win = win,
        data = vim.fn.getloclist(win, { all = 1 }),
      }
      local loc_items = {}
      for _, item in ipairs(exercise.initial_state.loclist) do
        table.insert(loc_items, {
          bufnr = buf,
          lnum = item.lnum,
          col = item.col,
          text = item.text,
        })
      end
      vim.fn.setloclist(win, {}, "r", {
        title = "Cadence",
        items = loc_items,
        idx = exercise.initial_state.loclist_idx or 1,
      })
    end

    if exercise.initial_state.diagnostics and #exercise.initial_state.diagnostics > 0 then
      local diag_items = {}
      for _, item in ipairs(exercise.initial_state.diagnostics) do
        table.insert(diag_items, {
          lnum = item.lnum - 1,
          col = item.col or 0,
          severity = DIAG_SEVERITY[item.severity or "error"] or vim.diagnostic.severity.ERROR,
          message = item.message,
          source = "cadence",
        })
      end
      vim.diagnostic.set(diag_ns, buf, diag_items)
    end

    if vim.api.nvim_get_mode().mode ~= "n" then
      vim.cmd("stopinsert")
    end

    vim.api.nvim_win_set_cursor(win, clamp_cursor(buf, exercise.initial_state.cursor))

    exercise_buf = buf
    exercise_win = win
    exercise_tab = is_isolated_tab and saved_env.exercise_tab or nil
    exercise_baseline_tabs = baseline_tabs
    exercise_bufs = owned_bufs
    return true
  end

  local function build_allowed_buf_set()
    local set = {}
    for _, b in ipairs(exercise_bufs) do
      if b and vim.api.nvim_buf_is_valid(b) then
        set[b] = true
      end
    end
    if exercise_buf and vim.api.nvim_buf_is_valid(exercise_buf) then
      set[exercise_buf] = true
    end
    return set
  end

  function adapter.capture_state()
    return state_observer.capture(
      exercise_buf,
      exercise_win,
      exercise_tab,
      build_allowed_buf_set(),
      exercise_baseline_tabs
    )
  end

  function adapter.start_observation()
    if exercise_buf and vim.api.nvim_buf_is_valid(exercise_buf) then
      observer:start(exercise_buf, {
        ignore_cmdline_pattern = opts.ignore_cmdline_pattern or "^%s*Cadence%w*",
        ignore_keymaps = ignore_keymaps,
        target_tab = exercise_tab,
        baseline_tabs = exercise_baseline_tabs,
        allowed_bufs = build_allowed_buf_set(),
      })
    end
  end

  function adapter.peek_events()
    return observer:peek_events()
  end

  function adapter.stop_observation()
    return observer:stop()
  end

  function adapter.restore_environment()
    local env = saved_env
    local buf = exercise_buf
    local tab = exercise_tab
    saved_env = nil
    exercise_buf = nil
    exercise_win = nil
    exercise_tab = nil
    exercise_baseline_tabs = nil
    exercise_bufs = {}

    if env and env.isolated_tab then
      if env.prev_tab and vim.api.nvim_tabpage_is_valid(env.prev_tab) then
        pcall(vim.api.nvim_set_current_tabpage, env.prev_tab)
      end
      local baseline = env.baseline_tabs
      for _, t in ipairs(vim.api.nvim_list_tabpages()) do
        local should_close = (baseline ~= nil and not baseline[t]) or (baseline == nil and t == tab)
        if should_close and vim.api.nvim_tabpage_is_valid(t) and #vim.api.nvim_list_tabpages() > 1 then
          local floats = {}
          local regulars = {}
          for _, tab_win in ipairs(vim.api.nvim_tabpage_list_wins(t)) do
            if vim.api.nvim_win_is_valid(tab_win) then
              local cfg = vim.api.nvim_win_get_config(tab_win)
              if cfg.relative ~= "" then
                table.insert(floats, tab_win)
              else
                table.insert(regulars, tab_win)
              end
            end
          end
          for _, fw in ipairs(floats) do
            if vim.api.nvim_win_is_valid(fw) then
              pcall(vim.api.nvim_win_close, fw, true)
            end
          end
          for _, rw in ipairs(regulars) do
            if vim.api.nvim_win_is_valid(rw) then
              pcall(vim.api.nvim_win_close, rw, true)
            end
          end
        end
      end
      if env.prev_win and vim.api.nvim_win_is_valid(env.prev_win) then
        pcall(vim.api.nvim_set_current_win, env.prev_win)
      end
      local base_bufs = env.baseline_bufs or {}
      for _, b in ipairs(vim.api.nvim_list_bufs()) do
        if vim.api.nvim_buf_is_valid(b)
          and not base_bufs[b]
          and vim.api.nvim_buf_get_name(b) == ""
          and vim.api.nvim_get_option_value("buftype", { buf = b }) == ""
          and not vim.api.nvim_get_option_value("modified", { buf = b })
          and #vim.fn.win_findbuf(b) == 0
        then
          pcall(vim.api.nvim_buf_delete, b, { force = true })
        end
      end
    elseif env and vim.api.nvim_win_is_valid(env.win) then
      if env.prev_buf and vim.api.nvim_buf_is_valid(env.prev_buf) then
        vim.api.nvim_win_set_buf(env.win, env.prev_buf)
        if env.prev_cursor then
          pcall(vim.api.nvim_win_set_cursor, env.win, clamp_cursor(env.prev_buf, env.prev_cursor))
        end
      end
      restore_win_options(env.win, env.win_options)
    end

    if env and env.quickfix ~= nil then
      pcall(vim.cmd, "cclose")
      pcall(vim.fn.setqflist, {}, "r", {
        title = env.quickfix.title or "",
        items = env.quickfix.items or {},
        idx = env.quickfix.idx or 1,
      })
      if env.switchbuf ~= nil then
        pcall(vim.api.nvim_set_option_value, "switchbuf", env.switchbuf, {})
      end
    end

    if env and env.loclist ~= nil and vim.api.nvim_win_is_valid(env.loclist.win) then
      if (env.loclist.data.winid or 0) == 0 then
        pcall(vim.api.nvim_win_call, env.loclist.win, function()
          vim.cmd("lclose")
        end)
      end
      pcall(vim.fn.setloclist, env.loclist.win, {}, "r", {
        title = env.loclist.data.title or "",
        items = env.loclist.data.items or {},
        idx = env.loclist.data.idx or 1,
      })
    end

    for _, extra_buf in ipairs(env and env.extra_bufs or {}) do
      if vim.api.nvim_buf_is_valid(extra_buf) then
        pcall(vim.api.nvim_buf_delete, extra_buf, { force = true })
      end
    end

    if buf and vim.api.nvim_buf_is_valid(buf) then
      pcall(vim.diagnostic.reset, diag_ns, buf)
      pcall(vim.api.nvim_buf_delete, buf, { force = true })
    end
  end

  function adapter.exercise_buf()
    return exercise_buf
  end

  function adapter.exercise_bufs()
    local list = {}
    for _, b in ipairs(exercise_bufs) do
      if b and vim.api.nvim_buf_is_valid(b) then
        table.insert(list, b)
      end
    end
    return list
  end

  function adapter.exercise_tab()
    return exercise_tab
  end

  function adapter.baseline_tabs()
    return exercise_baseline_tabs
  end

  return adapter
end

return M

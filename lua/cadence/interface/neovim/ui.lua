local key_notation = require("cadence.core.key_notation")

local M = {}

local banner_ns = vim.api.nvim_create_namespace("cadence_ui_banner")
local banner_aug = vim.api.nvim_create_augroup("CadenceUiBanner", { clear = true })
local result_ns = vim.api.nvim_create_namespace("cadence_ui_result")
local result_aug = nil
local result_win = nil
local result_buf = nil

local STATUS_HIGHLIGHT = {
  successful = "DiagnosticOk",
  partially_successful = "DiagnosticWarn",
  inconclusive = "DiagnosticWarn",
  unsuccessful = "DiagnosticError",
}

local function format_target_hint(exercise)
  local target = exercise.target_state
  local lines = {}
  if #target.lines == 1 then
    local text = target.lines[1]
    if target.cursor then
      table.insert(
        lines,
        string.format("Target: %q (line %d, col %d)", text, target.cursor[1], target.cursor[2])
      )
    else
      table.insert(lines, string.format("Target: %q", text))
    end
  else
    local limit = math.min(3, #target.lines)
    table.insert(lines, string.format("Target (%d lines):", #target.lines))
    for i = 1, limit do
      table.insert(lines, "  " .. target.lines[i])
    end
    if #target.lines > limit then
      table.insert(lines, "  ...")
    end
  end
  if target.fold_closed_at then
    table.insert(lines, "Fold closed at line " .. tostring(target.fold_closed_at))
  end
  if target.fold_open_at then
    table.insert(lines, "Fold open at line " .. tostring(target.fold_open_at))
  end
  if target.window_count then
    table.insert(lines, "Windows: " .. tostring(target.window_count))
  end
  if target.active_window_lines and target.active_window_lines[1] then
    table.insert(lines, "Active split: " .. target.active_window_lines[1])
  end
  if target.active_buffer_lines and target.active_buffer_lines[1] then
    table.insert(lines, "Active buffer: " .. target.active_buffer_lines[1])
  end
  if target.tab_count then
    table.insert(lines, "Tabs: " .. tostring(target.tab_count))
  end
  if target.active_tab_lines and target.active_tab_lines[1] then
    table.insert(lines, "Active tab: " .. target.active_tab_lines[1])
  end
  return lines
end

function M.banner_namespace()
  return banner_ns
end

function M.result_win()
  if result_win and vim.api.nvim_win_is_valid(result_win) then
    return result_win
  end
  return nil
end

function M.clear_banner(buf)
  if buf and vim.api.nvim_buf_is_valid(buf) then
    vim.api.nvim_buf_clear_namespace(buf, banner_ns, 0, -1)
    pcall(vim.api.nvim_clear_autocmds, { group = banner_aug, buffer = buf })
  end
end

function M.render_banner(buf, info)
  if not buf or not vim.api.nvim_buf_is_valid(buf) then
    return
  end

  M.clear_banner(buf)

  local ex = info.exercise
  local virt_lines = {
    { { string.format("Cadence | %s [%s]", ex.title, ex.id), "Title" } },
  }

  if ex.description ~= "" then
    table.insert(virt_lines, { { ex.description, "Comment" } })
  end

  for _, hint in ipairs(format_target_hint(ex)) do
    table.insert(virt_lines, { { hint, "Comment" } })
  end

  local keys_inline = key_notation.format_inline(key_notation.for_exercise(ex, info.revealed_hints))
  if keys_inline then
    table.insert(virt_lines, { { "Keys: " .. keys_inline, "DiagnosticInfo" } })
  end

  if info.adaptation and info.adaptation.banner_notes and #info.adaptation.banner_notes > 0 then
    for _, note in ipairs(info.adaptation.banner_notes) do
      local hl = note.kind == "warn" and "DiagnosticWarn" or "DiagnosticInfo"
      table.insert(virt_lines, { { note.text, hl } })
    end
  elseif info.conflicts and #info.conflicts > 0 then
    local parts = {}
    for _, conflict in ipairs(info.conflicts) do
      table.insert(parts, string.format("%s (%s)", conflict.lhs, conflict.kind))
    end
    table.insert(virt_lines, {
      { "Keymap conflict: " .. table.concat(parts, ", "), "DiagnosticWarn" },
    })
  end

  local total_hints = #(ex.hints or {})
  for i, hint in ipairs(info.revealed_hints or {}) do
    table.insert(virt_lines, {
      { string.format("Hint %d/%d: %s", i, total_hints, hint), "DiagnosticHint" },
    })
  end

  local commands_line = total_hints > 0
      and "Submit: :CadenceCheck  |  Hint: :CadenceHint  |  Retry: :CadenceRetry  |  Cancel: :CadenceCancel"
    or "Submit: :CadenceCheck  |  Retry: :CadenceRetry  |  Cancel: :CadenceCancel"

  table.insert(virt_lines, {
    { commands_line, "NonText" },
  })
  table.insert(virt_lines, {
    { string.rep("-", 64), "NonText" },
  })

  vim.api.nvim_buf_set_extmark(buf, banner_ns, 0, 0, {
    virt_lines = virt_lines,
    virt_lines_above = true,
  })

  local fill = #virt_lines
  local function apply_topfill(win)
    if win and vim.api.nvim_win_is_valid(win) then
      pcall(vim.api.nvim_win_call, win, function()
        local view = vim.fn.winsaveview()
        if view.topline == 1 then
          vim.fn.winrestview({ topline = 1, topfill = fill })
        end
      end)
    end
  end

  for _, win in ipairs(vim.fn.win_findbuf(buf)) do
    apply_topfill(win)
  end

  vim.api.nvim_create_autocmd("BufWinEnter", {
    group = banner_aug,
    buffer = buf,
    callback = function()
      apply_topfill(vim.api.nvim_get_current_win())
    end,
  })
end

function M.close_result()
  if result_aug ~= nil then
    pcall(vim.api.nvim_del_augroup_by_id, result_aug)
    result_aug = nil
  end
  if result_win and vim.api.nvim_win_is_valid(result_win) then
    pcall(vim.api.nvim_win_close, result_win, true)
  end
  if result_buf and vim.api.nvim_buf_is_valid(result_buf) then
    pcall(vim.api.nvim_buf_delete, result_buf, { force = true })
  end
  result_win = nil
  result_buf = nil
end

function M.show_result(result)
  M.close_result()

  local score_suffix = result.score and string.format("  score=%d/100", result.score.total) or ""
  local lines = {
    string.format("Cadence [%s] %s", result.exercise_id, result.status),
    string.format(
      "outcome=%s  operation=%s  confidence=%s%s",
      result.outcome.correct and "ok" or "fail",
      result.operation.status,
      result.evidence_confidence,
      score_suffix
    ),
  }
  for _, line in ipairs(result.feedback or {}) do
    table.insert(lines, "- " .. line)
  end
  table.insert(lines, "Retry: :CadenceRetry  |  Close: :CadenceDismiss")

  local max_width = math.max(24, vim.o.columns - 6)
  local width = 24
  for _, line in ipairs(lines) do
    width = math.max(width, #line + 2)
  end
  width = math.min(width, max_width)
  local height = math.min(#lines, math.max(1, vim.o.lines - 4))

  local buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_set_option_value("buftype", "nofile", { buf = buf })
  vim.api.nvim_set_option_value("bufhidden", "wipe", { buf = buf })
  vim.api.nvim_set_option_value("swapfile", false, { buf = buf })
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.api.nvim_set_option_value("modifiable", false, { buf = buf })

  local header_hl = STATUS_HIGHLIGHT[result.status] or "Title"
  vim.api.nvim_buf_set_extmark(buf, result_ns, 0, 0, {
    end_col = #lines[1],
    hl_group = header_hl,
  })
  vim.api.nvim_buf_set_extmark(buf, result_ns, #lines - 1, 0, {
    end_col = #lines[#lines],
    hl_group = "NonText",
  })

  local col = math.max(0, vim.o.columns - 2)
  local ok, win = pcall(vim.api.nvim_open_win, buf, false, {
    relative = "editor",
    anchor = "NE",
    row = 1,
    col = col,
    width = width,
    height = height,
    style = "minimal",
    border = "rounded",
    focusable = false,
    zindex = 50,
  })

  if not ok then
    pcall(vim.api.nvim_buf_delete, buf, { force = true })
    return
  end

  result_buf = buf
  result_win = win
  result_aug = vim.api.nvim_create_augroup("CadenceResultFloat", { clear = true })
  vim.api.nvim_create_autocmd({ "CursorMoved", "InsertEnter", "BufLeave" }, {
    group = result_aug,
    once = true,
    callback = function()
      M.close_result()
    end,
  })
end

return M

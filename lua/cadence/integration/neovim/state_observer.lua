local M = {}

local VISUAL_MODES = {
  v = true,
  V = true,
  ["\22"] = true,
}

local function read_undo_seq(buf)
  local ok, seq = pcall(vim.api.nvim_buf_call, buf, function()
    return vim.fn.undotree().seq_cur
  end)
  if ok then
    return seq
  end
  return nil
end

local function read_selection(mode)
  if not VISUAL_MODES[mode] then
    return nil
  end
  local anchor = vim.fn.getpos("v")
  local cursor = vim.fn.getpos(".")
  return {
    mode = mode,
    anchor = { anchor[2], math.max(0, anchor[3] - 1) },
    cursor = { cursor[2], math.max(0, cursor[3] - 1) },
  }
end

local function read_folds(exercise_buf, exercise_win, line_count)
  local closed_lines = {}
  if not exercise_win
    or not vim.api.nvim_win_is_valid(exercise_win)
    or vim.api.nvim_win_get_buf(exercise_win) ~= exercise_buf
  then
    return { closed_lines = closed_lines }
  end
  pcall(vim.api.nvim_win_call, exercise_win, function()
    for line = 1, line_count do
      if vim.fn.foldclosed(line) ~= -1 then
        closed_lines[line] = true
      end
    end
  end)
  return { closed_lines = closed_lines }
end

local function read_windows(exercise_tab)
  local tab = (exercise_tab and vim.api.nvim_tabpage_is_valid(exercise_tab))
    and exercise_tab
    or vim.api.nvim_get_current_tabpage()
  local non_floating = {}
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(tab)) do
    local cfg = vim.api.nvim_win_get_config(win)
    if cfg.relative == "" then
      table.insert(non_floating, win)
    end
  end
  local active_win = vim.api.nvim_get_current_win()
  local active_buf = vim.api.nvim_win_is_valid(active_win) and vim.api.nvim_win_get_buf(active_win) or nil
  local active_lines = (active_buf and vim.api.nvim_buf_is_valid(active_buf))
    and vim.api.nvim_buf_get_lines(active_buf, 0, -1, false)
    or {}
  return {
    count = #non_floating,
    active_lines = active_lines,
  }
end

function M.capture(exercise_buf, exercise_win, exercise_tab)
  local mode = vim.api.nvim_get_mode().mode
  local tab_valid = exercise_tab ~= nil and vim.api.nvim_tabpage_is_valid(exercise_tab)
  local buf_valid = exercise_buf ~= nil and vim.api.nvim_buf_is_valid(exercise_buf)
  local effective_buf = exercise_buf

  if not buf_valid and tab_valid then
    local cur_buf = vim.api.nvim_get_current_buf()
    if vim.api.nvim_get_current_tabpage() == exercise_tab and vim.api.nvim_buf_is_valid(cur_buf) then
      effective_buf = cur_buf
      buf_valid = true
    end
  end

  if not buf_valid then
    return {
      buf_valid = false,
      in_exercise_buf = false,
      lines = {},
      cursor = nil,
      mode = mode,
      selection = nil,
      folds = { closed_lines = {} },
      windows = read_windows(exercise_tab),
      changedtick = nil,
      undo_seq = nil,
    }
  end

  local current_buf = vim.api.nvim_get_current_buf()
  local in_exercise_buf = tab_valid and (vim.api.nvim_get_current_tabpage() == exercise_tab) or (current_buf == effective_buf)
  local lines = vim.api.nvim_buf_get_lines(effective_buf, 0, -1, false)

  local cursor = nil
  if exercise_win ~= nil
    and vim.api.nvim_win_is_valid(exercise_win)
    and vim.api.nvim_win_get_buf(exercise_win) == effective_buf
  then
    cursor = vim.api.nvim_win_get_cursor(exercise_win)
  elseif in_exercise_buf then
    cursor = vim.api.nvim_win_get_cursor(0)
  end

  return {
    buf_valid = true,
    in_exercise_buf = in_exercise_buf,
    lines = lines,
    cursor = cursor,
    mode = mode,
    selection = in_exercise_buf and read_selection(mode) or nil,
    folds = read_folds(effective_buf, exercise_win, #lines),
    windows = read_windows(exercise_tab),
    changedtick = vim.api.nvim_buf_get_changedtick(effective_buf),
    undo_seq = read_undo_seq(effective_buf),
  }
end

return M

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

function M.capture(exercise_buf, exercise_win)
  local mode = vim.api.nvim_get_mode().mode
  local buf_valid = exercise_buf ~= nil and vim.api.nvim_buf_is_valid(exercise_buf)

  if not buf_valid then
    return {
      buf_valid = false,
      in_exercise_buf = false,
      lines = {},
      cursor = nil,
      mode = mode,
      selection = nil,
      changedtick = nil,
      undo_seq = nil,
    }
  end

  local current_buf = vim.api.nvim_get_current_buf()
  local in_exercise_buf = current_buf == exercise_buf
  local lines = vim.api.nvim_buf_get_lines(exercise_buf, 0, -1, false)

  local cursor = nil
  if exercise_win ~= nil
    and vim.api.nvim_win_is_valid(exercise_win)
    and vim.api.nvim_win_get_buf(exercise_win) == exercise_buf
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
    changedtick = vim.api.nvim_buf_get_changedtick(exercise_buf),
    undo_seq = read_undo_seq(exercise_buf),
  }
end

return M

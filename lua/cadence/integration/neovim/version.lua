local M = {}

M.MIN_VERSION = "0.12.0"

function M.is_supported()
  return vim.fn.has("nvim-0.12") == 1
end

function M.assert_supported()
  if not M.is_supported() then
    return false, "Cadence requires Neovim >= " .. M.MIN_VERSION
  end
  return true
end

return M

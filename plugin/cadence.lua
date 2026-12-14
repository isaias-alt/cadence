if vim.g.loaded_cadence == 1 then
  return
end
if vim.fn.has("nvim-0.12") ~= 1 then
  return
end
vim.g.loaded_cadence = 1
local cadence = require("cadence")
if not cadence.is_initialized() then
  cadence.setup()
end

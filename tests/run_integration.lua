package.path = "./lua/?.lua;./lua/?/init.lua;./tests/?.lua;./tests/?/init.lua;" .. package.path

local files = vim.fn.glob("tests/integration/*_spec.lua", false, true)
table.sort(files)

local runner = require("lib.runner")
local ok = runner.run(files)
if not ok then
  os.exit(1)
end
os.exit(0)

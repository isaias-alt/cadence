package.path = "./lua/?.lua;./lua/?/init.lua;./tests/?.lua;./tests/?/init.lua"

local function collect_unit_specs()
  if _G.vim and _G.vim.fn and _G.vim.fn.glob then
    local files = _G.vim.fn.glob("tests/unit/*_spec.lua", false, true)
    table.sort(files)
    return files
  end
  return {}
end

local files = collect_unit_specs()

local preload_loader = package.loaders[1]
local function pure_lua_loader(name)
  local rel = name:gsub("%.", "/")
  local missing = {}
  for pattern in package.path:gmatch("[^;]+") do
    local filepath = pattern:gsub("%?", rel)
    local handle = io.open(filepath, "r")
    if handle then
      handle:close()
      local chunk, err = loadfile(filepath)
      if not chunk then
        error(err, 0)
      end
      return chunk
    end
    table.insert(missing, "\n\tno file '" .. filepath .. "'")
  end
  return table.concat(missing)
end

package.loaders = { preload_loader, pure_lua_loader }
_G.vim = nil

local runner = require("lib.runner")
local ok = runner.run(files)
if not ok then
  os.exit(1)
end
os.exit(0)

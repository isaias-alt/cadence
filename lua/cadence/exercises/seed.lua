local loader = require("cadence.exercises.loader")

local M = {}

local cached_list = nil
local cached_by_id = nil

local function ensure_loaded()
  if cached_list then
    return
  end
  local ok, definitions = loader.load_core()
  if not ok then
    error(definitions, 2)
  end
  cached_list = definitions
  cached_by_id = {}
  for _, definition in ipairs(definitions) do
    cached_by_id[definition.id] = definition
  end
end

function M.list()
  ensure_loaded()
  local copied = {}
  for i = 1, #cached_list do
    copied[i] = cached_list[i]
  end
  return copied
end

function M.get(id)
  ensure_loaded()
  return cached_by_id[id]
end

return M

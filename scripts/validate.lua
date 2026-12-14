local function detect_repo_root()
  local source = debug.getinfo(1, "S").source
  if source:sub(1, 1) == "@" then
    source = source:sub(2)
  end
  if type(_G.vim) == "table" and _G.vim.fn and type(_G.vim.fn.fnamemodify) == "function" then
    source = _G.vim.fn.fnamemodify(source, ":p")
  end
  local normalized = source:gsub("\\", "/")
  local root = normalized:match("^(.*)/scripts/validate%.lua$")
  if root and root ~= "" then
    return root
  end
  return "."
end

local root = detect_repo_root()
package.path = root .. "/lua/?.lua;" .. root .. "/lua/?/init.lua;" .. package.path

local exercise_loader = require("cadence.exercises.loader")
local exercise_mod = require("cadence.core.exercise")
local registry_mod = require("cadence.core.registry")

local function is_pack_target(path)
  if type(_G.vim) == "table" and _G.vim.fn and _G.vim.fn.isdirectory(path) == 1 then
    return true
  end
  return path == "pack.lua" or path:match("[/\\]pack%.lua$") ~= nil
end

local function is_non_empty_list(tbl)
  if type(tbl) ~= "table" then
    return false, "must return an exercise table or non-empty list of exercises"
  end
  local count = 0
  for k, _ in pairs(tbl) do
    if type(k) ~= "number" or k < 1 or math.floor(k) ~= k then
      return false, "exercise table is missing required string field 'id' or contains non-list keys"
    end
    count = count + 1
  end
  if count == 0 then
    return false, "contains no exercises"
  end
  for i = 1, count do
    if tbl[i] == nil then
      return false, "exercise list must be contiguous starting at index 1"
    end
  end
  return true, nil
end

local function validate_definitions(defs, reg)
  local list_ok, list_err = is_non_empty_list(defs)
  if not list_ok then
    return false, { list_err }
  end
  local errors = {}
  for i, def in ipairs(defs) do
    local ok, norm_or_errs = exercise_mod.validate(def)
    if not ok then
      table.insert(errors, string.format("#%d: %s", i, table.concat(norm_or_errs, "; ")))
    else
      local reg_ok, reg_err = reg:register(norm_or_errs)
      if not reg_ok then
        table.insert(errors, string.format("#%d: %s", i, tostring(reg_err)))
      end
    end
  end
  return #errors == 0, errors
end

local targets = {}
for i = 1, #arg do
  table.insert(targets, arg[i])
end

if #targets == 0 then
  local ok, defs_or_err = exercise_loader.load_core()
  if not ok then
    io.stderr:write("FAIL core: " .. tostring(defs_or_err) .. "\n")
    os.exit(1)
  end
  local valid, errs = validate_definitions(defs_or_err, registry_mod.new())
  if not valid then
    io.stderr:write("FAIL core: " .. table.concat(errs, " | ") .. "\n")
    os.exit(1)
  end
  io.stdout:write(string.format("OK   core (%d exercises)\n", #defs_or_err))
  os.exit(0)
end

local shared_reg = registry_mod.new()
local all_ok = true
for _, path in ipairs(targets) do
  if is_pack_target(path) then
    local ok, pack_or_err = exercise_loader.load_pack(path)
    if not ok then
      all_ok = false
      io.stderr:write(string.format("FAIL %s: %s\n", path, tostring(pack_or_err)))
    else
      local valid, errs = validate_definitions(pack_or_err.definitions, shared_reg)
      if not valid then
        all_ok = false
        io.stderr:write(string.format("FAIL %s: %s\n", path, table.concat(errs, " | ")))
      else
        io.stdout:write(string.format("OK   %s (pack %s, %d exercises)\n", path, pack_or_err.meta.id, #pack_or_err.definitions))
      end
    end
  else
    local ok, defs_or_err = exercise_loader.load_file(path)
    if not ok then
      all_ok = false
      io.stderr:write(string.format("FAIL %s: %s\n", path, tostring(defs_or_err)))
    else
      local valid, errs = validate_definitions(defs_or_err, shared_reg)
      if not valid then
        all_ok = false
        io.stderr:write(string.format("FAIL %s: %s\n", path, table.concat(errs, " | ")))
      else
        io.stdout:write(string.format("OK   %s (%d exercises)\n", path, #defs_or_err))
      end
    end
  end
end

os.exit(all_ok and 0 or 1)

local exercise_mod = require("cadence.core.exercise")

local M = {}

local function is_non_empty_string(value)
  return type(value) == "string" and value ~= ""
end

local function clone_table(tbl)
  local copy = {}
  for k, v in pairs(tbl) do
    copy[k] = v
  end
  return copy
end

function M.validate_semantic_mappings(declarations)
  if declarations == nil then
    return true, {}
  end
  if type(declarations) ~= "table" then
    return false, { "semantic_mappings must be a list" }
  end

  local errors = {}
  local normalized = {}

  for i, item in ipairs(declarations) do
    local prefix = "semantic_mappings[" .. i .. "]"
    if type(item) ~= "table" then
      table.insert(errors, prefix .. " must be a table")
    else
      if not is_non_empty_string(item.mode) then
        table.insert(errors, prefix .. ".mode must be a non-empty string")
      end
      if not is_non_empty_string(item.lhs) then
        table.insert(errors, prefix .. ".lhs must be a non-empty string")
      end
      if item.desc ~= nil and type(item.desc) ~= "string" then
        table.insert(errors, prefix .. ".desc must be a string")
      end
      local before = #errors
      exercise_mod.validate_operation(item.operation, prefix .. ".operation", errors)
      if #errors == before and is_non_empty_string(item.mode) and is_non_empty_string(item.lhs) then
        table.insert(normalized, {
          mode = item.mode,
          lhs = item.lhs,
          operation = clone_table(item.operation),
          desc = item.desc or "",
        })
      end
    end
  end

  if #errors > 0 then
    return false, errors
  end

  return true, normalized
end

function M.index_semantic_mappings(declarations)
  local index = {}
  if type(declarations) ~= "table" then
    return index
  end
  for _, item in ipairs(declarations) do
    if type(item) == "table" and is_non_empty_string(item.mode) and is_non_empty_string(item.lhs) then
      index[item.mode .. ":" .. item.lhs] = item
    end
  end
  return index
end

return M

local M = {}

local function normalize_lhs(lhs)
  local termcodes = vim.api.nvim_replace_termcodes(lhs, true, false, true)
  return vim.fn.keytrans(termcodes)
end

M.normalize_lhs = normalize_lhs

local function classify_mapping(entry, scope, mode, lhs, normalized)
  local kind = "rhs_map"
  if entry.expr == 1 then
    kind = "expr_map"
  elseif entry.callback ~= nil and entry.rhs == nil then
    kind = "opaque_lua_callback"
  end
  return {
    mode = mode,
    lhs = lhs,
    normalized_lhs = normalized,
    scope = scope,
    kind = kind,
    rhs = entry.rhs,
    desc = entry.desc,
  }
end

local function is_builtin_diagnostic_map(entry, mode, target_lhs)
  if mode ~= "n" or (target_lhs ~= "]d" and target_lhs ~= "[d") then
    return false
  end
  return type(entry.desc) == "string" and entry.desc:find("^Jump to the .* diagnostic") ~= nil
end

local function find_in_maps(maps, target_lhs, mode)
  for _, entry in ipairs(maps) do
    if normalize_lhs(entry.lhs) == target_lhs and not is_builtin_diagnostic_map(entry, mode, target_lhs) then
      return entry
    end
  end
  return nil
end

function M.inspect(buf, relevant_keys)
  local conflicts = {}
  if type(relevant_keys) ~= "table" or #relevant_keys == 0 then
    return conflicts
  end

  local buf_valid = buf ~= nil and vim.api.nvim_buf_is_valid(buf)
  local buf_cache = {}
  local global_cache = {}

  for _, item in ipairs(relevant_keys) do
    local mode = item.mode
    local target = normalize_lhs(item.lhs)
    local matched = nil
    local scope = nil

    if buf_valid then
      if not buf_cache[mode] then
        buf_cache[mode] = vim.api.nvim_buf_get_keymap(buf, mode)
      end
      matched = find_in_maps(buf_cache[mode], target, mode)
      if matched then
        scope = "buffer"
      end
    end

    if not matched then
      if not global_cache[mode] then
        global_cache[mode] = vim.api.nvim_get_keymap(mode)
      end
      matched = find_in_maps(global_cache[mode], target, mode)
      if matched then
        scope = "global"
      end
    end

    if matched then
      table.insert(conflicts, classify_mapping(matched, scope, mode, item.lhs, target))
    end
  end

  return conflicts
end

return M

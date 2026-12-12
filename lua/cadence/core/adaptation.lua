local configuration = require("cadence.core.configuration")

local M = {}

local function operation_to_native_rhs(op)
  if type(op) ~= "table" then
    return nil
  end
  if op.kind == "motion" then
    return (op.count and tostring(op.count) or "") .. op.key
  end
  if op.kind == "operator_motion" then
    return (op.count and tostring(op.count) or "") .. op.operator .. op.motion
  end
  if op.kind == "operator_text_object" then
    return op.operator .. op.text_object
  end
  if op.kind == "replace_char" and op.char then
    return "r" .. op.char
  end
  return nil
end

local function operations_equivalent(declared_op, expected_op)
  if declared_op.kind ~= expected_op.kind then
    return false
  end
  if expected_op.kind == "motion" then
    return declared_op.key == expected_op.key
      and (expected_op.count == nil or declared_op.count == expected_op.count)
  end
  if expected_op.kind == "operator_motion" then
    return declared_op.operator == expected_op.operator
      and declared_op.motion == expected_op.motion
      and (expected_op.count == nil or declared_op.count == expected_op.count)
  end
  if expected_op.kind == "operator_text_object" then
    return declared_op.operator == expected_op.operator
      and declared_op.text_object == expected_op.text_object
  end
  if expected_op.kind == "visual_operator" then
    return declared_op.operator == expected_op.operator
      and (expected_op.visual_mode == nil or declared_op.visual_mode == expected_op.visual_mode)
      and (expected_op.text_object == nil or declared_op.text_object == expected_op.text_object)
  end
  if expected_op.kind == "replace_char" then
    return expected_op.char == nil or declared_op.char == expected_op.char
  end
  if expected_op.kind == "register_op" then
    return (expected_op.operator == nil or declared_op.operator == expected_op.operator)
      and (expected_op.register == nil or declared_op.register == expected_op.register)
  end
  if expected_op.kind == "search" then
    return (expected_op.direction == nil or declared_op.direction == expected_op.direction)
      and (expected_op.pattern == nil or declared_op.pattern == expected_op.pattern)
  end
  if expected_op.kind == "dot_repeat" then
    return true
  end
  return false
end

function M.adapt_exercise(exercise, env_snapshot, semantic_mappings)
  local env = env_snapshot or {}
  local declared_list = semantic_mappings or {}
  local declared_index = configuration.index_semantic_mappings(declared_list)
  local expected_ops = exercise.expected_operations or {}

  local equivalents = {}
  local seen_eq = {}

  for _, decl in ipairs(declared_list) do
    for _, expected in ipairs(expected_ops) do
      if operations_equivalent(decl.operation, expected) then
        local key = "declared:" .. decl.mode .. ":" .. decl.lhs
        if not seen_eq[key] then
          seen_eq[key] = true
          table.insert(equivalents, {
            lhs = decl.lhs,
            mode = decl.mode,
            source = "declared",
            operation = decl.operation,
          })
        end
        break
      end
    end
  end

  local user_mappings = env.user_mappings or {}
  for _, mapping in ipairs(user_mappings) do
    if mapping.rhs and not mapping.expr then
      for _, expected in ipairs(expected_ops) do
        local native_rhs = operation_to_native_rhs(expected)
        if native_rhs and mapping.rhs == native_rhs and mapping.normalized_lhs ~= native_rhs then
          local key = "rhs:" .. mapping.mode .. ":" .. mapping.normalized_lhs
          if not seen_eq[key] then
            seen_eq[key] = true
            table.insert(equivalents, {
              lhs = mapping.lhs,
              mode = mapping.mode,
              source = "rhs_map",
              rhs = mapping.rhs,
              operation = expected,
            })
          end
          break
        end
      end
    end
  end

  local warnings = {}
  for _, conflict in ipairs(env.conflicts or {}) do
    local lookup = (conflict.mode or "") .. ":" .. (conflict.normalized_lhs or conflict.lhs or "")
    if conflict.kind == "opaque_lua_callback" then
      if not declared_index[lookup] then
        table.insert(
          warnings,
          string.format(
            "Key '%s' is shadowed by an opaque Lua callback; declare it in semantic_mappings.",
            conflict.lhs
          )
        )
      end
    elseif conflict.kind == "rhs_map" or conflict.kind == "expr_map" then
      table.insert(
        warnings,
        string.format("Key '%s' is remapped (%s).", conflict.lhs, conflict.kind)
      )
    end
  end

  local banner_notes = {}
  for _, eq in ipairs(equivalents) do
    table.insert(banner_notes, {
      kind = "info",
      text = string.format("Adapted mapping available: %s (%s)", eq.lhs, eq.source),
    })
  end
  for _, warning in ipairs(warnings) do
    table.insert(banner_notes, {
      kind = "warn",
      text = warning,
    })
  end

  return {
    is_adapted = #equivalents > 0 or #warnings > 0,
    equivalents = equivalents,
    warnings = warnings,
    banner_notes = banner_notes,
  }
end

function M.build_environment_report(env_snapshot, semantic_mappings)
  local env = env_snapshot or {}
  local declared_list = semantic_mappings or {}
  local declared_index = configuration.index_semantic_mappings(declared_list)

  local conflicts = {}
  local undeclared_opaque_count = 0

  for _, conflict in ipairs(env.core_conflicts or {}) do
    local lookup = (conflict.mode or "") .. ":" .. (conflict.normalized_lhs or conflict.lhs or "")
    local classification = conflict.kind
    if conflict.kind == "opaque_lua_callback" then
      if declared_index[lookup] then
        classification = "declared_lua_callback"
      else
        undeclared_opaque_count = undeclared_opaque_count + 1
      end
    end
    table.insert(conflicts, {
      mode = conflict.mode,
      lhs = conflict.lhs,
      scope = conflict.scope,
      kind = classification,
      rhs = conflict.rhs,
      desc = conflict.desc,
    })
  end

  local options_copy = {}
  for k, v in pairs(env.options or {}) do
    options_copy[k] = v
  end

  return {
    neovim_version = env.neovim_version or "unknown",
    options = options_copy,
    conflicts = conflicts,
    undeclared_opaque_count = undeclared_opaque_count,
    declared_semantic_count = #declared_list,
  }
end

return M

local exercise_mod = require("cadence.core.exercise")

local M = {}

local function has_skill(skills, target)
  for _, skill in ipairs(skills or {}) do
    if skill == target then
      return true
    end
  end
  return false
end

local function matches_filter(ex, filter)
  if not filter then
    return true
  end
  if filter.topic and ex.topic ~= filter.topic then
    return false
  end
  if filter.pack and ex.pack ~= filter.pack then
    return false
  end
  if filter.stage and ex.stage ~= filter.stage then
    return false
  end
  if filter.kind and ex.kind ~= filter.kind then
    return false
  end
  if filter.skill and not has_skill(ex.skills, filter.skill) then
    return false
  end
  return true
end

function M.new()
  local order = {}
  local by_id = {}

  local registry = {}

  function registry:register(definition, opts)
    opts = opts or {}
    local valid, normalized_or_errors = exercise_mod.validate(definition)
    if not valid then
      return false, table.concat(normalized_or_errors, "; ")
    end

    local normalized = normalized_or_errors
    if by_id[normalized.id] and not opts.replace then
      return false, "duplicate exercise id: " .. normalized.id
    end

    if not by_id[normalized.id] then
      table.insert(order, normalized.id)
    end
    by_id[normalized.id] = normalized
    return true, normalized
  end

  function registry:register_many(definitions, opts)
    opts = opts or {}
    if type(definitions) ~= "table" then
      return false, "exercise definitions must be a list"
    end

    local validated = {}
    local seen = {}
    for i, definition in ipairs(definitions) do
      local valid, normalized_or_errors = exercise_mod.validate(definition)
      if not valid then
        return false, string.format("exercise[%d]: %s", i, table.concat(normalized_or_errors, "; "))
      end
      local normalized = normalized_or_errors
      if (by_id[normalized.id] or seen[normalized.id]) and not opts.replace then
        return false, "duplicate exercise id: " .. normalized.id
      end
      seen[normalized.id] = true
      table.insert(validated, normalized)
    end

    for _, normalized in ipairs(validated) do
      if not by_id[normalized.id] then
        table.insert(order, normalized.id)
      end
      by_id[normalized.id] = normalized
    end
    return true, validated
  end

  function registry:get(id)
    return by_id[id]
  end

  function registry:count()
    return #order
  end

  function registry:list(filter)
    local result = {}
    for _, id in ipairs(order) do
      local ex = by_id[id]
      if matches_filter(ex, filter) then
        table.insert(result, ex)
      end
    end
    return result
  end

  function registry:topics()
    local counts = {}
    local topic_order = {}
    for _, id in ipairs(order) do
      local topic = by_id[id].topic
      if not counts[topic] then
        counts[topic] = 0
        table.insert(topic_order, topic)
      end
      counts[topic] = counts[topic] + 1
    end
    local result = {}
    for _, topic in ipairs(topic_order) do
      table.insert(result, { topic = topic, count = counts[topic] })
    end
    return result
  end

  function registry:next_after(id)
    if id == nil then
      return order[1] and by_id[order[1]] or nil
    end
    for i, current_id in ipairs(order) do
      if current_id == id then
        local next_id = order[i + 1]
        return next_id and by_id[next_id] or nil
      end
    end
    return nil
  end

  return registry
end

return M

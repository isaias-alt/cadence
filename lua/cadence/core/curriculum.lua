local M = {}

local TOPIC_METADATA = {
  ["basic-navigation"] = { stage = "native", optional = false, prerequisites = {} },
  ["word-motions"] = { stage = "native", optional = false, prerequisites = { "basic-navigation" } },
  ["line-navigation"] = { stage = "native", optional = false, prerequisites = { "basic-navigation" } },
  ["document-navigation"] = { stage = "native", optional = false, prerequisites = { "basic-navigation" } },
  ["character-navigation"] = { stage = "native", optional = false, prerequisites = { "line-navigation" } },
  ["operators"] = { stage = "native", optional = false, prerequisites = { "word-motions" } },
  ["text-objects"] = { stage = "native", optional = false, prerequisites = { "operators" } },
  ["insert-modes"] = { stage = "native", optional = false, prerequisites = { "basic-navigation" } },
  ["visual-editing"] = { stage = "native", optional = false, prerequisites = { "operators" } },
  ["search"] = { stage = "native", optional = false, prerequisites = { "basic-navigation" } },
  ["replacement"] = { stage = "native", optional = false, prerequisites = { "search" } },
  ["registers"] = { stage = "native", optional = false, prerequisites = { "operators" } },
  ["repeat-and-undo"] = { stage = "native", optional = false, prerequisites = { "operators" } },
  ["marks-and-jumps"] = { stage = "native", optional = false, prerequisites = { "document-navigation" } },
  ["ex-commands"] = { stage = "native", optional = false, prerequisites = { "replacement" } },
  ["neovim-native"] = { stage = "native", optional = false, prerequisites = { "ex-commands" } },
  ["diagnostics"] = { stage = "native", optional = false, prerequisites = { "neovim-native" } },
  ["buffers"] = { stage = "native", optional = false, prerequisites = { "neovim-native" } },
  ["windows"] = { stage = "native", optional = false, prerequisites = { "neovim-native" } },
  ["tabs"] = { stage = "native", optional = false, prerequisites = { "windows" } },
  ["combined"] = { stage = "native", optional = false, prerequisites = { "operators", "text-objects" } },
  ["challenges"] = { stage = "native", optional = false, prerequisites = { "combined" } },
  ["macros"] = { stage = "automation", optional = true, prerequisites = { "registers", "repeat-and-undo" } },
}

local function copy_array(items)
  local out = {}
  for i = 1, #(items or {}) do
    out[i] = items[i]
  end
  return out
end

local function is_proficient_state(state)
  return state == "proficient" or state == "consistent"
end

function M.new(registry, progress)
  local curriculum = {}

  local function collect_topic_skills(exercises)
    local set = {}
    local list = {}
    for _, ex in ipairs(exercises) do
      for _, skill in ipairs(ex.skills or {}) do
        if not set[skill] then
          set[skill] = true
          table.insert(list, skill)
        end
      end
    end
    table.sort(list)
    return list
  end

  local function is_topic_satisfied(topic, visited)
    local exercises = registry:list({ topic = topic })
    if #exercises == 0 then
      return true
    end
    local completed = 0
    for _, ex in ipairs(exercises) do
      local stats = progress:exercise_stats(ex.id)
      if stats.successful > 0 then
        completed = completed + 1
      end
    end
    if completed == #exercises then
      return true
    end
    local skills = collect_topic_skills(exercises)
    if #skills > 0 then
      local all_proficient = true
      for _, skill in ipairs(skills) do
        if not is_proficient_state(progress:skill_proficiency(skill).state) then
          all_proficient = false
          break
        end
      end
      if all_proficient then
        return true
      end
    end
    return false
  end

  function curriculum:topic_status(topic)
    local exercises = registry:list({ topic = topic })
    local meta = TOPIC_METADATA[topic]
    local stage = (meta and meta.stage) or (exercises[1] and exercises[1].stage) or "custom"
    local optional = meta ~= nil and meta.optional or (stage == "automation" or stage == "custom")
    local prerequisites = copy_array(meta and meta.prerequisites or {})

    local completed = 0
    local attempted = 0
    for _, ex in ipairs(exercises) do
      local stats = progress:exercise_stats(ex.id)
      if stats.attempts > 0 then
        attempted = attempted + 1
      end
      if stats.successful > 0 then
        completed = completed + 1
      end
    end

    local prerequisites_met = true
    for _, prereq in ipairs(prerequisites) do
      if #registry:list({ topic = prereq }) > 0 and not is_topic_satisfied(prereq, {}) then
        prerequisites_met = false
        break
      end
    end

    local skills = collect_topic_skills(exercises)
    local skippable = false
    if #skills > 0 and completed < #exercises then
      skippable = true
      for _, skill in ipairs(skills) do
        if not is_proficient_state(progress:skill_proficiency(skill).state) then
          skippable = false
          break
        end
      end
    end

    local status = "not_started"
    if #exercises > 0 and completed == #exercises then
      status = "completed"
    elseif skippable then
      status = "skippable"
    elseif attempted > 0 then
      status = "in_progress"
    end

    return {
      topic = topic,
      stage = stage,
      optional = optional,
      total_exercises = #exercises,
      completed_exercises = completed,
      prerequisites = prerequisites,
      prerequisites_met = prerequisites_met,
      skippable = skippable,
      status = status,
    }
  end

  function curriculum:overview()
    local out = {}
    for _, entry in ipairs(registry:topics()) do
      table.insert(out, self:topic_status(entry.topic))
    end
    return out
  end

  function curriculum:recommended_next()
    local topics = self:overview()
    for _, info in ipairs(topics) do
      if not info.optional and info.prerequisites_met and info.status ~= "completed" and not info.skippable then
        for _, ex in ipairs(registry:list({ topic = info.topic })) do
          if progress:exercise_stats(ex.id).successful == 0 then
            return ex
          end
        end
      end
    end
    return nil
  end

  return curriculum
end

return M

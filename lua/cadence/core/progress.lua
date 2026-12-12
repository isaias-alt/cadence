local M = {}

M.SCHEMA_VERSION = 1

local function copy_array(items)
  local out = {}
  for i = 1, #(items or {}) do
    out[i] = items[i]
  end
  return out
end

local function copy_record(record)
  local out = {}
  for k, v in pairs(record) do
    if k == "skills" and type(v) == "table" then
      out[k] = copy_array(v)
    else
      out[k] = v
    end
  end
  return out
end

local function is_clean_success(attempt)
  return attempt.status == "successful" and attempt.evidence_confidence ~= "low"
end

local function has_skill(skills, target)
  for _, skill in ipairs(skills or {}) do
    if skill == target then
      return true
    end
  end
  return false
end

local function compute_recent_rate(matching, window)
  if #matching == 0 then
    return 0
  end
  local start_idx = math.max(1, #matching - window + 1)
  local total = 0
  local clean = 0
  for i = start_idx, #matching do
    total = total + 1
    if is_clean_success(matching[i]) then
      clean = clean + 1
    end
  end
  return clean / total
end

function M.new(store, opts)
  opts = opts or {}
  local clock = opts.clock or function()
    return os.date("!%Y-%m-%dT%H:%M:%SZ")
  end

  local attempts = {}
  local initial_load_error = nil

  if store and type(store.load) == "function" then
    local data, load_err = store.load()
    if load_err then
      initial_load_error = load_err
    elseif type(data) == "table" and type(data.attempts) == "table" then
      for i = 1, #data.attempts do
        if type(data.attempts[i]) == "table" then
          table.insert(attempts, copy_record(data.attempts[i]))
        end
      end
    end
  end

  local progress = {}

  function progress:load_error()
    return initial_load_error
  end

  function progress:record_attempt(exercise, result)
    local record = {
      attempt_id = #attempts + 1,
      exercise_id = result.exercise_id,
      status = result.status,
      outcome_correct = result.outcome and result.outcome.correct == true or false,
      operation_status = result.operation and result.operation.status or "not_required",
      evidence_confidence = result.evidence_confidence or "low",
      skills = copy_array(exercise and exercise.skills or {}),
      undo_count = result.precision and result.precision.undo_count or 0,
      buffer_mutations = result.precision and result.precision.buffer_mutations or 0,
      timestamp = clock(),
    }

    table.insert(attempts, record)

    if store and type(store.save) == "function" then
      local payload = {
        schema_version = M.SCHEMA_VERSION,
        attempts = {},
      }
      for i = 1, #attempts do
        payload.attempts[i] = copy_record(attempts[i])
      end
      local ok, save_err = store.save(payload)
      if not ok then
        return false, save_err, copy_record(record)
      end
    end

    return true, copy_record(record)
  end

  function progress:attempts(exercise_id)
    local out = {}
    for _, attempt in ipairs(attempts) do
      if exercise_id == nil or attempt.exercise_id == exercise_id then
        table.insert(out, copy_record(attempt))
      end
    end
    return out
  end

  function progress:exercise_stats(exercise_id)
    local stats = {
      exercise_id = exercise_id,
      attempts = 0,
      successful = 0,
      partially_successful = 0,
      inconclusive = 0,
      unsuccessful = 0,
      last_status = nil,
      last_attempt_at = nil,
    }

    for _, attempt in ipairs(attempts) do
      if attempt.exercise_id == exercise_id then
        stats.attempts = stats.attempts + 1
        if stats[attempt.status] ~= nil then
          stats[attempt.status] = stats[attempt.status] + 1
        end
        stats.last_status = attempt.status
        stats.last_attempt_at = attempt.timestamp
      end
    end

    return stats
  end

  function progress:skill_proficiency(skill)
    local matching = {}
    local clean_successes = 0
    local distinct_success_set = {}
    local distinct_success_count = 0

    for _, attempt in ipairs(attempts) do
      if has_skill(attempt.skills, skill) then
        table.insert(matching, attempt)
        if is_clean_success(attempt) then
          clean_successes = clean_successes + 1
          if not distinct_success_set[attempt.exercise_id] then
            distinct_success_set[attempt.exercise_id] = true
            distinct_success_count = distinct_success_count + 1
          end
        end
      end
    end

    local total = #matching
    local recent_rate = compute_recent_rate(matching, 5)
    local state = "not_introduced"

    if total == 0 then
      state = "not_introduced"
    elseif clean_successes == 0 then
      state = "introduced"
    elseif clean_successes == 1 then
      state = "practicing"
    elseif clean_successes >= 5 and distinct_success_count >= 2 and recent_rate >= 0.85 then
      state = "consistent"
    elseif clean_successes >= 3 and distinct_success_count >= 2 and recent_rate >= 0.70 then
      state = "proficient"
    else
      state = "developing"
    end

    return {
      skill = skill,
      state = state,
      attempts = total,
      clean_successes = clean_successes,
      distinct_exercises = distinct_success_count,
      recent_success_rate = recent_rate,
    }
  end

  function progress:summary()
    local attempted_set = {}
    local completed_set = {}
    local skill_set = {}
    local skill_names = {}

    for _, attempt in ipairs(attempts) do
      attempted_set[attempt.exercise_id] = true
      if is_clean_success(attempt) then
        completed_set[attempt.exercise_id] = true
      end
      for _, skill in ipairs(attempt.skills or {}) do
        if not skill_set[skill] then
          skill_set[skill] = true
          table.insert(skill_names, skill)
        end
      end
    end

    table.sort(skill_names)

    local exercises_attempted = 0
    for _ in pairs(attempted_set) do
      exercises_attempted = exercises_attempted + 1
    end

    local exercises_completed = 0
    for _ in pairs(completed_set) do
      exercises_completed = exercises_completed + 1
    end

    local skills = {}
    local weak_areas = {}
    for _, skill in ipairs(skill_names) do
      local entry = self:skill_proficiency(skill)
      table.insert(skills, entry)
      if entry.attempts >= 2 and entry.recent_success_rate < 0.6 then
        table.insert(weak_areas, skill)
      end
    end

    return {
      total_attempts = #attempts,
      exercises_attempted = exercises_attempted,
      exercises_completed = exercises_completed,
      skills = skills,
      weak_areas = weak_areas,
    }
  end

  return progress
end

return M

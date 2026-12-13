local exercise_mod = require("cadence.core.exercise")
local evidence_mod = require("cadence.evaluation.evidence")
local adaptation_mod = require("cadence.core.adaptation")

local M = {}

function M.new(adapter, evaluator_mod, opts)
  if type(adapter) ~= "table" then
    error("session requires an adapter", 2)
  end
  if type(evaluator_mod) ~= "table" then
    error("session requires an evaluator", 2)
  end

  opts = opts or {}
  local semantic_mappings = opts.semantic_mappings or {}

  local state = "idle"
  local active = nil
  local last_exercise = nil
  local last_result = nil

  local session = {}

  function session:status()
    return state
  end

  function session:current()
    return active
  end

  function session:last_exercise()
    return last_exercise
  end

  function session:last_result()
    return last_result
  end

  function session:matches_target()
    if state ~= "active" or not active then
      return false
    end
    local snapshot = adapter.capture_state()
    local matched = evaluator_mod.matches_target_state(active.exercise, snapshot)
    return matched
  end

  function session:live_outcome()
    if state ~= "active" or not active then
      return false, nil, 0
    end
    local snapshot = adapter.capture_state()
    local matched, outcome = evaluator_mod.matches_target_state(active.exercise, snapshot)
    local raw_events = type(adapter.peek_events) == "function" and adapter.peek_events() or {}
    return matched, outcome, #raw_events
  end

  function session:is_auto_check_ready()
    if state ~= "active" or not active then
      return false
    end
    local snapshot = adapter.capture_state()
    local matched = evaluator_mod.matches_target_state(active.exercise, snapshot)
    if not matched then
      return false
    end
    local has_peek = type(adapter.peek_events) == "function"
    local raw_events = has_peek and adapter.peek_events() or nil
    if raw_events ~= nil and #raw_events == 0 then
      return false
    end
    if (active.initial_matches_target or active.exercise.evaluation_mode == "workflow") and raw_events ~= nil then
      local summary = evidence_mod.analyze(raw_events, active.conflicts, semantic_mappings)
      local preview = evaluator_mod.evaluate(active.exercise, active.initial_state, snapshot, summary)
      return preview.operation.status == "matched"
    end
    return true
  end

  function session:start(definition)
    if state == "active" then
      return false, "an exercise session is already active"
    end

    local valid, normalized_or_errors = exercise_mod.validate(definition)
    if not valid then
      return false, table.concat(normalized_or_errors, "; ")
    end
    local normalized = normalized_or_errors

    local conflicts = adapter.inspect_conflicts(normalized.relevant_keys)
    local user_mappings = type(adapter.inspect_user_mappings) == "function"
      and adapter.inspect_user_mappings()
      or {}
    local adaptation = adaptation_mod.adapt_exercise(
      normalized,
      { conflicts = conflicts, user_mappings = user_mappings },
      semantic_mappings
    )

    local prepared, prepare_err = adapter.prepare_exercise(normalized)
    if not prepared then
      return false, prepare_err or "failed to prepare exercise environment"
    end

    local initial_snapshot = adapter.capture_state()
    local initial_matches_target = evaluator_mod.matches_target_state(normalized, initial_snapshot)
    adapter.start_observation()

    active = {
      exercise = normalized,
      conflicts = conflicts,
      adaptation = adaptation,
      initial_state = initial_snapshot,
      initial_matches_target = initial_matches_target,
      revealed_hints = {},
    }
    last_exercise = normalized
    state = "active"

    return true, active
  end

  function session:revealed_hints()
    if not active then
      return {}
    end
    local copy = {}
    for i, hint in ipairs(active.revealed_hints) do
      copy[i] = hint
    end
    return copy
  end

  function session:next_hint()
    if state ~= "active" or not active then
      return false, "no active exercise session"
    end
    local hints = active.exercise.hints or {}
    if #hints == 0 then
      return false, "no hints available for this exercise"
    end
    local next_index = #active.revealed_hints + 1
    if next_index > #hints then
      return false, "all hints already shown"
    end
    local text = hints[next_index]
    table.insert(active.revealed_hints, text)
    return true, {
      index = next_index,
      total = #hints,
      text = text,
      revealed = self:revealed_hints(),
    }
  end

  function session:check()
    if state ~= "active" or not active then
      return false, "no active exercise session"
    end

    local current_session = active
    local raw_events = adapter.stop_observation()
    local final_snapshot = adapter.capture_state()
    adapter.restore_environment()

    local summary = evidence_mod.analyze(raw_events, current_session.conflicts, semantic_mappings)
    local result = evaluator_mod.evaluate(
      current_session.exercise,
      current_session.initial_state,
      final_snapshot,
      summary
    )

    active = nil
    state = "finished"
    last_result = result

    return true, result
  end

  function session:cancel()
    if state ~= "active" or not active then
      return false, "no active exercise session"
    end

    adapter.stop_observation()
    adapter.restore_environment()

    active = nil
    state = "cancelled"

    return true
  end

  function session:retry()
    local target = nil
    if state == "active" and active then
      target = active.exercise
      self:cancel()
    else
      target = last_exercise
    end

    if not target then
      return false, "no exercise to retry"
    end

    return self:start(target)
  end

  return session
end

return M

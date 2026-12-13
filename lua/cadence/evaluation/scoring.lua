local M = {}

local DEFAULT_WEIGHTS = {
  outcome = 0.45,
  operation = 0.25,
  precision = 0.15,
  efficiency = 0.15,
}

local FAILED_OUTCOME_CAP = 40

local function clamp(value, low, high)
  if value < low then
    return low
  end
  if value > high then
    return high
  end
  return value
end

local function round(value)
  return math.floor(value + 0.5)
end

local function count_substantive_operations(operations)
  local count = 0
  for _, op in ipairs(operations or {}) do
    if op.kind ~= "undo" and op.kind ~= "external_mutation" and op.kind ~= "opaque_callback" then
      count = count + 1
    end
  end
  return count
end

local function resolve_weights(scoring_cfg)
  local source = scoring_cfg and scoring_cfg.weights or DEFAULT_WEIGHTS
  local resolved = {}
  for _, key in ipairs({ "outcome", "operation", "precision", "efficiency" }) do
    resolved[key] = source[key] or 0
  end
  return resolved
end

local function score_operation(operation)
  if operation.status == "not_required" then
    return 100
  end
  if operation.status == "inconclusive" then
    return nil
  end
  if operation.status == "unmatched" then
    return 0
  end
  local matched = operation.matched_operations or {}
  local has_direct_or_declared = false
  for _, op in ipairs(matched) do
    if op.certainty == "direct" or op.certainty == "declared" then
      has_direct_or_declared = true
      break
    end
  end
  return has_direct_or_declared and 100 or 85
end

local function expected_undo_count(exercise)
  local count = 0
  for _, spec in ipairs(exercise.expected_operations or {}) do
    if spec.kind == "undo" then
      count = count + 1
    end
  end
  return count
end

local function score_precision(exercise, outcome, precision)
  if not outcome.buf_valid then
    return 0
  end
  local score = 100
  local unexpected_undos = math.max(0, (precision.undo_count or 0) - expected_undo_count(exercise))
  score = score - unexpected_undos * 15
  score = score - (precision.external_mutations or 0) * 25
  local expected_mutations = exercise.scoring and exercise.scoring.expected_buffer_mutations or nil
  if expected_mutations ~= nil and (precision.buffer_mutations or 0) > expected_mutations then
    score = score - ((precision.buffer_mutations - expected_mutations) * 10)
  end
  return clamp(score, 0, 100)
end

local function score_efficiency(exercise, outcome, operation, precision, evidence_summary)
  if not outcome.correct then
    return 0
  end
  local baseline = (exercise.scoring and exercise.scoring.expected_operation_count)
    or math.max(1, #(exercise.expected_operations or {}))
  local observed = count_substantive_operations(evidence_summary.operations)
  local extra = math.max(0, observed - baseline)
  local unexpected_undos = math.max(0, (precision.undo_count or 0) - expected_undo_count(exercise))
  local score = 100 - (extra * 15) - (unexpected_undos * 10)
  if operation.status == "unmatched" then
    score = math.min(score, 50)
  end
  return clamp(score, 0, 100)
end

function M.score(exercise, outcome, operation, precision, evidence_summary)
  local weights = resolve_weights(exercise.scoring)

  local dimensions = {
    outcome = outcome.correct and 100 or 0,
    operation = score_operation(operation),
    precision = score_precision(exercise, outcome, precision),
    efficiency = score_efficiency(exercise, outcome, operation, precision, evidence_summary),
  }

  local excluded = {}
  local active_weight = 0
  local weighted_sum = 0

  for _, key in ipairs({ "outcome", "operation", "precision", "efficiency" }) do
    local dim_score = dimensions[key]
    local weight = weights[key]
    if dim_score == nil then
      table.insert(excluded, key)
    elseif weight > 0 then
      active_weight = active_weight + weight
      weighted_sum = weighted_sum + (dim_score * weight)
    end
  end

  local total = active_weight > 0 and round(weighted_sum / active_weight) or 0
  if not outcome.correct then
    total = math.min(total, FAILED_OUTCOME_CAP)
  end

  return {
    total = clamp(total, 0, 100),
    dimensions = dimensions,
    weights = weights,
    excluded_dimensions = excluded,
    inconclusive_operation = operation.status == "inconclusive",
  }
end

return M

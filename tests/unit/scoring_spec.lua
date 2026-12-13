local runner = ...
local describe = runner.describe
local it = runner.it
local assert = runner.assert

local exercise = require("cadence.core.exercise")
local evidence = require("cadence.evaluation.evidence")
local evaluator = require("cadence.evaluation.evaluator")

local function dw_exercise(extra)
  local def = {
    id = "delete-word-dw",
    title = "Delete word with dw",
    evaluation_mode = "skill",
    initial_state = { lines = { "alpha beta gamma" }, cursor = { 1, 0 } },
    target_state = { lines = { "beta gamma" }, cursor = { 1, 0 }, mode = "n" },
    expected_operations = {
      { kind = "operator_motion", operator = "d", motion = "w" },
    },
  }
  if extra then
    for k, v in pairs(extra) do
      def[k] = v
    end
  end
  local ok, normalized = exercise.validate(def)
  assert.truthy(ok)
  return normalized
end

describe("evaluation.scoring", function()
  it("gives 100 for a clean expected operation with no redundant steps", function()
    local def = dw_exercise()
    local initial = { lines = { "alpha beta gamma" }, cursor = { 1, 0 }, mode = "n", buf_valid = true }
    local final = { lines = { "beta gamma" }, cursor = { 1, 0 }, mode = "n", buf_valid = true }
    local summary = evidence.analyze({
      { kind = "on_key", key = "d", typed = "d", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "mode_changed", from = "n", to = "no", operator = "d", in_exercise_buf = true },
      { kind = "on_key", key = "w", typed = "w", typed_empty = false, mode = "no", exec = "", in_exercise_buf = true },
      { kind = "text_yank", operator = "d", regname = "", regtype = "v", visual = false, in_exercise_buf = true },
      { kind = "buffer_bytes", tick = 2, start_row = 0, start_col = 0, old_end_row = 0, old_end_col = 6, new_end_row = 0, new_end_col = 0 },
      { kind = "mode_changed", from = "no", to = "n", operator = "d", in_exercise_buf = true },
    }, {})

    local result = evaluator.evaluate(def, initial, final, summary)
    assert.equal(result.score.total, 100)
    assert.equal(result.score.dimensions.outcome, 100)
    assert.equal(result.score.dimensions.operation, 100)
    assert.equal(result.score.dimensions.precision, 100)
    assert.equal(result.score.dimensions.efficiency, 100)
  end)

  it("penalizes redundant motions and undos without failing the exercise", function()
    local def = dw_exercise()
    local initial = { lines = { "alpha beta gamma" }, cursor = { 1, 0 }, mode = "n", buf_valid = true }
    local final = { lines = { "beta gamma" }, cursor = { 1, 0 }, mode = "n", buf_valid = true }
    local summary = evidence.analyze({
      { kind = "on_key", key = "w", typed = "w", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "on_key", key = "b", typed = "b", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "undo_change", from_seq = 2, to_seq = 1 },
      { kind = "on_key", key = "d", typed = "d", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "mode_changed", from = "n", to = "no", operator = "d", in_exercise_buf = true },
      { kind = "on_key", key = "w", typed = "w", typed_empty = false, mode = "no", exec = "", in_exercise_buf = true },
      { kind = "text_yank", operator = "d", regname = "", regtype = "v", visual = false, in_exercise_buf = true },
      { kind = "buffer_bytes", tick = 3, start_row = 0, start_col = 0, old_end_row = 0, old_end_col = 6, new_end_row = 0, new_end_col = 0 },
      { kind = "mode_changed", from = "no", to = "n", operator = "d", in_exercise_buf = true },
    }, {})

    local result = evaluator.evaluate(def, initial, final, summary)
    assert.equal(result.status, "successful")
    assert.truthy(result.score.total < 100)
    assert.truthy(result.score.dimensions.precision < 100)
    assert.truthy(result.score.dimensions.efficiency < 100)
  end)

  it("caps score when outcome fails even if expected operation ran", function()
    local def = dw_exercise()
    local initial = { lines = { "alpha beta gamma" }, cursor = { 1, 0 }, mode = "n", buf_valid = true }
    local final = { lines = { "gamma" }, cursor = { 1, 0 }, mode = "n", buf_valid = true }
    local summary = evidence.analyze({
      { kind = "on_key", key = "d", typed = "d", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "mode_changed", from = "n", to = "no", operator = "d", in_exercise_buf = true },
      { kind = "on_key", key = "w", typed = "w", typed_empty = false, mode = "no", exec = "", in_exercise_buf = true },
      { kind = "text_yank", operator = "d", regname = "", regtype = "v", visual = false, in_exercise_buf = true },
      { kind = "buffer_bytes", tick = 2, start_row = 0, start_col = 0, old_end_row = 0, old_end_col = 6, new_end_row = 0, new_end_col = 0 },
      { kind = "mode_changed", from = "no", to = "n", operator = "d", in_exercise_buf = true },
    }, {})

    local result = evaluator.evaluate(def, initial, final, summary)
    assert.equal(result.status, "unsuccessful")
    assert.truthy(result.score.total <= 40)
  end)

  it("does not penalize inconclusive operation as incorrect and supports custom weights", function()
    local def = dw_exercise({
      scoring = {
        weights = { outcome = 0.6, operation = 0.2, precision = 0.1, efficiency = 0.1 },
      },
    })
    local initial = { lines = { "alpha beta gamma" }, cursor = { 1, 0 }, mode = "n", buf_valid = true }
    local final = { lines = { "beta gamma" }, cursor = { 1, 0 }, mode = "n", buf_valid = true }
    local summary = evidence.analyze({
      { kind = "on_key", key = "<t_<fd>g>", typed = ",x", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "buffer_bytes", tick = 2, start_row = 0, start_col = 0, old_end_row = 1, old_end_col = 0, new_end_row = 1, new_end_col = 0 },
    }, {})

    local result = evaluator.evaluate(def, initial, final, summary)
    assert.equal(result.status, "inconclusive")
    assert.equal(result.score.dimensions.operation, nil)
    assert.equal(result.score.inconclusive_operation, true)
    assert.truthy(result.score.total >= 80)
  end)

  it("does not penalize undo when undo is an expected exercise operation", function()
    local ok, def = exercise.validate({
      id = "undo-redo-check",
      title = "Undo and redo",
      evaluation_mode = "workflow",
      initial_state = { lines = { "a", "b" }, cursor = { 2, 0 } },
      target_state = { lines = { "a" }, mode = "n" },
      expected_operations = {
        { kind = "operator_motion", operator = "d", motion = "d" },
        { kind = "undo" },
        { kind = "redo" },
      },
    })
    assert.truthy(ok)

    local initial = { lines = { "a", "b" }, cursor = { 2, 0 }, mode = "n", buf_valid = true }
    local final = { lines = { "a" }, cursor = { 1, 0 }, mode = "n", buf_valid = true }
    local summary = evidence.analyze({
      { kind = "on_key", key = "d", typed = "d", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "mode_changed", from = "n", to = "no", operator = "d", in_exercise_buf = true },
      { kind = "on_key", key = "d", typed = "d", typed_empty = false, mode = "no", exec = "", in_exercise_buf = true },
      { kind = "text_yank", operator = "d", regname = "", regtype = "V", visual = false, in_exercise_buf = true },
      { kind = "buffer_bytes", tick = 2, start_row = 1, start_col = 0, old_end_row = 1, old_end_col = 0, new_end_row = 0, new_end_col = 0 },
      { kind = "mode_changed", from = "no", to = "n", operator = "d", in_exercise_buf = true },
      { kind = "undo_change", from_seq = 0, to_seq = 1, from_seq_last = 0, to_seq_last = 1 },
      { kind = "on_key", key = "u", typed = "u", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "buffer_bytes", tick = 3, start_row = 1, start_col = 0, old_end_row = 0, old_end_col = 0, new_end_row = 1, new_end_col = 0 },
      { kind = "undo_change", from_seq = 1, to_seq = 0, from_seq_last = 1, to_seq_last = 1 },
      { kind = "on_key", key = "<C-R>", typed = "<C-R>", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "buffer_bytes", tick = 4, start_row = 1, start_col = 0, old_end_row = 1, old_end_col = 0, new_end_row = 0, new_end_col = 0 },
      { kind = "undo_change", from_seq = 0, to_seq = 1, from_seq_last = 1, to_seq_last = 1 },
    }, {})

    local result = evaluator.evaluate(def, initial, final, summary)
    assert.equal(result.status, "successful")
    assert.equal(result.score.total, 100)
    assert.equal(result.score.dimensions.precision, 100)
    assert.equal(result.score.dimensions.efficiency, 100)
  end)
end)

local runner = ...
local describe = runner.describe
local it = runner.it
local assert = runner.assert

local exercise = require("cadence.core.exercise")
local evidence = require("cadence.evaluation.evidence")
local evaluator = require("cadence.evaluation.evaluator")

local function dw_exercise()
  local ok, def = exercise.validate({
    id = "delete-word-dw",
    title = "Delete word with dw",
    evaluation_mode = "skill",
    initial_state = { lines = { "alpha beta gamma" }, cursor = { 1, 0 } },
    target_state = { lines = { "beta gamma" }, cursor = { 1, 0 }, mode = "n" },
    expected_operations = {
      { kind = "operator_motion", operator = "d", motion = "w" },
    },
  })
  assert.truthy(ok)
  return def
end

describe("evaluation.evaluator", function()
  it("returns successful when both outcome and expected operation match", function()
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
    assert.equal(result.status, "successful")
    assert.equal(result.outcome.correct, true)
    assert.equal(result.operation.status, "matched")
    assert.equal(result.evidence_confidence, "high")
  end)

  it("returns partially_successful when outcome matches but expected operation was not used", function()
    local def = dw_exercise()
    local initial = { lines = { "alpha beta gamma" }, cursor = { 1, 0 }, mode = "n", buf_valid = true }
    local final = { lines = { "beta gamma" }, cursor = { 1, 0 }, mode = "n", buf_valid = true }
    local summary = evidence.analyze({
      { kind = "on_key", key = "x", typed = "x", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "buffer_bytes", tick = 2, start_row = 0, start_col = 0, old_end_row = 0, old_end_col = 6, new_end_row = 0, new_end_col = 0 },
    }, {})

    local result = evaluator.evaluate(def, initial, final, summary)
    assert.equal(result.status, "partially_successful")
    assert.equal(result.outcome.correct, true)
    assert.equal(result.operation.status, "unmatched")
    assert.equal(result.evidence_confidence, "high")
  end)

  it("returns inconclusive instead of failing operation when confidence is low", function()
    local def = dw_exercise()
    local initial = { lines = { "alpha beta gamma" }, cursor = { 1, 0 }, mode = "n", buf_valid = true }
    local final = { lines = { "beta gamma" }, cursor = { 1, 0 }, mode = "n", buf_valid = true }
    local summary = evidence.analyze({
      { kind = "on_key", key = "<t_<fd>g>", typed = ",x", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "buffer_bytes", tick = 2, start_row = 0, start_col = 0, old_end_row = 1, old_end_col = 0, new_end_row = 1, new_end_col = 0 },
    }, {})

    local result = evaluator.evaluate(def, initial, final, summary)
    assert.equal(result.status, "inconclusive")
    assert.equal(result.outcome.correct, true)
    assert.equal(result.operation.status, "inconclusive")
    assert.equal(result.evidence_confidence, "low")
  end)

  it("returns unsuccessful when outcome is wrong even if expected operation was executed", function()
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
    assert.equal(result.outcome.correct, false)
    assert.equal(result.operation.status, "matched")
  end)

  it("returns unsuccessful when exercise buffer is no longer valid", function()
    local def = dw_exercise()
    local initial = { lines = { "alpha beta gamma" }, cursor = { 1, 0 }, mode = "n", buf_valid = true }
    local final = { lines = {}, cursor = { 1, 0 }, mode = "n", buf_valid = false }
    local summary = evidence.analyze({}, {})

    local result = evaluator.evaluate(def, initial, final, summary)
    assert.equal(result.status, "unsuccessful")
    assert.equal(result.outcome.correct, false)
  end)

  it("validates fold_closed_at and fold_open_at target conditions", function()
    local ok, fold_ex = exercise.validate({
      id = "fold-check",
      title = "Fold check",
      evaluation_mode = "skill",
      initial_state = { lines = { "fn()", "  body", "end" }, cursor = { 2, 2 } },
      target_state = { lines = { "fn()", "  body", "end" }, fold_closed_at = 2, mode = "n" },
      expected_operations = { { kind = "fold_op", key = "zc" } },
    })
    assert.truthy(ok)

    local initial = { lines = { "fn()", "  body", "end" }, cursor = { 2, 2 }, mode = "n", buf_valid = true, folds = { closed_lines = {} } }
    local open_final = { lines = { "fn()", "  body", "end" }, cursor = { 2, 2 }, mode = "n", buf_valid = true, folds = { closed_lines = {} } }
    local closed_final = { lines = { "fn()", "  body", "end" }, cursor = { 2, 2 }, mode = "n", buf_valid = true, folds = { closed_lines = { [2] = true } } }
    local summary = evidence.analyze({
      { kind = "on_key", key = "z", typed = "z", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "on_key", key = "c", typed = "c", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
    }, {})

    assert.equal(evaluator.evaluate(fold_ex, initial, open_final, summary).status, "unsuccessful")
    assert.equal(evaluator.evaluate(fold_ex, initial, closed_final, summary).status, "successful")
  end)

  it("exposes matches_target_state without requiring full evaluation", function()
    local def = dw_exercise()
    local matching, outcome_ok = evaluator.matches_target_state(def, {
      lines = { "beta gamma" },
      cursor = { 1, 0 },
      mode = "n",
      buf_valid = true,
    })
    assert.equal(matching, true)
    assert.equal(outcome_ok.correct, true)

    local insert_match = evaluator.matches_target_state(def, {
      lines = { "beta gamma" },
      cursor = { 1, 0 },
      mode = "i",
      buf_valid = true,
    })
    assert.equal(insert_match, false)
  end)
end)

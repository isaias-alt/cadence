local runner = ...
local describe = runner.describe
local it = runner.it
local assert = runner.assert

local exercise = require("cadence.core.exercise")
local evidence = require("cadence.evaluation.evidence")
local evaluator = require("cadence.evaluation.evaluator")

local function workflow_exercise()
  local ok, def = exercise.validate({
    id = "workflow-move-and-delete",
    title = "Move then delete",
    evaluation_mode = "workflow",
    initial_state = { lines = { "one two", "three four" }, cursor = { 1, 0 } },
    target_state = { lines = { "one two", "four" }, mode = "n" },
    expected_operations = {
      { kind = "motion", key = "j" },
      { kind = "operator_motion", operator = "d", motion = "w" },
    },
  })
  assert.truthy(ok)
  return def
end

describe("workflow sequential evaluation", function()
  it("validates workflow evaluation_mode and rejects workflow without expected_operations", function()
    local def = workflow_exercise()
    assert.equal(def.evaluation_mode, "workflow")

    local bad_ok, errs = exercise.validate({
      id = "empty-workflow",
      title = "Empty workflow",
      evaluation_mode = "workflow",
      initial_state = { lines = { "a" } },
      target_state = { lines = { "a" } },
    })
    assert.falsy(bad_ok)
    assert.truthy(#errs >= 1)
  end)

  it("succeeds when expected workflow operations happen in order", function()
    local def = workflow_exercise()
    local initial = { lines = { "one two", "three four" }, cursor = { 1, 0 }, mode = "n", buf_valid = true }
    local final = { lines = { "one two", "four" }, cursor = { 2, 0 }, mode = "n", buf_valid = true }
    local summary = evidence.analyze({
      { kind = "on_key", key = "j", typed = "j", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "on_key", key = "d", typed = "d", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "mode_changed", from = "n", to = "no", operator = "d", in_exercise_buf = true },
      { kind = "on_key", key = "w", typed = "w", typed_empty = false, mode = "no", exec = "", in_exercise_buf = true },
      { kind = "text_yank", operator = "d", regname = "", regtype = "v", visual = false, in_exercise_buf = true },
      { kind = "buffer_bytes", tick = 2, start_row = 1, start_col = 0, old_end_row = 0, old_end_col = 6, new_end_row = 0, new_end_col = 0 },
      { kind = "mode_changed", from = "no", to = "n", operator = "d", in_exercise_buf = true },
    }, {})

    local result = evaluator.evaluate(def, initial, final, summary)
    assert.equal(result.status, "successful")
    assert.equal(result.operation.status, "matched")
    assert.equal(result.operation.in_order, true)
    assert.equal(result.score.total, 100)
  end)

  it("marks out-of-order workflow operations as partially_successful when outcome matches", function()
    local def = workflow_exercise()
    local initial = { lines = { "one two", "three four" }, cursor = { 1, 0 }, mode = "n", buf_valid = true }
    local final = { lines = { "one two", "four" }, cursor = { 2, 0 }, mode = "n", buf_valid = true }
    local summary = evidence.analyze({
      { kind = "on_key", key = "d", typed = "d", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "mode_changed", from = "n", to = "no", operator = "d", in_exercise_buf = true },
      { kind = "on_key", key = "w", typed = "w", typed_empty = false, mode = "no", exec = "", in_exercise_buf = true },
      { kind = "text_yank", operator = "d", regname = "", regtype = "v", visual = false, in_exercise_buf = true },
      { kind = "buffer_bytes", tick = 2, start_row = 0, start_col = 0, old_end_row = 0, old_end_col = 4, new_end_row = 0, new_end_col = 0 },
      { kind = "mode_changed", from = "no", to = "n", operator = "d", in_exercise_buf = true },
      { kind = "on_key", key = "j", typed = "j", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
    }, {})

    local result = evaluator.evaluate(def, initial, final, summary)
    assert.equal(result.status, "partially_successful")
    assert.equal(result.operation.status, "unmatched")
    assert.equal(result.operation.in_order, false)
  end)

  it("marks workflow as inconclusive when confidence is low", function()
    local def = workflow_exercise()
    local initial = { lines = { "one two", "three four" }, cursor = { 1, 0 }, mode = "n", buf_valid = true }
    local final = { lines = { "one two", "four" }, cursor = { 2, 0 }, mode = "n", buf_valid = true }
    local summary = evidence.analyze({
      { kind = "on_key", key = "<t_<fd>g>", typed = ",z", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "buffer_bytes", tick = 2, start_row = 1, start_col = 0, old_end_row = 1, old_end_col = 0, new_end_row = 1, new_end_col = 0 },
    }, {})

    local result = evaluator.evaluate(def, initial, final, summary)
    assert.equal(result.status, "inconclusive")
    assert.equal(result.operation.status, "inconclusive")
  end)
end)

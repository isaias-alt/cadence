local runner = ...
local describe = runner.describe
local it = runner.it
local assert = runner.assert

local exercise = require("cadence.core.exercise")

describe("core.exercise", function()
  it("validates and normalizes a valid skill exercise", function()
    local ok, normalized = exercise.validate({
      id = "delete-word-dw",
      title = "Delete word",
      evaluation_mode = "skill",
      initial_state = {
        lines = { "alpha beta gamma" },
        cursor = { 1, 0 },
      },
      target_state = {
        lines = { "beta gamma" },
      },
      expected_operations = {
        { kind = "operator_motion", operator = "d", motion = "w" },
      },
    })

    assert.truthy(ok)
    assert.equal(normalized.id, "delete-word-dw")
    assert.equal(normalized.evaluation_mode, "skill")
    assert.equal(normalized.initial_state.mode, "n")
    assert.equal(normalized.target_state.mode, "n")
    assert.deep_equal(normalized.relevant_keys, {})
  end)

  it("defaults evaluation_mode to outcome and cursor to {1, 0}", function()
    local ok, normalized = exercise.validate({
      id = "simple-outcome",
      title = "Simple outcome",
      initial_state = { lines = { "hello" } },
      target_state = { lines = { "world" } },
    })

    assert.truthy(ok)
    assert.equal(normalized.evaluation_mode, "outcome")
    assert.deep_equal(normalized.initial_state.cursor, { 1, 0 })
  end)

  it("rejects missing required fields and out-of-bounds initial cursor", function()
    local ok, errors = exercise.validate({
      id = "",
      initial_state = {
        lines = { "only one line" },
        cursor = { 3, 0 },
      },
      target_state = {},
    })

    assert.falsy(ok)
    assert.truthy(#errors >= 3)
  end)

  it("rejects skill exercises without expected_operations", function()
    local ok, errors = exercise.validate({
      id = "missing-ops",
      title = "Missing ops",
      evaluation_mode = "skill",
      initial_state = { lines = { "alpha beta" } },
      target_state = { lines = { "beta" } },
    })

    assert.falsy(ok)
    assert.truthy(#errors >= 1)
  end)

  it("rejects unknown expected operation kinds", function()
    local ok, errors = exercise.validate({
      id = "bad-op",
      title = "Bad op",
      evaluation_mode = "skill",
      initial_state = { lines = { "alpha" } },
      target_state = { lines = { "" } },
      expected_operations = {
        { kind = "magic_teleport" },
      },
    })

    assert.falsy(ok)
    assert.truthy(#errors >= 1)
  end)
end)

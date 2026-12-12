local runner = ...
local describe = runner.describe
local it = runner.it
local assert = runner.assert

local exercise = require("cadence.core.exercise")
local adaptation = require("cadence.core.adaptation")

describe("core.adaptation", function()
  it("discovers declared and RHS equivalents without altering the exercise objective", function()
    local ok, ex = exercise.validate({
      id = "delete-word-dw",
      title = "Delete word with dw",
      evaluation_mode = "skill",
      initial_state = { lines = { "alpha beta" }, cursor = { 1, 0 } },
      target_state = { lines = { "beta" } },
      expected_operations = {
        { kind = "operator_motion", operator = "d", motion = "w" },
      },
      relevant_keys = {
        { mode = "n", lhs = "d" },
      },
    })
    assert.truthy(ok)

    local report = adaptation.adapt_exercise(ex, {
      conflicts = {},
      user_mappings = {
        { mode = "n", lhs = ",d", normalized_lhs = ",d", rhs = "dw", expr = false },
      },
    }, {
      { mode = "n", lhs = ",z", operation = { kind = "operator_motion", operator = "d", motion = "w" } },
    })

    assert.equal(report.is_adapted, true)
    assert.equal(#report.equivalents, 2)
    assert.equal(report.equivalents[1].source, "declared")
    assert.equal(report.equivalents[1].lhs, ",z")
    assert.equal(report.equivalents[2].source, "rhs_map")
    assert.equal(report.equivalents[2].lhs, ",d")
    assert.equal(#report.warnings, 0)
    assert.deep_equal(ex.target_state.lines, { "beta" })
  end)

  it("warns on undeclared opaque keymap shadowing and builds environment report", function()
    local ok, ex = exercise.validate({
      id = "nav-word-forward",
      title = "Move forward",
      evaluation_mode = "skill",
      initial_state = { lines = { "alpha beta" }, cursor = { 1, 0 } },
      target_state = { lines = { "alpha beta" }, cursor = { 1, 6 } },
      expected_operations = {
        { kind = "motion", key = "w" },
      },
      relevant_keys = {
        { mode = "n", lhs = "w" },
      },
    })
    assert.truthy(ok)

    local adapted = adaptation.adapt_exercise(ex, {
      conflicts = {
        { mode = "n", lhs = "w", normalized_lhs = "w", kind = "opaque_lua_callback" },
      },
      user_mappings = {},
    }, {})

    assert.equal(adapted.is_adapted, true)
    assert.equal(#adapted.warnings, 1)
    assert.truthy(adapted.warnings[1]:find("semantic_mappings", 1, true) ~= nil)

    local env_report = adaptation.build_environment_report({
      neovim_version = "0.12.4",
      options = { clipboard = "", ignorecase = false },
      core_conflicts = {
        { mode = "n", lhs = "w", normalized_lhs = "w", kind = "opaque_lua_callback" },
        { mode = "n", lhs = "j", normalized_lhs = "j", kind = "rhs_map", rhs = "gj" },
      },
    }, {})

    assert.equal(env_report.neovim_version, "0.12.4")
    assert.equal(#env_report.conflicts, 2)
    assert.equal(env_report.undeclared_opaque_count, 1)
    assert.equal(env_report.declared_semantic_count, 0)
  end)
end)

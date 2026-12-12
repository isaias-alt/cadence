local runner = ...
local describe = runner.describe
local it = runner.it
local assert = runner.assert

local configuration = require("cadence.core.configuration")
local evidence = require("cadence.evaluation.evidence")

describe("core.configuration and declared semantic mappings", function()
  it("validates semantic mapping declarations and rejects malformed entries", function()
    local ok, normalized = configuration.validate_semantic_mappings({
      {
        mode = "n",
        lhs = ",z",
        operation = { kind = "operator_motion", operator = "d", motion = "w" },
        desc = "custom delete word",
      },
    })
    assert.truthy(ok)
    assert.equal(#normalized, 1)
    assert.equal(normalized[1].lhs, ",z")
    assert.equal(normalized[1].operation.kind, "operator_motion")

    local bad_ok, errs = configuration.validate_semantic_mappings({
      { mode = "", lhs = ",z", operation = { kind = "unknown_op" } },
    })
    assert.falsy(bad_ok)
    assert.truthy(#errs >= 2)
  end)

  it("attributes declared opaque Lua callback mappings without dropping confidence to low", function()
    local ok, decls = configuration.validate_semantic_mappings({
      {
        mode = "n",
        lhs = ",z",
        operation = { kind = "operator_motion", operator = "d", motion = "w" },
      },
    })
    assert.truthy(ok)

    local summary = evidence.analyze({
      { kind = "on_key", key = "<t_<fd>g>", typed = ",z", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "buffer_bytes", tick = 4, start_row = 0, start_col = 0, old_end_row = 1, old_end_col = 0, new_end_row = 1, new_end_col = 0 },
    }, {
      { mode = "n", lhs = ",z", normalized_lhs = ",z", kind = "opaque_lua_callback" },
    }, decls)

    assert.equal(summary.confidence, "high")
    assert.equal(summary.stats.opaque_callbacks, 0)
    assert.equal(summary.stats.external_mutations, 0)
    assert.equal(summary.stats.declared_callbacks, 1)
    assert.equal(#summary.operations, 1)
    assert.equal(summary.operations[1].kind, "operator_motion")
    assert.equal(summary.operations[1].operator, "d")
    assert.equal(summary.operations[1].motion, "w")
    assert.equal(summary.operations[1].certainty, "declared")
    assert.equal(summary.operations[1].via_declared_mapping, ",z")
  end)

  it("still drops undeclared opaque callbacks to low confidence", function()
    local ok, decls = configuration.validate_semantic_mappings({
      {
        mode = "n",
        lhs = ",other",
        operation = { kind = "motion", key = "w" },
      },
    })
    assert.truthy(ok)

    local summary = evidence.analyze({
      { kind = "on_key", key = "<t_<fd>g>", typed = ",z", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "buffer_bytes", tick = 4, start_row = 0, start_col = 0, old_end_row = 1, old_end_col = 0, new_end_row = 1, new_end_col = 0 },
    }, {}, decls)

    assert.equal(summary.confidence, "low")
    assert.equal(summary.stats.opaque_callbacks, 1)
  end)
end)

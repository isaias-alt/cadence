local runner = ...
local describe = runner.describe
local it = runner.it
local assert = runner.assert

local registry_mod = require("cadence.core.registry")
local loader = require("cadence.exercises.loader")
local exercise = require("cadence.core.exercise")

describe("core.registry and exercises.loader", function()
  it("registers, validates, filters, and traverses exercises in order", function()
    local reg = registry_mod.new()

    local ok1 = reg:register({
      id = "ex-1",
      title = "First",
      topic = "basic-navigation",
      skills = { "basic_navigation" },
      initial_state = { lines = { "a", "b" }, cursor = { 1, 0 } },
      target_state = { lines = { "a", "b" }, cursor = { 2, 0 } },
    })
    local ok2 = reg:register({
      id = "ex-2",
      title = "Second",
      topic = "operators",
      kind = "combined",
      skills = { "operators", "text_objects" },
      initial_state = { lines = { "alpha beta" }, cursor = { 1, 0 } },
      target_state = { lines = { "beta" } },
    })

    assert.truthy(ok1)
    assert.truthy(ok2)
    assert.equal(reg:count(), 2)

    local dup_ok = reg:register({
      id = "ex-1",
      title = "Duplicate",
      initial_state = { lines = { "a" } },
      target_state = { lines = { "a" } },
    })
    assert.falsy(dup_ok)

    local ops = reg:list({ topic = "operators" })
    assert.equal(#ops, 1)
    assert.equal(ops[1].id, "ex-2")

    local by_skill = reg:list({ skill = "text_objects" })
    assert.equal(#by_skill, 1)
    assert.equal(by_skill[1].id, "ex-2")

    local topics = reg:topics()
    assert.equal(#topics, 2)
    assert.equal(topics[1].topic, "basic-navigation")
    assert.equal(topics[2].topic, "operators")

    assert.equal(reg:next_after(nil).id, "ex-1")
    assert.equal(reg:next_after("ex-1").id, "ex-2")
    assert.equal(reg:next_after("ex-2"), nil)
  end)

  it("loads all Stage 1 core curriculum exercises cleanly without vim globals", function()
    local ok, definitions = loader.load_core()
    assert.truthy(ok)
    assert.truthy(#definitions >= 12)

    local reg = registry_mod.new()
    local reg_ok, reg_err = reg:register_many(definitions)
    assert.truthy(reg_ok, tostring(reg_err))
    assert.equal(reg:count(), #definitions)

    for _, ex in ipairs(reg:list()) do
      local valid = exercise.validate(ex)
      assert.truthy(valid, "invalid core exercise: " .. ex.id)
    end

    assert.truthy(reg:get("nav-word-forward") ~= nil)
    assert.truthy(reg:get("delete-word-dw") ~= nil)
    assert.truthy(reg:get("change-inner-word-ciw") ~= nil)
    assert.truthy(reg:get("combined-move-and-change") ~= nil)
  end)
end)

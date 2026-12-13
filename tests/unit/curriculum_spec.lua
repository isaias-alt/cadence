local runner = ...
local describe = runner.describe
local it = runner.it
local assert = runner.assert

local registry_mod = require("cadence.core.registry")
local progress_mod = require("cadence.core.progress")
local curriculum_mod = require("cadence.core.curriculum")

local function make_result(id, status)
  return {
    exercise_id = id,
    status = status,
    outcome = { correct = status == "successful" },
    operation = { status = status == "successful" and "matched" or "unmatched" },
    evidence_confidence = "high",
    precision = { undo_count = 0, buffer_mutations = 1 },
  }
end

describe("core.curriculum", function()
  it("tracks topic prerequisites, completion, and recommended next exercise without locking access", function()
    local reg = registry_mod.new()
    assert.truthy(reg:register_many({
      {
        id = "nav-1",
        title = "Nav 1",
        topic = "basic-navigation",
        skills = { "basic_navigation" },
        initial_state = { lines = { "a", "b" } },
        target_state = { lines = { "a", "b" }, cursor = { 2, 0 } },
      },
      {
        id = "word-1",
        title = "Word 1",
        topic = "word-motions",
        skills = { "word_motions" },
        initial_state = { lines = { "a b" } },
        target_state = { lines = { "a b" }, cursor = { 1, 2 } },
      },
      {
        id = "macro-1",
        title = "Macro 1",
        stage = "automation",
        topic = "macros",
        skills = { "macros" },
        initial_state = { lines = { "a" } },
        target_state = { lines = { "a" } },
      },
    }))

    local prog = progress_mod.new(nil)
    local curr = curriculum_mod.new(reg, prog)

    assert.equal(curr:recommended_next().id, "nav-1")
    assert.equal(curr:topic_status("word-motions").prerequisites_met, false)
    assert.equal(curr:topic_status("macros").optional, true)

    prog:record_attempt(reg:get("nav-1"), make_result("nav-1", "successful"))
    assert.equal(curr:topic_status("basic-navigation").status, "completed")
    assert.equal(curr:topic_status("word-motions").prerequisites_met, true)
    assert.equal(curr:recommended_next().id, "word-1")

    prog:record_attempt(reg:get("word-1"), make_result("word-1", "successful"))
    assert.equal(curr:recommended_next(), nil)
  end)

  it("marks a topic skippable when user demonstrates proficiency across its skills", function()
    local reg = registry_mod.new()
    assert.truthy(reg:register_many({
      {
        id = "op-1",
        title = "Op 1",
        topic = "operators",
        skills = { "operators" },
        initial_state = { lines = { "a b" } },
        target_state = { lines = { "b" } },
      },
      {
        id = "op-2",
        title = "Op 2",
        topic = "operators",
        skills = { "operators" },
        initial_state = { lines = { "a", "b" } },
        target_state = { lines = { "b" } },
      },
      {
        id = "op-3",
        title = "Op 3",
        topic = "operators",
        skills = { "operators" },
        initial_state = { lines = { "a b c" } },
        target_state = { lines = { "a " } },
      },
    }))

    local prog = progress_mod.new(nil)
    local curr = curriculum_mod.new(reg, prog)

    prog:record_attempt(reg:get("op-1"), make_result("op-1", "successful"))
    prog:record_attempt(reg:get("op-1"), make_result("op-1", "successful"))
    prog:record_attempt(reg:get("op-2"), make_result("op-2", "successful"))

    local status = curr:topic_status("operators")
    assert.equal(status.skippable, true)
    assert.equal(status.status, "skippable")
  end)
end)

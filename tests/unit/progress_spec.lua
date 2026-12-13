local runner = ...
local describe = runner.describe
local it = runner.it
local assert = runner.assert

local progress_mod = require("cadence.core.progress")

local function create_memory_store(initial_data, initial_err)
  local saved = initial_data
  local save_count = 0
  return {
    load = function()
      return saved, initial_err
    end,
    save = function(data)
      save_count = save_count + 1
      saved = data
      return true
    end,
    snapshot = function()
      return saved
    end,
    save_count = function()
      return save_count
    end,
  }
end

local function make_result(exercise_id, status, confidence)
  return {
    exercise_id = exercise_id,
    status = status,
    outcome = { correct = status ~= "unsuccessful" },
    operation = { status = status == "successful" and "matched" or "unmatched" },
    evidence_confidence = confidence or "high",
    precision = { undo_count = 0, buffer_mutations = 1 },
  }
end

describe("core.progress", function()
  it("records append-only attempts and persists them through the store port", function()
    local store = create_memory_store(nil, nil)
    local tick = 0
    local prog = progress_mod.new(store, {
      clock = function()
        tick = tick + 1
        return "2026-12-12T00:00:0" .. tostring(tick) .. "Z"
      end,
    })

    local ex = { id = "delete-word-dw", skills = { "operators", "word_motions" } }
    assert.truthy(prog:record_attempt(ex, make_result("delete-word-dw", "unsuccessful", "high")))
    assert.truthy(prog:record_attempt(ex, make_result("delete-word-dw", "successful", "high")))

    assert.equal(store.save_count(), 2)
    assert.equal(#prog:attempts(), 2)
    assert.equal(#prog:attempts("delete-word-dw"), 2)

    local stats = prog:exercise_stats("delete-word-dw")
    assert.equal(stats.attempts, 2)
    assert.equal(stats.unsuccessful, 1)
    assert.equal(stats.successful, 1)
    assert.equal(stats.last_status, "successful")

    local reloaded = progress_mod.new(store)
    assert.equal(#reloaded:attempts(), 2)
    assert.equal(reloaded:exercise_stats("delete-word-dw").successful, 1)
  end)

  it("tracks skill proficiency across contexts and never grants mastery from one exercise", function()
    local prog = progress_mod.new(nil)
    assert.equal(prog:skill_proficiency("operators").state, "not_introduced")

    local ex1 = { id = "delete-word-dw", skills = { "operators" } }
    local ex2 = { id = "delete-line-dd", skills = { "operators" } }

    prog:record_attempt(ex1, make_result("delete-word-dw", "unsuccessful", "high"))
    assert.equal(prog:skill_proficiency("operators").state, "introduced")

    prog:record_attempt(ex1, make_result("delete-word-dw", "successful", "high"))
    assert.equal(prog:skill_proficiency("operators").state, "practicing")

    prog:record_attempt(ex1, make_result("delete-word-dw", "successful", "high"))
    prog:record_attempt(ex1, make_result("delete-word-dw", "successful", "high"))
    assert.equal(prog:skill_proficiency("operators").state, "developing")

    prog:record_attempt(ex2, make_result("delete-line-dd", "successful", "high"))
    assert.equal(prog:skill_proficiency("operators").state, "proficient")

    prog:record_attempt(ex2, make_result("delete-line-dd", "successful", "high"))
    assert.equal(prog:skill_proficiency("operators").state, "consistent")
  end)

  it("identifies weak areas and surfaces corrupt store load errors without crashing", function()
    local corrupt_store = create_memory_store(nil, "corrupt json")
    local prog = progress_mod.new(corrupt_store)
    assert.equal(prog:load_error(), "corrupt json")
    assert.equal(#prog:attempts(), 0)

    local ex = { id = "nav-count-3j", skills = { "basic_navigation" } }
    prog:record_attempt(ex, make_result("nav-count-3j", "unsuccessful", "high"))
    prog:record_attempt(ex, make_result("nav-count-3j", "partially_successful", "high"))

    local summary = prog:summary()
    assert.equal(summary.total_attempts, 2)
    assert.equal(summary.exercises_attempted, 1)
    assert.equal(summary.exercises_completed, 0)
    assert.deep_equal(summary.weak_areas, { "basic_navigation" })
  end)

  it("recommends review exercises based on weak skills and failures, favoring alternate context", function()
    local prog = progress_mod.new(nil)
    local exercises = {
      { id = "nav-vertical-j", skills = { "basic_navigation" } },
      { id = "nav-count-3j", skills = { "basic_navigation" } },
      { id = "delete-word-dw", skills = { "operators" } },
    }

    assert.deep_equal(prog:recommend_review(exercises), {})

    prog:record_attempt(exercises[1], make_result("nav-vertical-j", "unsuccessful", "high"))
    prog:record_attempt(exercises[1], make_result("nav-vertical-j", "partially_successful", "high"))
    prog:record_attempt(exercises[3], make_result("delete-word-dw", "successful", "high"))

    local recs = prog:recommend_review(exercises)
    assert.truthy(#recs >= 2)
    assert.equal(recs[1].exercise.id, "nav-count-3j")
    assert.equal(recs[2].exercise.id, "nav-vertical-j")
  end)

  it("clears all attempt history and persists empty state through the store", function()
    local store = create_memory_store(nil, nil)
    local prog = progress_mod.new(store)
    local ex = { id = "delete-word-dw", skills = { "operators" } }

    assert.truthy(prog:record_attempt(ex, make_result("delete-word-dw", "successful", "high")))
    assert.equal(#prog:attempts(), 1)

    local ok = prog:clear()
    assert.truthy(ok)
    assert.equal(#prog:attempts(), 0)
    assert.equal(prog:summary().total_attempts, 0)
    assert.equal(prog:skill_proficiency("operators").state, "not_introduced")

    local reloaded = progress_mod.new(store)
    assert.equal(#reloaded:attempts(), 0)
  end)
end)

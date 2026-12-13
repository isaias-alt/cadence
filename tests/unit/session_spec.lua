local runner = ...
local describe = runner.describe
local it = runner.it
local assert = runner.assert

local session_mod = require("cadence.core.session")
local evaluator = require("cadence.evaluation.evaluator")

local function create_fake_adapter(opts)
  opts = opts or {}
  local calls = {}
  local state_index = 0
  local states = opts.states or {
    { lines = { "alpha beta" }, cursor = { 1, 0 }, mode = "n", buf_valid = true },
    { lines = { "beta" }, cursor = { 1, 0 }, mode = "n", buf_valid = true },
  }

  return {
    calls = calls,
    inspect_conflicts = function(keys)
      table.insert(calls, "inspect_conflicts")
      return opts.conflicts or {}
    end,
    prepare_exercise = function(ex)
      table.insert(calls, "prepare_exercise")
      if opts.prepare_error then
        return false, opts.prepare_error
      end
      return true
    end,
    start_observation = function()
      table.insert(calls, "start_observation")
    end,
    peek_events = function()
      return opts.peek_events or opts.events or {}
    end,
    stop_observation = function()
      table.insert(calls, "stop_observation")
      return opts.events or {}
    end,
    capture_state = function()
      table.insert(calls, "capture_state")
      state_index = state_index + 1
      return states[state_index] or states[#states]
    end,
    restore_environment = function()
      table.insert(calls, "restore_environment")
    end,
  }
end

local sample_exercise = {
  id = "nav-word",
  title = "Move to next word",
  evaluation_mode = "skill",
  initial_state = { lines = { "alpha beta" }, cursor = { 1, 0 } },
  target_state = { lines = { "alpha beta" }, cursor = { 1, 6 }, mode = "n" },
  expected_operations = {
    { kind = "motion", key = "w" },
  },
}

describe("core.session", function()
  it("runs start -> check lifecycle and restores environment", function()
    local adapter = create_fake_adapter({
      states = {
        { lines = { "alpha beta" }, cursor = { 1, 0 }, mode = "n", buf_valid = true },
        { lines = { "alpha beta" }, cursor = { 1, 6 }, mode = "n", buf_valid = true },
      },
      events = {
        { kind = "on_key", key = "w", typed = "w", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      },
    })

    local s = session_mod.new(adapter, evaluator)
    assert.equal(s:status(), "idle")

    local started, info = s:start(sample_exercise)
    assert.truthy(started)
    assert.equal(info.exercise.id, "nav-word")
    assert.equal(s:status(), "active")

    local checked, result = s:check()
    assert.truthy(checked)
    assert.equal(result.status, "successful")
    assert.equal(s:status(), "finished")
    assert.deep_equal(adapter.calls, {
      "inspect_conflicts",
      "prepare_exercise",
      "capture_state",
      "start_observation",
      "stop_observation",
      "capture_state",
      "restore_environment",
    })
  end)

  it("cancels an active session and restores environment", function()
    local adapter = create_fake_adapter()
    local s = session_mod.new(adapter, evaluator)

    assert.truthy(s:start(sample_exercise))
    local cancelled = s:cancel()
    assert.truthy(cancelled)
    assert.equal(s:status(), "cancelled")
    assert.equal(adapter.calls[#adapter.calls], "restore_environment")
  end)

  it("rejects overlapping start, check when idle, and invalid exercises", function()
    local adapter = create_fake_adapter()
    local s = session_mod.new(adapter, evaluator)

    local ok_idle = s:check()
    assert.falsy(ok_idle)

    local ok_invalid = s:start({ id = "" })
    assert.falsy(ok_invalid)
    assert.equal(s:status(), "idle")

    assert.truthy(s:start(sample_exercise))
    local ok_second = s:start(sample_exercise)
    assert.falsy(ok_second)
  end)

  it("retries active and previously finished exercises and rejects retry when none ran", function()
    local adapter = create_fake_adapter({
      states = {
        { lines = { "alpha beta" }, cursor = { 1, 0 }, mode = "n", buf_valid = true },
        { lines = { "alpha beta" }, cursor = { 1, 0 }, mode = "n", buf_valid = true },
        { lines = { "alpha beta" }, cursor = { 1, 6 }, mode = "n", buf_valid = true },
        { lines = { "alpha beta" }, cursor = { 1, 0 }, mode = "n", buf_valid = true },
      },
      events = {
        { kind = "on_key", key = "w", typed = "w", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      },
    })
    local s = session_mod.new(adapter, evaluator)

    local ok_empty = s:retry()
    assert.falsy(ok_empty)

    assert.truthy(s:start(sample_exercise))
    local ok_mid, info_mid = s:retry()
    assert.truthy(ok_mid)
    assert.equal(info_mid.exercise.id, "nav-word")
    assert.equal(s:status(), "active")

    local ok_check, res = s:check()
    assert.truthy(ok_check)
    assert.equal(res.status, "successful")

    local ok_after, info_after = s:retry()
    assert.truthy(ok_after)
    assert.equal(info_after.exercise.id, "nav-word")
    assert.equal(s:status(), "active")
  end)

  it("reveals hints progressively during an active session", function()
    local adapter = create_fake_adapter()
    local s = session_mod.new(adapter, evaluator)

    local ok_idle = s:next_hint()
    assert.falsy(ok_idle)

    local ex_with_hints = {
      id = "hinted-ex",
      title = "Hinted",
      hints = { "First hint", "Second hint" },
      initial_state = { lines = { "alpha beta" }, cursor = { 1, 0 } },
      target_state = { lines = { "beta" } },
    }

    assert.truthy(s:start(ex_with_hints))
    local ok1, h1 = s:next_hint()
    assert.truthy(ok1)
    assert.equal(h1.index, 1)
    assert.equal(h1.total, 2)
    assert.equal(h1.text, "First hint")

    local ok2, h2 = s:next_hint()
    assert.truthy(ok2)
    assert.equal(h2.index, 2)
    assert.equal(h2.text, "Second hint")

    local ok3 = s:next_hint()
    assert.falsy(ok3)
  end)

  it("checks target match passively without stopping observation", function()
    local adapter = create_fake_adapter({
      states = {
        { lines = { "alpha beta" }, cursor = { 1, 0 }, mode = "n", buf_valid = true },
        { lines = { "alpha beta" }, cursor = { 1, 3 }, mode = "n", buf_valid = true },
        { lines = { "alpha beta" }, cursor = { 1, 6 }, mode = "n", buf_valid = true },
      },
    })
    local s = session_mod.new(adapter, evaluator)
    assert.equal(s:matches_target(), false)

    assert.truthy(s:start(sample_exercise))
    assert.equal(s:matches_target(), false)
    assert.equal(s:matches_target(), true)
    assert.equal(s:status(), "active")
  end)

  it("blocks premature auto-check on round-trip exercises until expected operations complete", function()
    local live_events = {}
    local adapter = create_fake_adapter({
      states = {
        { lines = { "anchor", "bottom" }, cursor = { 1, 0 }, mode = "n", buf_valid = true },
        { lines = { "anchor", "bottom" }, cursor = { 1, 0 }, mode = "n", buf_valid = true },
        { lines = { "anchor", "bottom" }, cursor = { 1, 0 }, mode = "n", buf_valid = true },
        { lines = { "anchor", "bottom" }, cursor = { 1, 0 }, mode = "n", buf_valid = true },
      },
      peek_events = live_events,
    })

    local round_trip = {
      id = "round-trip-mark",
      title = "Round trip",
      evaluation_mode = "workflow",
      initial_state = { lines = { "anchor", "bottom" }, cursor = { 1, 0 }, mode = "n" },
      target_state = { lines = { "anchor", "bottom" }, cursor = { 1, 0 }, mode = "n" },
      expected_operations = {
        { kind = "mark_set", mark = "a" },
        { kind = "motion", key = "G" },
        { kind = "mark_jump", style = "'", mark = "a" },
      },
    }

    local s = session_mod.new(adapter, evaluator)
    assert.truthy(s:start(round_trip))
    assert.equal(s:is_auto_check_ready(), false)

    table.insert(live_events, { kind = "on_key", key = "m", typed = "m", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true })
    table.insert(live_events, { kind = "on_key", key = "a", typed = "a", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true })
    assert.equal(s:is_auto_check_ready(), false)

    table.insert(live_events, { kind = "on_key", key = "G", typed = "G", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true })
    table.insert(live_events, { kind = "on_key", key = "'", typed = "'", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true })
    table.insert(live_events, { kind = "on_key", key = "a", typed = "a", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true })
    assert.equal(s:is_auto_check_ready(), true)
  end)
end)

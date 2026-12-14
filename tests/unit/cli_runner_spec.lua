local runner = ...
local describe = runner.describe
local it = runner.it
local assert = runner.assert

local cli_runner = require("cadence.interface.cli.runner")

local function memory_store(initial)
  local data = initial
  return {
    load = function()
      return data, nil
    end,
    save = function(next_data)
      data = next_data
      return true
    end,
    snapshot = function()
      return data
    end,
  }
end

describe("interface.cli.runner", function()
  it("runs help, version, list, curriculum, and progress purely without Neovim", function()
    local store = memory_store(nil)
    local deps = {
      nvim_version = "0.12.4",
      create_store = function()
        return store
      end,
    }

    local code_h, out_h = cli_runner.run({ "help" }, deps)
    assert.equal(code_h, 0)
    assert.truthy(out_h:find("Usage:", 1, true) ~= nil)

    local code_v, out_v = cli_runner.run({ "version" }, deps)
    assert.equal(code_v, 0)
    assert.truthy(out_v:find("cadence ", 1, true) ~= nil)
    assert.truthy(out_v:find("0.12.4", 1, true) ~= nil)

    local code_l, out_l = cli_runner.run({ "list", "operators" }, deps)
    assert.equal(code_l, 0)
    assert.truthy(out_l:find("delete-word-dw", 1, true) ~= nil)
    assert.truthy(out_l:find("uppercase-word-gUiw", 1, true) ~= nil)

    local code_c, out_c = cli_runner.run({ "curriculum" }, deps)
    assert.equal(code_c, 0)
    assert.truthy(out_c:find("basic-navigation", 1, true) ~= nil)
    assert.truthy(out_c:find("Recommended next:", 1, true) ~= nil)

    local code_p, out_p = cli_runner.run({ "progress" }, deps)
    assert.equal(code_p, 0)
    assert.truthy(out_p:find("Attempts: 0", 1, true) ~= nil)

    local populated_store = memory_store({
      version = 1,
      attempts = {
        { exercise_id = "delete-word-dw", status = "unsuccessful", score = 20, skills = { "operators" } },
        { exercise_id = "delete-word-dw", status = "unsuccessful", score = 30, skills = { "operators" } },
      },
    })
    local code_p2, out_p2 = cli_runner.run({ "progress" }, {
      create_store = function()
        return populated_store
      end,
    })
    assert.equal(code_p2, 0)
    assert.truthy(out_p2:find("Attempts: 2", 1, true) ~= nil)
    assert.truthy(out_p2:find("operators", 1, true) ~= nil)
    assert.truthy(out_p2:find("Weak areas: operators", 1, true) ~= nil)
  end)

  it("validates built-in exercise files and rejects invalid or missing files", function()
    local code_ok, out_ok = cli_runner.run({ "validate", "exercises/core/operators.lua" }, {})
    assert.equal(code_ok, 0)
    assert.truthy(out_ok:find("OK", 1, true) ~= nil)

    local code_bad, out_bad = cli_runner.run({ "validate", "exercises/core/does_not_exist.lua" }, {})
    assert.equal(code_bad, 1)
    assert.truthy(out_bad:find("FAIL", 1, true) ~= nil)
  end)

  it("requires --yes for reset-progress and clears stored progress when confirmed", function()
    local store = memory_store({
      version = 1,
      attempts = {
        { exercise_id = "delete-word-dw", status = "successful", score = 100, skills = { "operators" } },
      },
    })
    local deps = {
      create_store = function()
        return store
      end,
    }

    local code_no, _, err_no = cli_runner.run({ "reset-progress" }, deps)
    assert.equal(code_no, 1)
    assert.truthy(err_no:find("--yes", 1, true) ~= nil)
    assert.equal(#store.snapshot().attempts, 1)

    local code_yes, out_yes = cli_runner.run({ "reset-progress", "--yes" }, deps)
    assert.equal(code_yes, 0)
    assert.truthy(out_yes:find("Progress reset", 1, true) ~= nil)
    assert.equal(#store.snapshot().attempts, 0)
  end)

  it("builds validated interactive launch plans and fails fast on unknown exercises or empty reviews", function()
    local store = memory_store(nil)
    local deps = {
      create_store = function()
        return store
      end,
    }

    local code_open, _, _, plan_open = cli_runner.run({ "open", "curriculum", "--user-config", "--no-auto-check" }, deps)
    assert.equal(code_open, 0)
    assert.equal(plan_open.action, "open")
    assert.equal(plan_open.target, "curriculum")
    assert.equal(plan_open.user_config, true)
    assert.equal(plan_open.auto_check, false)

    local code_start, _, _, plan_start = cli_runner.run({ "start", "delete-word-dw" }, deps)
    assert.equal(code_start, 0)
    assert.equal(plan_start.action, "start")
    assert.equal(plan_start.target, "delete-word-dw")

    local code_bad, _, err_bad, plan_bad = cli_runner.run({ "start", "no-such-exercise" }, deps)
    assert.equal(code_bad, 1)
    assert.equal(plan_bad, nil)
    assert.truthy(err_bad:find("unknown exercise id", 1, true) ~= nil)

    local code_rev, _, err_rev = cli_runner.run({ "review" }, deps)
    assert.equal(code_rev, 1)
    assert.truthy(err_rev:find("no review recommendations", 1, true) ~= nil)
  end)

  it("loads and validates packs via --pack, packs command, and validate", function()
    local tmp_dir = os.tmpname()
    os.remove(tmp_dir)
    assert.truthy(os.execute("mkdir -p " .. string.format("%q", tmp_dir)))

    local manifest = io.open(tmp_dir .. "/pack.lua", "w")
    assert.truthy(manifest)
    manifest:write([[
return {
  id = "cli-pack",
  name = "CLI Pack",
  version = "1.0.0",
  description = "Pack for CLI unit test",
  definitions = {
    {
      id = "cli-pack-ex-1",
      title = "CLI pack exercise",
      topic = "cli-pack-topic",
      evaluation_mode = "outcome",
      initial_state = { lines = { "one two" }, cursor = { 1, 0 } },
      target_state = { lines = { "two" }, mode = "n" },
    },
  },
}
]])
    manifest:close()

    local store = memory_store(nil)
    local deps = {
      create_store = function()
        return store
      end,
    }

    local code_packs, out_packs = cli_runner.run({ "packs", "--pack", tmp_dir }, deps)
    assert.equal(code_packs, 0)
    assert.truthy(out_packs:find("cli-pack", 1, true) ~= nil)

    local code_val, out_val = cli_runner.run({ "validate", tmp_dir }, deps)
    assert.equal(code_val, 0)
    assert.truthy(out_val:find("cli-pack", 1, true) ~= nil)

    local code_start, _, _, plan = cli_runner.run({ "start", "cli-pack-ex-1", "--pack", tmp_dir }, deps)
    assert.equal(code_start, 0)
    assert.equal(plan.target, "cli-pack-ex-1")
    assert.deep_equal(plan.packs, { tmp_dir })

    os.execute("rm -rf " .. string.format("%q", tmp_dir))
  end)
end)

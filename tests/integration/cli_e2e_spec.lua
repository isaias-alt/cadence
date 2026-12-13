local runner = ...
local describe = runner.describe
local it = runner.it
local assert = runner.assert

local cadence = require("cadence")
local interactive = require("cadence.interface.cli.interactive")

local function run_cli(args)
  local cmd = { "./bin/cadence" }
  for _, a in ipairs(args) do
    table.insert(cmd, a)
  end
  local result = vim.system(cmd, { text = true }):wait()
  return result.code, result.stdout or "", result.stderr or ""
end

local function feed(keys)
  local tc = vim.api.nvim_replace_termcodes(keys, true, false, true)
  vim.api.nvim_feedkeys(tc, "mtx", false)
end

describe("standalone CLI bin/cadence E2E", function()
  it("runs help, version, list, curriculum, progress, validate, and reset-progress via bin/cadence", function()
    local tmp_storage = vim.fn.tempname() .. "_cli_progress.json"

    local c_help, out_help = run_cli({ "--help" })
    assert.equal(c_help, 0)
    assert.truthy(out_help:find("Usage:", 1, true) ~= nil)

    local c_ver, out_ver = run_cli({ "--version" })
    assert.equal(c_ver, 0)
    assert.truthy(out_ver:find("cadence ", 1, true) ~= nil)

    local c_list, out_list = run_cli({ "list", "buffers", "--storage", tmp_storage, "--json" })
    assert.equal(c_list, 0)
    local decoded_list = vim.json.decode(out_list)
    assert.equal(decoded_list.count, 3)

    local c_curr, out_curr = run_cli({ "curriculum", "--storage", tmp_storage, "--json" })
    assert.equal(c_curr, 0)
    local decoded_curr = vim.json.decode(out_curr)
    assert.equal(#decoded_curr.topics, 23)

    local c_prog, out_prog = run_cli({ "progress", "--storage", tmp_storage, "--json" })
    assert.equal(c_prog, 0)
    local decoded_prog = vim.json.decode(out_prog)
    assert.equal(decoded_prog.total_attempts, 0)

    local c_val_ok, out_val_ok = run_cli({ "validate", "exercises/core/tabs.lua", "--json" })
    assert.equal(c_val_ok, 0)
    local decoded_val = vim.json.decode(out_val_ok)
    assert.equal(decoded_val.valid, true)

    local c_bad, _, err_bad = run_cli({ "start", "unknown-id", "--storage", tmp_storage })
    assert.equal(c_bad, 1)
    assert.truthy(err_bad:find("unknown exercise id", 1, true) ~= nil)

    local c_reset_no, _, err_reset_no = run_cli({ "reset-progress", "--storage", tmp_storage })
    assert.equal(c_reset_no, 1)
    assert.truthy(err_reset_no:find("--yes", 1, true) ~= nil)

    local c_reset_yes, out_reset_yes = run_cli({ "reset-progress", "--yes", "--storage", tmp_storage })
    assert.equal(c_reset_yes, 0)
    assert.truthy(out_reset_yes:find("Progress reset", 1, true) ~= nil)

    pcall(os.remove, tmp_storage)
  end)

  it("shares progress between interactive CLI session and non-interactive progress command, and triggers on_close only on user close", function()
    local tmp_storage = vim.fn.tempname() .. "_shared_progress.json"
    local closed_count = 0

    local ok = interactive.boot({
      exit_on_close = false,
      on_close = function()
        closed_count = closed_count + 1
      end,
      plan = {
        action = "start",
        target = "tab-navigate-gt",
        auto_check = false,
        storage = tmp_storage,
        exercise_files = {},
      },
    })
    assert.truthy(ok)
    assert.equal(closed_count, 0)
    assert.equal(cadence.is_open(), false)

    feed("gt")
    local chk_ok, res = cadence.check()
    assert.truthy(chk_ok)
    assert.equal(res.status, "successful")
    assert.equal(cadence.hub_mode(), "result")
    assert.equal(closed_count, 0)

    cadence.close()
    assert.equal(closed_count, 1)

    local c_prog, out_prog = run_cli({ "progress", "--storage", tmp_storage, "--json" })
    assert.equal(c_prog, 0)
    local decoded = vim.json.decode(out_prog)
    assert.equal(decoded.total_attempts, 1)
    assert.equal(decoded.exercises_completed, 1)

    cadence.reset()
    pcall(os.remove, tmp_storage)
  end)

  it("boots interactive CLI inside a real embedded Neovim process and exits cleanly on q", function()
    local tmp_storage = vim.fn.tempname() .. "_embed_cli.json"
    local plan_file = vim.fn.tempname() .. "_plan.json"
    local f = io.open(plan_file, "w")
    assert.truthy(f)
    f:write(vim.json.encode({
      action = "open",
      target = "exercises",
      auto_check = true,
      storage = tmp_storage,
      exercise_files = {},
    }))
    f:close()

    local exit_code = nil
    local chan = vim.fn.jobstart({
      "nvim",
      "--embed",
      "--clean",
      "--cmd",
      "lua vim.opt.rtp:prepend(vim.fn.getcwd())",
    }, {
      rpc = true,
      env = {
        CADENCE_CLI_PLAN_FILE = plan_file,
      },
      on_exit = function(_, code)
        exit_code = code
      end,
    })
    assert.truthy(chan > 0)

    local exited = false
    local ok_test, test_err = pcall(function()
      vim.rpcrequest(chan, "nvim_ui_attach", 100, 30, {})
      vim.rpcrequest(chan, "nvim_exec_lua", "return require('cadence.interface.cli.interactive').boot()", {})
      assert.equal(vim.rpcrequest(chan, "nvim_exec_lua", "return require('cadence').hub_mode()", {}), "menu")
      assert.equal(vim.uv.fs_stat(plan_file), nil)

      vim.rpcnotify(chan, "nvim_input", "q")
      exited = vim.wait(1500, function()
        return exit_code ~= nil
      end, 20)
      assert.truthy(exited)
      assert.equal(exit_code, 0)
    end)

    if not exited then
      pcall(vim.fn.jobstop, chan)
    end
    pcall(os.remove, tmp_storage)
    pcall(os.remove, plan_file)
    assert.truthy(ok_test, tostring(test_err))
  end)

  it("launches bin/cadence with zero arguments via a symlink in a real PTY and exits cleanly on q", function()
    local tmp_dir = vim.fn.tempname() .. "_symlink_dir"
    vim.fn.mkdir(tmp_dir, "p")
    local link_path = tmp_dir .. "/cadence-link"
    vim.uv.fs_symlink(vim.fn.getcwd() .. "/bin/cadence", link_path)

    local exit_code = nil
    local output = ""
    local job = vim.fn.jobstart({ link_path }, {
      pty = true,
      width = 100,
      height = 30,
      on_stdout = function(_, data)
        if type(data) == "table" then
          output = output .. table.concat(data, "\n")
        end
      end,
      on_exit = function(_, code)
        exit_code = code
      end,
    })
    assert.truthy(job > 0)

    local booted = vim.wait(3000, function()
      return output:find("Cadence", 1, true) ~= nil or exit_code ~= nil
    end, 25)
    assert.truthy(booted)
    assert.equal(exit_code, nil)

    vim.fn.chansend(job, "q")
    local exited = vim.wait(2500, function()
      return exit_code ~= nil
    end, 25)
    if not exited then
      pcall(vim.fn.jobstop, job)
    end

    pcall(os.remove, link_path)
    pcall(vim.fn.delete, tmp_dir, "rf")
    assert.truthy(exited)
    assert.equal(exit_code, 0)
  end)
end)

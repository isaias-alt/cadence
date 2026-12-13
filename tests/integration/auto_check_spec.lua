local runner = ...
local describe = runner.describe
local it = runner.it
local assert = runner.assert

local cadence = require("cadence")

local function feed(keys)
  local tc = vim.api.nvim_replace_termcodes(keys, true, false, true)
  vim.api.nvim_feedkeys(tc, "mtx", false)
end

describe("hybrid auto-check and opt-in buffer keymaps E2E", function()
  it("auto-evaluates after debounce in Normal mode when target state matches", function()
    cadence.reset()
    local finished_result = nil
    assert.truthy(cadence.setup({
      notify = false,
      ui = false,
      persist = false,
      auto_check = true,
      auto_check_debounce_ms = 30,
      on_result = function(result)
        finished_result = result
      end,
    }))

    local buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_set_current_buf(buf)

    assert.truthy(cadence.start("delete-word-dw"))
    feed("dw")
    vim.api.nvim_exec_autocmds("TextChanged", { buffer = vim.api.nvim_get_current_buf() })

    local done = vim.wait(500, function()
      return cadence.status() == "finished"
    end, 10)

    assert.truthy(done)
    assert.truthy(finished_result ~= nil)
    assert.equal(finished_result.status, "successful")
    assert.equal(finished_result.evidence_confidence, "high")
    assert.equal(finished_result.score.total, 100)
  end)

  it("does not trigger auto-check while in Insert mode or when user moves past target during debounce", function()
    cadence.reset()
    assert.truthy(cadence.setup({
      notify = false,
      ui = false,
      persist = false,
      auto_check = true,
      auto_check_debounce_ms = 50,
    }))

    local buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_set_current_buf(buf)

    assert.truthy(cadence.start("nav-vertical-j"))
    feed("j")
    vim.api.nvim_exec_autocmds("CursorMoved", { buffer = vim.api.nvim_get_current_buf() })
    feed("j")
    vim.api.nvim_exec_autocmds("CursorMoved", { buffer = vim.api.nvim_get_current_buf() })

    vim.wait(120, function()
      return cadence.status() == "finished"
    end, 10)
    assert.equal(cadence.status(), "active")
    assert.truthy(cadence.cancel())

    assert.truthy(cadence.start("change-inner-word-ciw"))
    feed("ciwdelta<Esc>")
    vim.api.nvim_exec_autocmds("TextChanged", { buffer = vim.api.nvim_get_current_buf() })

    local completed = vim.wait(500, function()
      return cadence.status() == "finished"
    end, 10)
    assert.truthy(completed)
    assert.equal(cadence.last_result().status, "successful")
  end)

  it("supports opt-in buffer-local check keymap without polluting evidence or global keymaps", function()
    cadence.reset()
    local global_before = #vim.api.nvim_get_keymap("n")
    assert.truthy(cadence.setup({
      notify = false,
      ui = false,
      persist = false,
      auto_check = false,
      keymaps = {
        check = ",c",
      },
    }))

    local buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_set_current_buf(buf)

    assert.truthy(cadence.start("delete-word-dw"))
    assert.equal(#vim.api.nvim_get_keymap("n"), global_before)

    feed("dw")
    feed(",c")

    assert.equal(cadence.status(), "finished")
    local result = cadence.last_result()
    assert.equal(result.status, "successful")
    assert.equal(result.evidence_confidence, "high")
    assert.equal(result.evidence_summary.stats.opaque_callbacks, 0)
    assert.equal(result.score.total, 100)
  end)

  it("does not prematurely auto-check marks-and-jumps and auto-checks zc/zo fold exercises", function()
    cadence.reset()
    assert.truthy(cadence.setup({
      notify = false,
      ui = true,
      persist = false,
      auto_check = true,
      auto_check_debounce_ms = 25,
    }))

    assert.truthy(cadence.open())

    assert.truthy(cadence.start("mark-set-and-jump"))
    vim.api.nvim_exec_autocmds("CursorMoved", { buffer = vim.api.nvim_get_current_buf() })
    vim.wait(70, function()
      return cadence.hub_mode() == "result"
    end, 10)
    assert.equal(cadence.hub_mode(), "practice")

    feed("ma")
    vim.wait(70, function()
      return cadence.hub_mode() == "result"
    end, 10)
    assert.equal(cadence.hub_mode(), "practice")

    feed("G'a")
    local mark_done = vim.wait(400, function()
      return cadence.hub_mode() == "result"
    end, 10)
    assert.truthy(mark_done)
    assert.equal(cadence.last_result().status, "successful")

    assert.truthy(cadence.start("jump-back-ctrl-o"))
    vim.wait(70, function()
      return cadence.hub_mode() == "result"
    end, 10)
    assert.equal(cadence.hub_mode(), "practice")
    feed("G<C-o>")
    local jump_done = vim.wait(400, function()
      return cadence.hub_mode() == "result"
    end, 10)
    assert.truthy(jump_done)
    assert.equal(cadence.last_result().status, "successful")

    assert.truthy(cadence.start("native-fold-close-zc"))
    feed("zc")
    local zc_done = vim.wait(400, function()
      return cadence.hub_mode() == "result"
    end, 10)
    assert.truthy(zc_done)
    assert.equal(cadence.last_result().status, "successful")

    assert.truthy(cadence.start("native-fold-open-zo"))
    feed("zo")
    local zo_done = vim.wait(400, function()
      return cadence.hub_mode() == "result"
    end, 10)
    assert.truthy(zo_done)
    assert.equal(cadence.last_result().status, "successful")

    assert.truthy(cadence.start("delete-word-dw"))
    feed("x")
    vim.wait(70, function()
      return false
    end, 10)
    local brief = table.concat(vim.api.nvim_buf_get_lines(cadence.workspace():right_buf(), 0, -1, false), "\n")
    assert.truthy(brief:find("mismatch", 1, true) ~= nil)

    cadence.close()
  end)

  it("auto-checks marks-and-jumps in an interactive UI-attached Neovim loop without SafeState timer starvation", function()
    local chan = vim.fn.jobstart({ "nvim", "--embed", "--clean", "-u", "NONE" }, { rpc = true })
    assert.truthy(chan > 0)

    local ok_test, test_err = pcall(function()
      vim.rpcrequest(chan, "nvim_ui_attach", 100, 30, {})
      vim.rpcrequest(chan, "nvim_command", "set rtp+=.")
      vim.rpcrequest(
        chan,
        "nvim_exec_lua",
        [[
          local c = require("cadence")
          c.setup({ notify = false, ui = true, persist = false, auto_check = true, auto_check_debounce_ms = 120 })
          c.open()
          c.start("mark-set-and-jump")
          local t = vim.uv.new_timer()
          _G._cadence_redraw_timer = t
          t:start(20, 20, vim.schedule_wrap(function()
            vim.cmd("redraw")
          end))
        ]],
        {}
      )

      for _, k in ipairs({ "m", "a", "G", "'", "a" }) do
        vim.rpcrequest(chan, "nvim_input", k)
        vim.wait(40, function()
          return false
        end, 10)
      end

      local mark_done = vim.wait(600, function()
        return vim.rpcrequest(chan, "nvim_exec_lua", "return require('cadence').hub_mode()", {}) == "result"
      end, 20)
      assert.truthy(mark_done)
      assert.equal(
        vim.rpcrequest(chan, "nvim_exec_lua", "return require('cadence').last_result().status", {}),
        "successful"
      )

      vim.rpcrequest(chan, "nvim_exec_lua", "require('cadence').start('jump-back-ctrl-o')", {})
      for _, k in ipairs({ "G", "<C-o>" }) do
        vim.rpcrequest(chan, "nvim_input", k)
        vim.wait(40, function()
          return false
        end, 10)
      end

      local jump_done = vim.wait(600, function()
        return vim.rpcrequest(chan, "nvim_exec_lua", "return require('cadence').hub_mode()", {}) == "result"
      end, 20)
      assert.truthy(jump_done)
      assert.equal(
        vim.rpcrequest(chan, "nvim_exec_lua", "return require('cadence').last_result().status", {}),
        "successful"
      )

      vim.rpcrequest(chan, "nvim_exec_lua", "require('cadence').start('native-fold-close-zc')", {})
      for _, k in ipairs({ "z", "c" }) do
        vim.rpcrequest(chan, "nvim_input", k)
        vim.wait(40, function()
          return false
        end, 10)
      end

      local fold_done = vim.wait(600, function()
        return vim.rpcrequest(chan, "nvim_exec_lua", "return require('cadence').hub_mode()", {}) == "result"
      end, 20)
      assert.truthy(fold_done)
      assert.equal(
        vim.rpcrequest(chan, "nvim_exec_lua", "return require('cadence').last_result().status", {}),
        "successful"
      )
    end)

    pcall(vim.fn.jobstop, chan)
    assert.truthy(ok_test, tostring(test_err))
  end)
end)

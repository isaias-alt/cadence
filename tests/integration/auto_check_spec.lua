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
end)

local runner = ...
local describe = runner.describe
local it = runner.it
local assert = runner.assert

local cadence = require("cadence")

local function feed(keys)
  local tc = vim.api.nvim_replace_termcodes(keys, true, false, true)
  vim.api.nvim_feedkeys(tc, "mtx", false)
end

describe("Stage 1 Block D native diagnostics E2E", function()
  it("completes ]d, [d, and ]d + ciw workflow exercises with high confidence and cleans diagnostics", function()
    cadence.reset()
    assert.truthy(cadence.setup({
      notify = false,
      ui = true,
      persist = false,
      auto_check = true,
      auto_check_debounce_ms = 25,
    }))

    assert.truthy(cadence.open())

    assert.truthy(cadence.start("diag-next-jump"))
    local ex_buf = vim.api.nvim_get_current_buf()
    assert.equal(#vim.diagnostic.get(ex_buf), 2)
    feed("]d")
    local done_next = vim.wait(400, function()
      return cadence.hub_mode() == "result"
    end, 10)
    assert.truthy(done_next)
    assert.equal(cadence.last_result().status, "successful")
    assert.equal(cadence.last_result().evidence_confidence, "high")
    assert.equal(cadence.last_result().score.total, 100)

    assert.truthy(cadence.start("diag-prev-jump"))
    feed("[d")
    local done_prev = vim.wait(400, function()
      return cadence.hub_mode() == "result"
    end, 10)
    assert.truthy(done_prev)
    assert.equal(cadence.last_result().status, "successful")
    assert.equal(cadence.last_result().evidence_confidence, "high")

    assert.truthy(cadence.start("diag-jump-and-fix"))
    feed("]dciwreturn<Esc>")
    local done_fix = vim.wait(400, function()
      return cadence.hub_mode() == "result"
    end, 10)
    assert.truthy(done_fix)
    assert.equal(cadence.last_result().status, "successful")
    assert.equal(cadence.last_result().evidence_confidence, "high")
    assert.equal(cadence.last_result().score.total, 100)

    cadence.close()
  end)
end)

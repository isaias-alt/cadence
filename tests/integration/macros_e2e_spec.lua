local runner = ...
local describe = runner.describe
local it = runner.it
local assert = runner.assert

local cadence = require("cadence")

local function feed(keys)
  local tc = vim.api.nvim_replace_termcodes(keys, true, false, true)
  vim.api.nvim_feedkeys(tc, "mtx", false)
end

local function setup_user_buffer()
  local win = vim.api.nvim_get_current_win()
  local buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, { "user buffer" })
  vim.api.nvim_win_set_buf(win, buf)
  return win, buf
end

describe("optional automation macro exercises E2E", function()
  it("completes macro recording and replay workflows and distinguishes manual edits", function()
    cadence.reset()
    cadence.setup({ notify = false, ui = false, persist = false })
    setup_user_buffer()

    assert.truthy(cadence.start("macro-delete-first-word"))
    feed("dwjdwjdw")
    local ok_manual, res_manual = cadence.check()
    assert.truthy(ok_manual)
    assert.equal(res_manual.outcome.correct, true)
    assert.equal(res_manual.status, "partially_successful")

    assert.truthy(cadence.start("macro-delete-first-word"))
    feed("qadwjq2@a")
    local ok_macro, res_macro = cadence.check()
    assert.truthy(ok_macro)
    assert.equal(res_macro.status, "successful")
    assert.equal(res_macro.evidence_confidence, "high")

    assert.truthy(cadence.start("macro-record-and-replay"))
    feed("qaI- <Esc>jq2@a")
    local ok_prefix, res_prefix = cadence.check()
    assert.truthy(ok_prefix)
    assert.equal(res_prefix.status, "successful")
    assert.equal(res_prefix.evidence_confidence, "high")
  end)
end)

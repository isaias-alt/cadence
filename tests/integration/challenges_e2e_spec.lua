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

describe("multi-concept Vim motion challenges E2E", function()
  it("completes all five refactoring and multi-motion challenges", function()
    cadence.reset()
    cadence.setup({ notify = false, ui = false, persist = false, auto_check = false })
    setup_user_buffer()

    assert.truthy(cadence.start("challenge-refactor-args"))
    feed("f(ldf,x")
    local ok1, res1 = cadence.check()
    assert.truthy(ok1)
    assert.equal(res1.status, "successful")

    assert.truthy(cadence.start("challenge-swap-lines"))
    feed("ddp")
    local ok2, res2 = cadence.check()
    assert.truthy(ok2)
    assert.equal(res2.status, "successful")

    assert.truthy(cadence.start("challenge-clean-logs"))
    feed(":g/print/d<CR>")
    local ok3, res3 = cadence.check()
    assert.truthy(ok3)
    assert.equal(res3.status, "successful")

    assert.truthy(cadence.start("challenge-update-status"))
    feed('f"ci"published<Esc>')
    local ok4, res4 = cadence.check()
    assert.truthy(ok4)
    assert.equal(res4.status, "successful")

    assert.truthy(cadence.start("challenge-batch-comment"))
    feed("<C-v>2jI-- <Esc>")
    local ok5, res5 = cadence.check()
    assert.truthy(ok5)
    assert.equal(res5.status, "successful")
  end)
end)

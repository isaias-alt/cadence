local runner = ...
local describe = runner.describe
local it = runner.it
local assert = runner.assert

local cadence = require("cadence")

local function feed(keys)
  local tc = vim.api.nvim_replace_termcodes(keys, true, false, true)
  vim.api.nvim_feedkeys(tc, "mtx", false)
end

describe("scoring and :CadenceReview E2E", function()
  it("records score in attempt history and starts a recommended review exercise", function()
    cadence.reset()
    cadence.setup({ notify = false, ui = false, persist = false })

    local buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_set_current_buf(buf)

    local ok_empty = cadence.review()
    assert.falsy(ok_empty)

    assert.truthy(cadence.start("delete-word-dw"))
    feed("xxxxxx")
    local ok1, res1 = cadence.check()
    assert.truthy(ok1)
    assert.equal(res1.status, "partially_successful")
    assert.truthy(res1.score.total < 100)

    local attempts = cadence.attempts("delete-word-dw")
    assert.equal(attempts[1].score, res1.score.total)

    feed(":CadenceReview<CR>")
    assert.equal(cadence.status(), "active")
    assert.truthy(cadence.current_exercise() ~= nil)
    assert.truthy(cadence.cancel())
  end)
end)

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

describe("Stage 1 Block C and workflow exercises E2E", function()
  it("completes character navigation exercises (f:, dt), and f,; workflow)", function()
    cadence.reset()
    cadence.setup({ notify = false, ui = false, persist = false })
    setup_user_buffer()

    assert.truthy(cadence.start("char-find-f"))
    feed("f:")
    local ok_f, res_f = cadence.check()
    assert.truthy(ok_f)
    assert.equal(res_f.status, "successful")

    assert.truthy(cadence.start("char-till-delete-dt"))
    feed("dt)")
    local ok_dt, res_dt = cadence.check()
    assert.truthy(ok_dt)
    assert.equal(res_dt.status, "successful")

    assert.truthy(cadence.start("char-repeat-semicolon"))
    feed("f,;")
    local ok_semi, res_semi = cadence.check()
    assert.truthy(ok_semi)
    assert.equal(res_semi.status, "successful")
  end)

  it("completes dot-repeat workflows and marks non-dot repetition as partially_successful", function()
    cadence.reset()
    cadence.setup({ notify = false, ui = false, persist = false })
    setup_user_buffer()

    assert.truthy(cadence.start("repeat-delete-dot"))
    feed("dwdw")
    local ok_nodot, res_nodot = cadence.check()
    assert.truthy(ok_nodot)
    assert.equal(res_nodot.outcome.correct, true)
    assert.equal(res_nodot.status, "partially_successful")

    assert.truthy(cadence.start("repeat-delete-dot"))
    feed("dw.")
    local ok_dot, res_dot = cadence.check()
    assert.truthy(ok_dot)
    assert.equal(res_dot.status, "successful")

    assert.truthy(cadence.start("repeat-delete-line-dot"))
    feed("dd.")
    local ok_dd, res_dd = cadence.check()
    assert.truthy(ok_dd)
    assert.equal(res_dd.status, "successful")
  end)

  it("completes marks, jump list, and search-and-change workflow exercises", function()
    cadence.reset()
    cadence.setup({ notify = false, ui = false, persist = false })
    setup_user_buffer()

    assert.truthy(cadence.start("mark-set-and-jump"))
    feed("maG'a")
    local ok_mark, res_mark = cadence.check()
    assert.truthy(ok_mark)
    assert.equal(res_mark.status, "successful")

    assert.truthy(cadence.start("jump-back-ctrl-o"))
    feed("G<C-o>")
    local ok_jump, res_jump = cadence.check()
    assert.truthy(ok_jump)
    assert.equal(res_jump.status, "successful")

    assert.truthy(cadence.start("workflow-search-and-change"))
    feed("/old<CR>ciwnew<Esc>")
    local ok_wf, res_wf = cadence.check()
    assert.truthy(ok_wf)
    assert.equal(res_wf.status, "successful")
  end)
end)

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

describe("Stage 1 Block B and C exercises E2E", function()
  it("completes visual editing exercises (viwd and Vd)", function()
    cadence.reset()
    cadence.setup({ notify = false, ui = false, persist = false })
    setup_user_buffer()

    assert.truthy(cadence.start("visual-delete-word"))
    feed("viwd")
    local ok_viw, res_viw = cadence.check()
    assert.truthy(ok_viw)
    assert.equal(res_viw.status, "successful")

    assert.truthy(cadence.start("visual-line-delete"))
    feed("Vd")
    local ok_vl, res_vl = cadence.check()
    assert.truthy(ok_vl)
    assert.equal(res_vl.status, "successful")
  end)

  it("completes search exercises (/target and *)", function()
    cadence.reset()
    cadence.setup({ notify = false, ui = false, persist = false })
    setup_user_buffer()

    assert.truthy(cadence.start("search-forward-slash"))
    feed("/target<CR>")
    local ok_s, res_s = cadence.check()
    assert.truthy(ok_s)
    assert.equal(res_s.status, "successful")

    assert.truthy(cadence.start("search-word-star"))
    feed("*")
    local ok_star, res_star = cadence.check()
    assert.truthy(ok_star)
    assert.equal(res_star.status, "successful")
  end)

  it("completes replacement exercises (rc and :s)", function()
    cadence.reset()
    cadence.setup({ notify = false, ui = false, persist = false })
    setup_user_buffer()

    assert.truthy(cadence.start("replace-char-r"))
    feed("rc")
    local ok_r, res_r = cadence.check()
    assert.truthy(ok_r)
    assert.equal(res_r.status, "successful")

    assert.truthy(cadence.start("substitute-line-s"))
    feed(":s/beta/BETA/<CR>")
    local ok_sub, res_sub = cadence.check()
    assert.truthy(ok_sub)
    assert.equal(res_sub.status, "successful")
  end)

  it("completes register exercises (yyp and named register a)", function()
    cadence.reset()
    cadence.setup({ notify = false, ui = false, persist = false })
    setup_user_buffer()

    assert.truthy(cadence.start("yank-and-paste-line"))
    feed("yyp")
    local ok_yp, res_yp = cadence.check()
    assert.truthy(ok_yp)
    assert.equal(res_yp.status, "successful")

    assert.truthy(cadence.start("named-register-yank-paste"))
    feed('"ayiwj"ap')
    local ok_reg, res_reg = cadence.check()
    assert.truthy(ok_reg)
    assert.equal(res_reg.status, "successful")
    assert.equal(res_reg.score.total, 100)
  end)
end)

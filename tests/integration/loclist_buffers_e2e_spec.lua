local runner = ...
local describe = runner.describe
local it = runner.it
local assert = runner.assert

local cadence = require("cadence")

local function feed(keys)
  local tc = vim.api.nvim_replace_termcodes(keys, true, false, true)
  vim.api.nvim_feedkeys(tc, "mtx", false)
end

local function listed_buf_count()
  local count = 0
  for _, b in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_valid(b) and vim.api.nvim_get_option_value("buflisted", { buf = b }) then
      count = count + 1
    end
  end
  return count
end

describe("location list and isolated alternate buffer exercises E2E", function()
  it("evaluates :lnext and :lprev and restores the user window location list", function()
    cadence.reset()
    cadence.setup({ notify = false, ui = false, persist = false, auto_check = false })

    local win = vim.api.nvim_get_current_win()
    local user_buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_buf_set_lines(user_buf, 0, -1, false, { "user line 1", "user line 2" })
    vim.api.nvim_win_set_buf(win, user_buf)
    vim.fn.setloclist(win, {}, "r", {
      title = "UserLoc",
      items = { { bufnr = user_buf, lnum = 2, col = 1, text = "user loc" } },
    })

    assert.truthy(cadence.start("native-loclist-lnext"))
    feed(":lnext<CR>")
    local ok1, res1 = cadence.check()
    assert.truthy(ok1)
    assert.equal(res1.status, "successful")
    assert.equal(res1.evidence_confidence, "high")
    assert.equal(res1.score.total, 100)

    local restored1 = vim.fn.getloclist(win, { all = 1 })
    assert.equal(restored1.title, "UserLoc")
    assert.equal(#restored1.items, 1)

    assert.truthy(cadence.start("native-loclist-lprev"))
    feed(":lprev<CR>")
    local ok2, res2 = cadence.check()
    assert.truthy(ok2)
    assert.equal(res2.status, "successful")
    assert.equal(res2.evidence_confidence, "high")
    assert.equal(res2.score.total, 100)

    local restored2 = vim.fn.getloclist(win, { all = 1 })
    assert.equal(restored2.title, "UserLoc")
    assert.equal(#restored2.items, 1)
    assert.equal(vim.api.nvim_win_get_buf(win), user_buf)
  end)

  it("accepts :lne for :lnext and does not accept :ln (which is :lnoremap)", function()
    cadence.reset()
    cadence.setup({ notify = false, ui = false, persist = false, auto_check = false })

    assert.truthy(cadence.start("native-loclist-lnext"))
    feed(":ln<CR>")
    local ok_ln, res_ln = cadence.check()
    assert.truthy(ok_ln)
    assert.equal(res_ln.status, "unsuccessful")
    assert.equal(res_ln.operation.status, "unmatched")

    assert.truthy(cadence.start("native-loclist-lnext"))
    feed(":lne<CR>")
    local ok_lne, res_lne = cadence.check()
    assert.truthy(ok_lne)
    assert.equal(res_lne.status, "successful")
    assert.equal(res_lne.score.total, 100)
  end)

  it("evaluates <C-^>, :b#, and cross-buffer editing with zero buflist pollution and full cleanup", function()
    cadence.reset()
    cadence.setup({ notify = false, ui = false, persist = false, auto_check = false })

    local win = vim.api.nvim_get_current_win()
    local user_buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_buf_set_lines(user_buf, 0, -1, false, { "user buffer" })
    vim.api.nvim_win_set_buf(win, user_buf)
    local listed_before = listed_buf_count()
    local total_bufs_before = #vim.api.nvim_list_bufs()

    assert.truthy(cadence.start("buf-alternate-ctrl-caret"))
    assert.equal(listed_buf_count(), listed_before)
    feed("<C-^>")
    local ok1, res1 = cadence.check()
    assert.truthy(ok1)
    assert.equal(res1.status, "successful")
    assert.equal(res1.evidence_confidence, "high")
    assert.equal(res1.score.total, 100)
    assert.equal(res1.evidence_summary.stats.left_exercise_buf, false)
    assert.equal(vim.api.nvim_win_get_buf(win), user_buf)
    assert.equal(listed_buf_count(), listed_before)
    assert.equal(#vim.api.nvim_list_bufs(), total_bufs_before)

    assert.truthy(cadence.start("buf-alternate-ex-bhash"))
    feed(":b#<CR>")
    local ok2, res2 = cadence.check()
    assert.truthy(ok2)
    assert.equal(res2.status, "successful")
    assert.equal(res2.evidence_confidence, "high")
    assert.equal(res2.score.total, 100)

    assert.truthy(cadence.start("buf-switch-and-edit"))
    feed("<C-^>ciwfinal<Esc>")
    local ok3, res3 = cadence.check()
    assert.truthy(ok3)
    assert.equal(res3.status, "successful")
    assert.equal(res3.evidence_confidence, "high")
    assert.equal(res3.score.total, 100)
    assert.equal(res3.evidence_summary.stats.left_exercise_buf, false)
    assert.equal(vim.api.nvim_win_get_buf(win), user_buf)
    assert.equal(#vim.api.nvim_list_bufs(), total_bufs_before)
  end)

  it("auto-checks alternate buffer and location list exercises inside the floating Hub", function()
    cadence.reset()
    cadence.setup({
      notify = false,
      ui = true,
      persist = false,
      auto_check = true,
      auto_check_debounce_ms = 25,
    })

    assert.truthy(cadence.open())
    assert.truthy(cadence.start("buf-alternate-ctrl-caret"))
    feed("<C-^>")
    local buf_done = vim.wait(400, function()
      return cadence.hub_mode() == "result"
    end, 10)
    assert.truthy(buf_done)
    assert.equal(cadence.last_result().status, "successful")

    assert.truthy(cadence.start("native-loclist-lnext"))
    feed(":lnext<CR>")
    local loc_done = vim.wait(400, function()
      return cadence.hub_mode() == "result"
    end, 10)
    assert.truthy(loc_done)
    assert.equal(cadence.last_result().status, "successful")

    cadence.close()
  end)
end)

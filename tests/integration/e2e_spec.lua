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
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, { "user buffer line 1", "user buffer line 2" })
  vim.api.nvim_win_set_buf(win, buf)
  vim.api.nvim_win_set_cursor(win, { 2, 4 })
  return win, buf
end

describe("cadence end-to-end", function()
  it("completes delete-word-dw via commands, excludes CadenceCheck from evidence, and restores state", function()
    cadence.reset()
    local before_maps = #vim.api.nvim_get_keymap("n")
    local ok_setup = cadence.setup({ notify = false, persist = false })
    assert.truthy(ok_setup)
    assert.equal(#vim.api.nvim_get_keymap("n"), before_maps)

    local win, orig_buf = setup_user_buffer()
    vim.fn.setreg("a", "preserve_me")

    feed(":CadenceStart delete-word-dw<CR>")
    assert.equal(cadence.status(), "active")
    feed("dw")
    feed(":CadenceCheck<CR>")

    local result = cadence.last_result()
    assert.truthy(result ~= nil)
    assert.equal(result.status, "successful")
    assert.equal(result.outcome.correct, true)
    assert.equal(result.operation.status, "matched")
    assert.equal(result.evidence_confidence, "high")
    assert.equal(#result.evidence_summary.operations, 1)

    assert.equal(vim.api.nvim_get_current_win(), win)
    assert.equal(vim.api.nvim_get_current_buf(), orig_buf)
    assert.deep_equal(vim.api.nvim_win_get_cursor(win), { 2, 4 })
    assert.equal(vim.fn.getreg("a"), "preserve_me")
  end)

  it("marks character-by-character deletion on dw exercise as partially_successful", function()
    cadence.reset()
    cadence.setup({ notify = false, persist = false })
    setup_user_buffer()

    assert.truthy(cadence.start("delete-word-dw"))
    feed("xxxxxx")
    local ok, result = cadence.check()

    assert.truthy(ok)
    assert.equal(result.outcome.correct, true)
    assert.equal(result.operation.status, "unmatched")
    assert.equal(result.status, "partially_successful")
    assert.equal(result.evidence_confidence, "high")
  end)

  it("marks opaque Lua callback solution as inconclusive without touching user keymaps", function()
    cadence.reset()
    cadence.setup({ notify = false, persist = false })
    setup_user_buffer()

    vim.keymap.set("n", ",z", function()
      vim.api.nvim_buf_set_lines(0, 0, -1, false, { "beta gamma" })
    end, { desc = "custom opaque edit" })

    assert.truthy(cadence.start("delete-word-dw"))
    feed(",z")
    local ok, result = cadence.check()

    local preserved = false
    for _, m in ipairs(vim.api.nvim_get_keymap("n")) do
      if m.lhs == ",z" and type(m.callback) == "function" then
        preserved = true
      end
    end
    vim.keymap.del("n", ",z")

    assert.truthy(ok)
    assert.truthy(preserved)
    assert.equal(result.outcome.correct, true)
    assert.equal(result.operation.status, "inconclusive")
    assert.equal(result.status, "inconclusive")
    assert.equal(result.evidence_confidence, "low")
  end)

  it("accepts user RHS mapping expanding to dw without modifying it", function()
    cadence.reset()
    cadence.setup({ notify = false, persist = false })
    setup_user_buffer()

    vim.keymap.set("n", ",d", "dw", { remap = false })

    assert.truthy(cadence.start("delete-word-dw"))
    feed(",d")
    local ok, result = cadence.check()
    vim.keymap.del("n", ",d")

    assert.truthy(ok)
    assert.equal(result.status, "successful")
    assert.equal(result.outcome.correct, true)
    assert.equal(result.operation.status, "matched")
  end)

  it("completes change-inner-word-ciw and nav-word-forward exercises", function()
    cadence.reset()
    cadence.setup({ notify = false, persist = false })
    setup_user_buffer()

    assert.truthy(cadence.start("change-inner-word-ciw"))
    feed("ciwdelta<Esc>")
    local ok_ciw, res_ciw = cadence.check()
    assert.truthy(ok_ciw)
    assert.equal(res_ciw.status, "successful")
    assert.equal(res_ciw.evidence_confidence, "high")

    assert.truthy(cadence.start("nav-word-forward"))
    feed("w")
    local ok_nav, res_nav = cadence.check()
    assert.truthy(ok_nav)
    assert.equal(res_nav.status, "successful")
    assert.equal(res_nav.outcome.cursor_match, true)
  end)

  it("returns unsuccessful when final state is wrong even if expected operation ran", function()
    cadence.reset()
    cadence.setup({ notify = false, persist = false })
    setup_user_buffer()

    assert.truthy(cadence.start("delete-word-dw"))
    feed("dwdw")
    local ok, result = cadence.check()

    assert.truthy(ok)
    assert.equal(result.status, "unsuccessful")
    assert.equal(result.outcome.correct, false)
    assert.equal(result.operation.status, "matched")
  end)

  it("cancels cleanly via command and supports custom declarative exercise definitions", function()
    cadence.reset()
    cadence.setup({ notify = false, persist = false })
    local win, orig_buf = setup_user_buffer()

    feed(":CadenceStart nav-word-forward<CR>")
    assert.equal(cadence.status(), "active")
    feed(":CadenceCancel<CR>")
    assert.equal(cadence.status(), "cancelled")
    assert.equal(vim.api.nvim_get_current_buf(), orig_buf)
    assert.deep_equal(vim.api.nvim_win_get_cursor(win), { 2, 4 })

    local ok_custom = cadence.start({
      id = "custom-outcome-demo",
      title = "Custom outcome",
      evaluation_mode = "outcome",
      initial_state = { lines = { "foo bar" }, cursor = { 1, 0 } },
      target_state = { lines = { "FOO bar" } },
    })
    assert.truthy(ok_custom)
    feed(":s/foo/FOO/<CR>")
    local ok_check, res = cadence.check()
    assert.truthy(ok_check)
    assert.equal(res.status, "successful")
  end)
end)

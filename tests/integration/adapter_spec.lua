local runner = ...
local describe = runner.describe
local it = runner.it
local assert = runner.assert

local adapter_mod = require("cadence.integration.neovim.adapter")
local exercise_mod = require("cadence.core.exercise")

describe("integration.neovim.adapter", function()
  it("opens an isolated buffer in the current window and restores buffer, cursor, and local options", function()
    local orig_win = vim.api.nvim_get_current_win()
    local orig_buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_buf_set_lines(orig_buf, 0, -1, false, { "user line one", "user line two" })
    vim.api.nvim_win_set_buf(orig_win, orig_buf)
    vim.api.nvim_win_set_cursor(orig_win, { 2, 5 })
    vim.api.nvim_set_option_value("foldenable", true, { win = orig_win })
    vim.fn.setreg("a", "keep_this_register")

    local ok_ex, ex = exercise_mod.validate({
      id = "adapter-test",
      title = "Adapter test",
      initial_state = { lines = { "alpha beta" }, cursor = { 1, 6 } },
      target_state = { lines = { "alpha " }, cursor = { 1, 5 } },
    })
    assert.truthy(ok_ex)

    local adapter = adapter_mod.new()
    local prepared = adapter.prepare_exercise(ex)
    assert.truthy(prepared)

    local ex_buf = vim.api.nvim_get_current_buf()
    assert.not_equal(ex_buf, orig_buf)
    assert.equal(vim.api.nvim_get_current_win(), orig_win)
    assert.equal(vim.api.nvim_get_option_value("buftype", { buf = ex_buf }), "nofile")
    assert.equal(vim.api.nvim_get_option_value("swapfile", { buf = ex_buf }), false)
    assert.equal(vim.api.nvim_get_option_value("foldenable", { win = orig_win }), false)

    local snap = adapter.capture_state()
    assert.equal(snap.buf_valid, true)
    assert.deep_equal(snap.lines, { "alpha beta" })
    assert.deep_equal(snap.cursor, { 1, 6 })

    vim.api.nvim_feedkeys("u", "ntx", false)
    assert.deep_equal(vim.api.nvim_buf_get_lines(ex_buf, 0, -1, false), { "alpha beta" })

    adapter.restore_environment()

    assert.equal(vim.api.nvim_get_current_win(), orig_win)
    assert.equal(vim.api.nvim_get_current_buf(), orig_buf)
    assert.deep_equal(vim.api.nvim_win_get_cursor(orig_win), { 2, 5 })
    assert.equal(vim.api.nvim_get_option_value("foldenable", { win = orig_win }), true)
    assert.equal(vim.api.nvim_buf_is_valid(ex_buf), false)
    assert.deep_equal(vim.api.nvim_buf_get_lines(orig_buf, 0, -1, false), { "user line one", "user line two" })
    assert.equal(vim.fn.getreg("a"), "keep_this_register")
  end)

  it("handles externally wiped exercise buffer safely on capture and restore", function()
    local orig_win = vim.api.nvim_get_current_win()
    local orig_buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_win_set_buf(orig_win, orig_buf)

    local ok_ex, ex = exercise_mod.validate({
      id = "wipe-test",
      title = "Wipe test",
      initial_state = { lines = { "alpha" }, cursor = { 1, 0 } },
      target_state = { lines = { "alpha" } },
    })
    assert.truthy(ok_ex)

    local adapter = adapter_mod.new()
    assert.truthy(adapter.prepare_exercise(ex))
    local ex_buf = vim.api.nvim_get_current_buf()
    vim.api.nvim_buf_delete(ex_buf, { force = true })

    local snap = adapter.capture_state()
    assert.equal(snap.buf_valid, false)

    adapter.restore_environment()
    assert.equal(vim.api.nvim_get_current_buf(), orig_buf)
  end)
end)

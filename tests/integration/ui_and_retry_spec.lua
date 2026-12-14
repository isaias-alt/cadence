local runner = ...
local describe = runner.describe
local it = runner.it
local assert = runner.assert

local cadence = require("cadence")
local ui = require("cadence.interface.neovim.ui")

local function feed(keys)
  local tc = vim.api.nvim_replace_termcodes(keys, true, false, true)
  vim.api.nvim_feedkeys(tc, "mtx", false)
end

local function setup_user_buffer()
  local win = vim.api.nvim_get_current_win()
  local buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, { "original content" })
  vim.api.nvim_win_set_buf(win, buf)
  vim.api.nvim_win_set_cursor(win, { 1, 3 })
  return win, buf
end

describe("interface.neovim.ui and retry", function()
  it("renders persistent virtual banner above line 1 without altering buffer content or evidence", function()
    cadence.reset()
    cadence.setup({ notify = false, ui = true, persist = false })
    setup_user_buffer()

    assert.truthy(cadence.start("delete-word-dw"))
    local ex_buf = vim.api.nvim_get_current_buf()
    local marks = vim.api.nvim_buf_get_extmarks(ex_buf, ui.banner_namespace(), 0, -1, { details = true })

    assert.equal(#marks, 1)
    assert.equal(marks[1][2], 0)
    assert.truthy(marks[1][4].virt_lines_above)
    assert.truthy(#marks[1][4].virt_lines >= 3)
    assert.equal(vim.fn.winsaveview().topfill, #marks[1][4].virt_lines)
    assert.deep_equal(vim.api.nvim_buf_get_lines(ex_buf, 0, -1, false), { "alpha beta gamma" })
    assert.deep_equal(vim.api.nvim_win_get_cursor(0), { 1, 0 })

    feed("dw")
    local ok, result = cadence.check()
    assert.truthy(ok)
    assert.equal(result.status, "successful")
    assert.equal(result.evidence_confidence, "high")
    assert.equal(result.evidence_summary.stats.external_mutations, 0)
  end)

  it("shows a non-focus-stealing result float and closes it on dismiss or next start", function()
    cadence.reset()
    cadence.setup({ notify = false, ui = true, persist = false })
    local win, orig_buf = setup_user_buffer()

    assert.truthy(cadence.start("delete-word-dw"))
    feed("dw")
    feed(":CadenceCheck<CR>")

    local float_win = ui.result_win()
    assert.truthy(float_win ~= nil and vim.api.nvim_win_is_valid(float_win))
    assert.equal(vim.api.nvim_get_current_win(), win)
    assert.equal(vim.api.nvim_get_current_buf(), orig_buf)

    local float_buf = vim.api.nvim_win_get_buf(float_win)
    local float_lines = vim.api.nvim_buf_get_lines(float_buf, 0, -1, false)
    assert.truthy(table.concat(float_lines, "\n"):find("successful", 1, true) ~= nil)

    feed(":CadenceDismiss<CR>")
    assert.equal(ui.result_win(), nil)
  end)

  it("supports :CadenceRetry both mid-exercise and after completion", function()
    cadence.reset()
    cadence.setup({ notify = false, ui = true, persist = false })
    setup_user_buffer()

    assert.truthy(cadence.start("delete-word-dw"))
    feed("xx")
    assert.deep_equal(vim.api.nvim_buf_get_lines(0, 0, -1, false), { "pha beta gamma" })

    feed(":CadenceRetry<CR>")
    assert.equal(cadence.status(), "active")
    assert.deep_equal(vim.api.nvim_buf_get_lines(0, 0, -1, false), { "alpha beta gamma" })
    assert.deep_equal(vim.api.nvim_win_get_cursor(0), { 1, 0 })

    feed("dw")
    feed(":CadenceCheck<CR>")
    assert.equal(cadence.last_result().status, "successful")
    assert.equal(cadence.last_result().evidence_summary.stats.buffer_mutations, 1)

    feed(":CadenceRetry<CR>")
    assert.equal(cadence.status(), "active")
    assert.equal(ui.result_win(), nil)
    assert.deep_equal(vim.api.nvim_buf_get_lines(0, 0, -1, false), { "alpha beta gamma" })
    assert.truthy(cadence.cancel())
  end)

  it("preserves user setup options when plugin/cadence.lua is sourced afterward and restores banner topfill on alternate buffers", function()
    cadence.reset()
    assert.truthy(cadence.setup({
      notify = false,
      ui = true,
      persist = false,
      auto_check = false,
      keymaps = { check = "<leader>cc" },
    }))
    assert.equal(cadence.is_initialized(), true)

    local prev_loaded = vim.g.loaded_cadence
    vim.g.loaded_cadence = nil
    dofile("plugin/cadence.lua")
    vim.g.loaded_cadence = prev_loaded

    assert.equal(cadence.auto_check_enabled(), false)
    assert.equal(cadence.keymaps().check, "<leader>cc")

    setup_user_buffer()
    assert.truthy(cadence.start("buf-alternate-ctrl-caret"))
    feed("<C-^>")
    local alt_buf = vim.api.nvim_get_current_buf()
    local alt_marks = vim.api.nvim_buf_get_extmarks(alt_buf, ui.banner_namespace(), 0, -1, { details = true })
    assert.equal(#alt_marks, 1)
    assert.equal(vim.fn.winsaveview().topfill, #alt_marks[1][4].virt_lines)
    assert.truthy(cadence.cancel())
  end)
end)

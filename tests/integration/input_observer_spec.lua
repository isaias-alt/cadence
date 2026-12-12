local runner = ...
local describe = runner.describe
local it = runner.it
local assert = runner.assert

local input_observer = require("cadence.integration.neovim.input_observer")
local evidence = require("cadence.evaluation.evidence")

local function feed(keys)
  local tc = vim.api.nvim_replace_termcodes(keys, true, false, true)
  vim.api.nvim_feedkeys(tc, "mtx", false)
end

describe("integration.neovim.input_observer", function()
  it("captures dw and ignores Cadence submission command from evidence", function()
    local buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_set_current_buf(buf)
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, { "alpha beta gamma" })
    vim.api.nvim_win_set_cursor(0, { 1, 0 })

    local observer = input_observer.new()
    local cmd_called = false
    vim.api.nvim_create_user_command("CadenceTestSubmit", function()
      cmd_called = true
    end, {})

    observer:start(buf, { ignore_cmdline_pattern = "^%s*Cadence" })
    feed("dw")
    feed(":CadenceTestSubmit<CR>")
    local raw = observer:stop()

    vim.api.nvim_del_user_command("CadenceTestSubmit")
    local fallback = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_set_current_buf(fallback)
    vim.api.nvim_buf_delete(buf, { force = true })

    local summary = evidence.analyze(raw, {})
    assert.truthy(cmd_called)
    assert.equal(summary.confidence, "high")
    assert.equal(#summary.operations, 1)
    assert.equal(summary.operations[1].kind, "operator_motion")
    assert.equal(summary.operations[1].operator, "d")
    assert.equal(summary.operations[1].motion, "w")
  end)

  it("ignores keystrokes in other buffers and stops recording after stop()", function()
    local ex_buf = vim.api.nvim_create_buf(false, true)
    local other_buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_buf_set_lines(ex_buf, 0, -1, false, { "alpha beta" })
    vim.api.nvim_buf_set_lines(other_buf, 0, -1, false, { "other line" })
    vim.api.nvim_set_current_buf(ex_buf)

    local observer = input_observer.new()
    observer:start(ex_buf)
    vim.api.nvim_set_current_buf(other_buf)
    feed("w")
    vim.api.nvim_set_current_buf(ex_buf)
    feed("w")
    local raw = observer:stop()
    feed("b")

    local fallback = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_set_current_buf(fallback)
    vim.api.nvim_buf_delete(ex_buf, { force = true })
    vim.api.nvim_buf_delete(other_buf, { force = true })

    local summary = evidence.analyze(raw, {})
    assert.equal(summary.stats.key_events, 1)
    assert.equal(summary.stats.left_exercise_buf, true)
    assert.equal(#summary.operations, 1)
    assert.equal(summary.operations[1].key, "w")
  end)

  it("records undo transitions via undo_change events", function()
    local buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_set_current_buf(buf)
    local prev_ul = vim.api.nvim_get_option_value("undolevels", { buf = buf })
    vim.api.nvim_set_option_value("undolevels", -1, { buf = buf })
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, { "alpha beta" })
    vim.api.nvim_set_option_value("undolevels", prev_ul, { buf = buf })
    vim.api.nvim_win_set_cursor(0, { 1, 0 })

    local observer = input_observer.new()
    observer:start(buf)
    feed("dw")
    feed("u")
    feed("dw")
    feed("u")
    local raw = observer:stop()

    local fallback = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_set_current_buf(fallback)
    vim.api.nvim_buf_delete(buf, { force = true })

    local summary = evidence.analyze(raw, {})
    assert.equal(summary.stats.undo_count, 2)
  end)
end)

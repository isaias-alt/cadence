local runner = ...
local describe = runner.describe
local it = runner.it
local assert = runner.assert

local workspace_mod = require("cadence.interface.neovim.workspace")
local adapter_mod = require("cadence.integration.neovim.adapter")
local exercise_mod = require("cadence.core.exercise")

describe("interface.neovim.workspace dual-pane layout", function()
  it("opens side-by-side floating panes without overlap and restores focus on close", function()
    local orig_win = vim.api.nvim_get_current_win()
    local orig_buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_win_set_buf(orig_win, orig_buf)

    local closed_called = false
    local ws = workspace_mod.new({
      on_close = function()
        closed_called = true
      end,
    })

    assert.truthy(ws:open({
      left_title = "Cadence",
      right_title = "Preview",
    }))
    assert.equal(ws:is_open(), true)
    assert.equal(vim.api.nvim_get_current_win(), ws:left_win())
    assert.truthy(vim.api.nvim_win_is_valid(ws:right_win()))

    local geom = ws:geometry()
    assert.truthy(geom.left.col >= 0)
    assert.truthy(geom.left.col + geom.left.width + 2 < geom.right.col)
    assert.truthy(geom.right.col + geom.right.width + 2 <= vim.o.columns)
    assert.equal(geom.left.height, geom.right.height)

    ws:set_right_content({ "Exercise Title", "Description line" }, {
      { line = 0, hl_group = "Title" },
    }, { title = "Details", footer = "Ready" })

    assert.equal(vim.api.nvim_get_current_win(), ws:left_win())
    assert.deep_equal(
      vim.api.nvim_buf_get_lines(ws:right_buf(), 0, -1, false),
      { "Exercise Title", "Description line" }
    )

    ws:relayout()
    assert.equal(ws:is_open(), true)

    ws:close()
    assert.equal(ws:is_open(), false)
    assert.equal(closed_called, true)
    assert.equal(vim.api.nvim_get_current_win(), orig_win)
    assert.equal(vim.api.nvim_get_current_buf(), orig_buf)
  end)

  it("closes both panes cleanly when one pane is closed with :close", function()
    local orig_win = vim.api.nvim_get_current_win()
    local ws = workspace_mod.new()
    assert.truthy(ws:open())
    local right_win = ws:right_win()

    vim.api.nvim_win_close(ws:left_win(), true)

    assert.equal(ws:is_open(), false)
    assert.equal(vim.api.nvim_win_is_valid(right_win), false)
    assert.equal(vim.api.nvim_get_current_win(), orig_win)
  end)

  it("hosts an isolated exercise buffer inside the left floating pane without touching the background buffer", function()
    local orig_win = vim.api.nvim_get_current_win()
    local orig_buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_buf_set_lines(orig_buf, 0, -1, false, { "background user file" })
    vim.api.nvim_win_set_buf(orig_win, orig_buf)

    local ws = workspace_mod.new()
    assert.truthy(ws:open())

    local ok_ex, ex = exercise_mod.validate({
      id = "float-dw",
      title = "Float dw",
      initial_state = { lines = { "alpha beta" }, cursor = { 1, 0 } },
      target_state = { lines = { "beta" } },
    })
    assert.truthy(ok_ex)

    local adapter = adapter_mod.new()
    adapter.set_target_win(ws:left_win())
    assert.truthy(adapter.prepare_exercise(ex))

    assert.equal(vim.api.nvim_get_current_win(), ws:left_win())
    assert.equal(vim.api.nvim_win_get_buf(orig_win), orig_buf)
    assert.deep_equal(vim.api.nvim_buf_get_lines(adapter.exercise_buf(), 0, -1, false), { "alpha beta" })

    adapter.restore_environment()
    ws:close()

    assert.equal(vim.api.nvim_get_current_win(), orig_win)
    assert.deep_equal(vim.api.nvim_buf_get_lines(orig_buf, 0, -1, false), { "background user file" })
  end)
end)

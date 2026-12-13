local runner = ...
local describe = runner.describe
local it = runner.it
local assert = runner.assert

local cadence = require("cadence")

local function feed(keys)
  local tc = vim.api.nvim_replace_termcodes(keys, true, false, true)
  vim.api.nvim_feedkeys(tc, "mtx", false)
end

describe("Stage 1 Block D isolated tab window exercises E2E", function()
  it("completes <C-w>v, <C-w>l, and <C-w>q in isolated tabpages and restores original tab cleanly", function()
    local orig_tab = vim.api.nvim_get_current_tabpage()
    local orig_win = vim.api.nvim_get_current_win()
    local orig_buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_buf_set_lines(orig_buf, 0, -1, false, { "original user tab buffer" })
    vim.api.nvim_win_set_buf(orig_win, orig_buf)
    local tabs_before = #vim.api.nvim_list_tabpages()
    local wins_before = #vim.api.nvim_tabpage_list_wins(orig_tab)

    cadence.reset()
    assert.truthy(cadence.setup({
      notify = false,
      ui = true,
      persist = false,
      auto_check = true,
      auto_check_debounce_ms = 25,
    }))

    assert.truthy(cadence.open())
    assert.truthy(cadence.start("win-vsplit"))
    assert.not_equal(vim.api.nvim_get_current_tabpage(), orig_tab)

    feed("<C-w>v")
    local done_v = vim.wait(400, function()
      return cadence.hub_mode() == "result"
    end, 10)
    assert.truthy(done_v)
    assert.equal(cadence.last_result().status, "successful")
    assert.equal(vim.api.nvim_get_current_tabpage(), orig_tab)
    assert.equal(#vim.api.nvim_list_tabpages(), tabs_before)

    assert.truthy(cadence.start("win-navigate-right"))
    feed("<C-w>l")
    local done_l = vim.wait(400, function()
      return cadence.hub_mode() == "result"
    end, 10)
    assert.truthy(done_l)
    assert.equal(cadence.last_result().status, "successful")

    assert.truthy(cadence.start("win-close-split"))
    feed("<C-w>q")
    local done_q = vim.wait(400, function()
      return cadence.hub_mode() == "result"
    end, 10)
    assert.truthy(done_q)
    assert.equal(cadence.last_result().status, "successful")

    cadence.close()
    assert.equal(vim.api.nvim_get_current_tabpage(), orig_tab)
    assert.equal(#vim.api.nvim_list_tabpages(), tabs_before)
    assert.equal(#vim.api.nvim_tabpage_list_wins(orig_tab), wins_before)
    assert.equal(vim.api.nvim_win_get_buf(orig_win), orig_buf)
  end)
end)

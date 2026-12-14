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

local function read_banner_text(buf)
  local marks = vim.api.nvim_buf_get_extmarks(buf, ui.banner_namespace(), 0, -1, { details = true })
  if #marks == 0 then
    return "", 0
  end
  local out = {}
  for _, line in ipairs(marks[1][4].virt_lines or {}) do
    table.insert(out, line[1][1])
  end
  return table.concat(out, "\n"), #(marks[1][4].virt_lines or {})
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

    local vsplit_text, vsplit_fill = read_banner_text(vim.api.nvim_get_current_buf())
    assert.truthy(vsplit_fill >= 5)
    assert.equal(vim.fn.winsaveview().topfill, vsplit_fill)
    assert.truthy(vsplit_text:find("Windows: 2", 1, true) ~= nil)
    assert.truthy(vsplit_text:find("<C-w> = Ctrl + w", 1, true) ~= nil)

    feed("<C-w>v")
    local done_v = vim.wait(400, function()
      return cadence.hub_mode() == "result"
    end, 10)
    assert.truthy(done_v)
    assert.equal(cadence.last_result().status, "successful")
    assert.equal(vim.api.nvim_get_current_tabpage(), orig_tab)
    assert.equal(#vim.api.nvim_list_tabpages(), tabs_before)

    assert.truthy(cadence.start("win-navigate-right"))
    for _, tab_win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
      local wbuf = vim.api.nvim_win_get_buf(tab_win)
      local wtext, wfill = read_banner_text(wbuf)
      assert.truthy(wfill >= 5)
      assert.truthy(wtext:find("Active split: right pane", 1, true) ~= nil)
      local wtopfill = vim.api.nvim_win_call(tab_win, function()
        return vim.fn.winsaveview().topfill
      end)
      assert.equal(wtopfill, wfill)
    end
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

local runner = ...
local describe = runner.describe
local it = runner.it
local assert = runner.assert

local cadence = require("cadence")

local function feed(keys)
  local tc = vim.api.nvim_replace_termcodes(keys, true, false, true)
  vim.api.nvim_feedkeys(tc, "mtx", false)
end

describe("isolated tab page exercises E2E", function()
  it("evaluates :tabnew, gt, gt/gT roundtrip, and :tabclose and restores original tabpages and buffers", function()
    cadence.reset()
    cadence.setup({ notify = false, ui = false, persist = false, auto_check = false })

    local orig_tab = vim.api.nvim_get_current_tabpage()
    local orig_win = vim.api.nvim_get_current_win()
    local user_buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_buf_set_lines(user_buf, 0, -1, false, { "user tab buffer" })
    vim.api.nvim_win_set_buf(orig_win, user_buf)
    local tabs_before = #vim.api.nvim_list_tabpages()
    local bufs_before = #vim.api.nvim_list_bufs()

    local cases = {
      { id = "tab-open-new", keys = ":tabnew<CR>" },
      { id = "tab-navigate-gt", keys = "gt" },
      { id = "tab-roundtrip-gt-gT", keys = "gtgT" },
      { id = "tab-close-tabc", keys = ":tabclose<CR>" },
    }

    for _, tc in ipairs(cases) do
      assert.truthy(cadence.start(tc.id), "failed to start " .. tc.id)
      feed(tc.keys)
      local ok, res = cadence.check()
      assert.truthy(ok, "check failed for " .. tc.id)
      assert.equal(res.status, "successful")
      assert.equal(res.evidence_confidence, "high")
      assert.equal(res.score.total, 100)
      assert.equal(#vim.api.nvim_list_tabpages(), tabs_before)
      assert.equal(vim.api.nvim_get_current_tabpage(), orig_tab)
      assert.equal(vim.api.nvim_get_current_win(), orig_win)
      assert.equal(vim.api.nvim_win_get_buf(orig_win), user_buf)
      assert.equal(#vim.api.nvim_list_bufs(), bufs_before)
    end
  end)

  it("suspends Hub, auto-checks tab exercises, and resumes Hub result cleanly", function()
    cadence.reset()
    cadence.setup({
      notify = false,
      ui = true,
      persist = false,
      auto_check = true,
      auto_check_debounce_ms = 25,
    })

    local tabs_before = #vim.api.nvim_list_tabpages()
    assert.truthy(cadence.open())
    assert.equal(cadence.hub_mode(), "menu")

    assert.truthy(cadence.start("tab-navigate-gt"))
    assert.equal(cadence.is_open(), false)
    assert.equal(#vim.api.nvim_list_tabpages(), tabs_before + 2)

    feed("gt")
    local done = vim.wait(400, function()
      return cadence.hub_mode() == "result"
    end, 10)
    assert.truthy(done)
    assert.equal(cadence.last_result().status, "successful")
    assert.equal(#vim.api.nvim_list_tabpages(), tabs_before)

    assert.truthy(cadence.start("tab-open-new"))
    feed(":tabnew<CR>")
    local done2 = vim.wait(400, function()
      return cadence.hub_mode() == "result"
    end, 10)
    assert.truthy(done2)
    assert.equal(cadence.last_result().status, "successful")
    assert.equal(#vim.api.nvim_list_tabpages(), tabs_before)

    cadence.close()
  end)
end)

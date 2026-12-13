local runner = ...
local describe = runner.describe
local it = runner.it
local assert = runner.assert

local cadence = require("cadence")

local function feed(keys)
  local tc = vim.api.nvim_replace_termcodes(keys, true, false, true)
  vim.api.nvim_feedkeys(tc, "mtx", false)
end

describe("Stage 1 Block D Neovim native folds and quickfix E2E", function()
  it("evaluates zc and zo fold exercises and restores fold options cleanly", function()
    cadence.reset()
    cadence.setup({ notify = false, ui = false, persist = false })

    local win = vim.api.nvim_get_current_win()
    local orig_buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_win_set_buf(win, orig_buf)
    vim.api.nvim_set_option_value("foldenable", false, { win = win })
    vim.api.nvim_set_option_value("foldmethod", "manual", { win = win })
    vim.api.nvim_set_option_value("foldlevel", 5, { win = win })

    assert.truthy(cadence.start("native-fold-close-zc"))
    feed("zc")
    local ok_zc, res_zc = cadence.check()
    assert.truthy(ok_zc)
    assert.equal(res_zc.status, "successful")

    assert.equal(vim.api.nvim_get_option_value("foldenable", { win = win }), false)
    assert.equal(vim.api.nvim_get_option_value("foldmethod", { win = win }), "manual")
    assert.equal(vim.api.nvim_get_option_value("foldlevel", { win = win }), 5)

    assert.truthy(cadence.start("native-fold-open-zo"))
    feed("zo")
    local ok_zo, res_zo = cadence.check()
    assert.truthy(ok_zo)
    assert.equal(res_zo.status, "successful")
  end)

  it("evaluates quickfix navigation and restores user quickfix list cleanly", function()
    cadence.reset()
    cadence.setup({ notify = false, ui = false, persist = false })

    local win = vim.api.nvim_get_current_win()
    local orig_buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_buf_set_lines(orig_buf, 0, -1, false, { "user qf target" })
    vim.api.nvim_win_set_buf(win, orig_buf)

    vim.fn.setqflist({}, "r", {
      title = "UserList",
      items = {
        { bufnr = orig_buf, lnum = 1, col = 1, text = "preserve user entry" },
      },
    })

    assert.truthy(cadence.start("native-quickfix-cnext"))
    feed(":cnext<CR>")
    local ok_qf, res_qf = cadence.check()

    local restored_qf = vim.fn.getqflist({ all = 1 })
    assert.truthy(ok_qf)
    assert.equal(res_qf.status, "successful")
    assert.equal(restored_qf.title, "UserList")
    assert.equal(#restored_qf.items, 1)
    assert.equal(restored_qf.items[1].text, "preserve user entry")
  end)
end)

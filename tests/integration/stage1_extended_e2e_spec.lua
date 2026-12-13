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
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, { "user buffer" })
  vim.api.nvim_win_set_buf(win, buf)
  return win, buf
end

describe("Stage 1 document navigation, insert entry, and Ex exercises E2E", function()
  it("completes document navigation exercises (gg, G, })", function()
    cadence.reset()
    cadence.setup({ notify = false, ui = false, persist = false })
    setup_user_buffer()

    assert.truthy(cadence.start("doc-top-gg"))
    feed("gg")
    local ok_gg, res_gg = cadence.check()
    assert.truthy(ok_gg)
    assert.equal(res_gg.status, "successful")

    assert.truthy(cadence.start("doc-bottom-G"))
    feed("G")
    local ok_G, res_G = cadence.check()
    assert.truthy(ok_G)
    assert.equal(res_G.status, "successful")

    assert.truthy(cadence.start("doc-next-paragraph"))
    feed("}")
    local ok_p, res_p = cadence.check()
    assert.truthy(ok_p)
    assert.equal(res_p.status, "successful")
  end)

  it("completes insert entry exercises (A, I, o)", function()
    cadence.reset()
    cadence.setup({ notify = false, ui = false, persist = false })
    setup_user_buffer()

    assert.truthy(cadence.start("insert-append-eol-A"))
    feed("A;<Esc>")
    local ok_A, res_A = cadence.check()
    assert.truthy(ok_A)
    assert.equal(res_A.status, "successful")

    assert.truthy(cadence.start("insert-first-nonblank-I"))
    feed("Ilocal <Esc>")
    local ok_I, res_I = cadence.check()
    assert.truthy(ok_I)
    assert.equal(res_I.status, "successful")

    assert.truthy(cadence.start("insert-open-below-o"))
    feed("osecond<Esc>")
    local ok_o, res_o = cadence.check()
    assert.truthy(ok_o)
    assert.equal(res_o.status, "successful")
  end)

  it("completes Ex command exercises (:sort, :g/DEBUG/d, :1,2join)", function()
    cadence.reset()
    cadence.setup({ notify = false, ui = false, persist = false })
    setup_user_buffer()

    assert.truthy(cadence.start("ex-sort-lines"))
    feed(":sort<CR>")
    local ok_sort, res_sort = cadence.check()
    assert.truthy(ok_sort)
    assert.equal(res_sort.status, "successful")

    assert.truthy(cadence.start("ex-global-delete"))
    feed(":g/DEBUG/d<CR>")
    local ok_g, res_g = cadence.check()
    assert.truthy(ok_g)
    assert.equal(res_g.status, "successful")

    assert.truthy(cadence.start("ex-join-range"))
    feed(":1,2join<CR>")
    local ok_j, res_j = cadence.check()
    assert.truthy(ok_j)
    assert.equal(res_j.status, "successful")
  end)
end)

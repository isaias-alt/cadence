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

describe("Stage 1 curriculum exercises E2E", function()
  it("evaluates count navigation 3j and rejects 3 separate j presses on nav-count-3j", function()
    cadence.reset()
    cadence.setup({ notify = false, ui = false, persist = false })
    setup_user_buffer()

    assert.truthy(cadence.start("nav-count-3j"))
    feed("jjj")
    local ok_jjj, res_jjj = cadence.check()
    assert.truthy(ok_jjj)
    assert.equal(res_jjj.outcome.correct, true)
    assert.equal(res_jjj.status, "partially_successful")

    assert.truthy(cadence.start("nav-count-3j"))
    feed("3j")
    local ok_3j, res_3j = cadence.check()
    assert.truthy(ok_3j)
    assert.equal(res_3j.status, "successful")
  end)

  it("evaluates line navigation, operators, text objects, and combined exercise", function()
    cadence.reset()
    cadence.setup({ notify = false, ui = false, persist = false })
    setup_user_buffer()

    assert.truthy(cadence.start("nav-line-first-nonblank"))
    feed("^")
    local ok_caret, res_caret = cadence.check()
    assert.truthy(ok_caret)
    assert.equal(res_caret.status, "successful")

    assert.truthy(cadence.start("delete-line-dd"))
    feed("dd")
    local ok_dd, res_dd = cadence.check()
    assert.truthy(ok_dd)
    assert.equal(res_dd.status, "successful")

    assert.truthy(cadence.start("delete-inner-quotes"))
    feed('di"')
    local ok_diq, res_diq = cadence.check()
    assert.truthy(ok_diq)
    assert.equal(res_diq.status, "successful")

    assert.truthy(cadence.start("delete-around-parens"))
    feed("da(")
    local ok_dap, res_dap = cadence.check()
    assert.truthy(ok_dap)
    assert.equal(res_dap.status, "successful")

    assert.truthy(cadence.start("nav-word-end-e"))
    feed("e")
    local ok_e, res_e = cadence.check()
    assert.truthy(ok_e)
    assert.equal(res_e.status, "successful")

    assert.truthy(cadence.start("nav-word-backward-b"))
    feed("b")
    local ok_b, res_b = cadence.check()
    assert.truthy(ok_b)
    assert.equal(res_b.status, "successful")

    assert.truthy(cadence.start("nav-line-end"))
    feed("$")
    local ok_end, res_end = cadence.check()
    assert.truthy(ok_end)
    assert.equal(res_end.status, "successful")

    assert.truthy(cadence.start("delete-to-eol"))
    feed("d$")
    local ok_deol, res_deol = cadence.check()
    assert.truthy(ok_deol)
    assert.equal(res_deol.status, "successful")

    assert.truthy(cadence.start("combined-move-and-change"))
    feed("jciwfixed<Esc>")
    local ok_comb, res_comb = cadence.check()
    assert.truthy(ok_comb)
    assert.equal(res_comb.status, "successful")
  end)

  it("advances exercises with :CadenceNext and loads custom exercise files", function()
    cadence.reset()
    local custom_path = vim.fn.tempname() .. ".lua"
    local handle, open_err = io.open(custom_path, "w")
    assert.truthy(handle, open_err)
    handle:write([[
return {
  id = "custom-file-ex",
  title = "Custom from file",
  topic = "custom",
  evaluation_mode = "outcome",
  initial_state = { lines = { "hello world" }, cursor = { 1, 0 } },
  target_state = { lines = { "world" } },
}
]])
    handle:close()

    local ok_setup = cadence.setup({
      notify = false,
      ui = false,
      persist = false,
      exercise_files = { custom_path },
    })
    os.remove(custom_path)

    assert.truthy(ok_setup)
    setup_user_buffer()

    assert.truthy(cadence.start("nav-vertical-j"))
    feed("j")
    assert.truthy(cadence.check())

    feed(":CadenceNext<CR>")
    assert.equal(cadence.status(), "active")
    assert.equal(cadence.current_exercise().id, "nav-count-3j")
    assert.truthy(cadence.cancel())

    assert.truthy(cadence.start("custom-file-ex"))
    feed("dw")
    local ok_custom, res_custom = cadence.check()
    assert.truthy(ok_custom)
    assert.equal(res_custom.status, "successful")
  end)
end)

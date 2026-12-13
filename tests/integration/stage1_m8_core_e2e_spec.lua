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

describe("Stage 1 M8 core motions and commands E2E", function()
  it("evaluates operators, text objects, visual block, undo/redo, jumps, change list, and Ex commands", function()
    cadence.reset()
    cadence.setup({ notify = false, ui = false, persist = false, auto_check = false })
    setup_user_buffer()

    local cases = {
      { id = "uppercase-word-gUiw", keys = "gUiw" },
      { id = "indent-line-gt", keys = ">>" },
      { id = "change-inner-braces", keys = "ci{new<Esc>" },
      { id = "delete-inner-tag", keys = "dit" },
      { id = "delete-inner-paragraph", keys = "dip" },
      { id = "visual-block-delete", keys = "<C-v>2jd" },
      { id = "visual-block-insert", keys = "<C-v>2jI# <Esc>" },
      { id = "undo-and-redo-workflow", keys = "ddu<C-r>" },
      { id = "jump-forward-ctrl-i", keys = "G<C-o><C-i>" },
      { id = "change-list-jump-back", keys = "dwGg;" },
      { id = "ex-normal-append", keys = ":1,3norm! A;<CR>" },
      { id = "ex-move-line", keys = ":1m3<CR>" },
      { id = "ex-copy-line", keys = ":1t2<CR>" },
    }

    for _, tc in ipairs(cases) do
      assert.truthy(cadence.start(tc.id), "failed to start " .. tc.id)
      feed(tc.keys)
      local ok, res = cadence.check()
      assert.truthy(ok, "check failed for " .. tc.id)
      assert.equal(res.status, "successful")
      assert.equal(res.evidence_confidence, "high")
      assert.equal(res.score.total, 100)
    end
  end)

  it("does not prematurely auto-check multi-step workflows that match target mid-sequence", function()
    cadence.reset()
    cadence.setup({
      notify = false,
      ui = false,
      persist = false,
      auto_check = true,
      auto_check_debounce_ms = 25,
    })
    setup_user_buffer()

    assert.truthy(cadence.start("undo-and-redo-workflow"))
    feed("dd")
    vim.wait(70, function()
      return cadence.status() == "finished"
    end, 10)
    assert.equal(cadence.status(), "active")

    feed("u<C-r>")
    local done = vim.wait(400, function()
      return cadence.status() == "finished"
    end, 10)
    assert.truthy(done)
    assert.equal(cadence.last_result().status, "successful")
    assert.equal(cadence.last_result().score.total, 100)

    assert.truthy(cadence.start("jump-forward-ctrl-i"))
    feed("G")
    vim.wait(70, function()
      return cadence.status() == "finished"
    end, 10)
    assert.equal(cadence.status(), "active")

    feed("<C-o><C-i>")
    local done_jump = vim.wait(400, function()
      return cadence.status() == "finished"
    end, 10)
    assert.truthy(done_jump)
    assert.equal(cadence.last_result().status, "successful")
  end)
end)

local runner = ...
local describe = runner.describe
local it = runner.it
local assert = runner.assert

local cadence = require("cadence")

local function feed(keys)
  local tc = vim.api.nvim_replace_termcodes(keys, true, false, true)
  vim.api.nvim_feedkeys(tc, "mtx", false)
end

describe("interface.neovim.picker and :CadencePick", function()
  it("lists exercises with progress badges, filters by topic, and starts selected exercise", function()
    cadence.reset()
    cadence.setup({ notify = false, ui = false, persist = false })

    local buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_set_current_buf(buf)

    assert.truthy(cadence.start("delete-word-dw"))
    feed("dw")
    assert.truthy(cadence.check())

    assert.truthy(cadence.start("delete-line-dd"))
    feed("x")
    assert.truthy(cadence.check())

    local original_select = vim.ui.select
    local captured_labels = {}
    local captured_count = 0

    vim.ui.select = function(items, opts, on_choice)
      captured_count = #items
      captured_labels = {}
      for i, item in ipairs(items) do
        captured_labels[i] = opts.format_item(item)
      end
      on_choice(items[1])
    end

    feed(":CadencePick operators<CR>")
    vim.ui.select = original_select

    assert.equal(captured_count, #cadence.list_exercises({ topic = "operators" }))
    assert.truthy(captured_labels[1]:find("[done]", 1, true) ~= nil)
    assert.truthy(captured_labels[1]:find("delete-word-dw", 1, true) ~= nil)
    assert.truthy(captured_labels[2]:find("[new]", 1, true) ~= nil)
    assert.truthy(captured_labels[3]:find("[tried]", 1, true) ~= nil)
    assert.equal(cadence.status(), "active")
    assert.equal(cadence.current_exercise().id, "delete-word-dw")
    assert.truthy(cadence.cancel())
  end)

  it("handles cancelled picker selection cleanly without starting a session", function()
    cadence.reset()
    cadence.setup({ notify = false, ui = false, persist = false })

    local original_select = vim.ui.select
    vim.ui.select = function(_, _, on_choice)
      on_choice(nil)
    end

    local ok = cadence.pick()
    vim.ui.select = original_select

    assert.truthy(ok)
    assert.equal(cadence.status(), "idle")
  end)
end)

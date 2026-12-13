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

describe("progressive hints and :CadenceCurriculum E2E", function()
  it("reveals hints in banner on :CadenceHint without polluting input evidence", function()
    cadence.reset()
    cadence.setup({ notify = false, ui = true, persist = false })

    local buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_set_current_buf(buf)

    assert.truthy(cadence.start({
      id = "hinted-dw",
      title = "Hinted dw",
      evaluation_mode = "skill",
      hints = { "Use operator d with a word motion.", "Press dw from the start of alpha." },
      initial_state = { lines = { "alpha beta" }, cursor = { 1, 0 } },
      target_state = { lines = { "beta" }, mode = "n" },
      expected_operations = {
        { kind = "operator_motion", operator = "d", motion = "w" },
      },
    }))

    local ex_buf = vim.api.nvim_get_current_buf()
    feed(":CadenceHint<CR>")

    local marks = vim.api.nvim_buf_get_extmarks(ex_buf, ui.banner_namespace(), 0, -1, { details = true })
    local lines = {}
    for _, line in ipairs(marks[1][4].virt_lines) do
      table.insert(lines, line[1][1])
    end
    assert.truthy(table.concat(lines, "\n"):find("Hint 1/2", 1, true) ~= nil)

    feed("dw")
    feed(":CadenceCheck<CR>")
    local res = cadence.last_result()
    assert.equal(res.status, "successful")
    assert.equal(res.evidence_confidence, "high")
    assert.equal(#res.evidence_summary.operations, 1)
  end)

  it("exposes curriculum overview and :CadenceCurriculum command", function()
    cadence.reset()
    cadence.setup({ notify = false, ui = false, persist = false })

    local overview = cadence.curriculum()
    assert.truthy(#overview >= 5)
    assert.equal(vim.fn.exists(":CadenceCurriculum"), 2)
    feed(":CadenceCurriculum<CR>")
  end)
end)

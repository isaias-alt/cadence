local runner = ...
local describe = runner.describe
local it = runner.it
local assert = runner.assert

local cadence = require("cadence")

local function feed(keys)
  local tc = vim.api.nvim_replace_termcodes(keys, true, false, true)
  vim.api.nvim_feedkeys(tc, "mtx", false)
end

describe("adapted evaluation with semantic_mappings", function()
  it("evaluates declared Lua callback mapping as successful and preserves user keymaps", function()
    local prev_leader = vim.g.mapleader
    vim.g.mapleader = " "

    vim.keymap.set("n", "<leader>z", function()
      vim.api.nvim_buf_set_lines(0, 0, -1, false, { "beta gamma" })
    end, { desc = "custom delete word callback" })

    local buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_set_current_buf(buf)

    cadence.reset()
    assert.truthy(cadence.setup({ notify = false, ui = false, persist = false }))
    assert.truthy(cadence.start("delete-word-dw"))
    feed("<leader>z")
    local ok_undeclared, res_undeclared = cadence.check()
    assert.truthy(ok_undeclared)
    assert.equal(res_undeclared.status, "inconclusive")
    assert.equal(res_undeclared.evidence_confidence, "low")

    cadence.reset()
    local ok_setup = cadence.setup({
      notify = false,
      ui = false,
      persist = false,
      semantic_mappings = {
        {
          mode = "n",
          lhs = "<leader>z",
          operation = { kind = "operator_motion", operator = "d", motion = "w" },
        },
      },
    })
    assert.truthy(ok_setup)

    assert.truthy(cadence.start("delete-word-dw"))
    feed("<leader>z")
    local ok_declared, res_declared = cadence.check()

    local preserved = false
    for _, m in ipairs(vim.api.nvim_get_keymap("n")) do
      if m.lhs == " z" and type(m.callback) == "function" then
        preserved = true
      end
    end
    vim.keymap.del("n", "<leader>z")
    vim.g.mapleader = prev_leader

    assert.truthy(preserved)
    assert.truthy(ok_declared)
    assert.equal(res_declared.status, "successful")
    assert.equal(res_declared.evidence_confidence, "high")
    assert.equal(res_declared.score.total, 100)
    assert.equal(res_declared.operation.matched_operations[1].certainty, "declared")
  end)

  it("rejects invalid semantic_mappings during setup", function()
    cadence.reset()
    local ok, err = cadence.setup({
      notify = false,
      ui = false,
      persist = false,
      semantic_mappings = {
        { mode = "n", lhs = "", operation = { kind = "bogus" } },
      },
    })
    assert.falsy(ok)
    assert.truthy(type(err) == "string" and #err > 0)
  end)
end)

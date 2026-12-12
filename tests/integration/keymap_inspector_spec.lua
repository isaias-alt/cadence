local runner = ...
local describe = runner.describe
local it = runner.it
local assert = runner.assert

local keymap_inspector = require("cadence.integration.neovim.keymap_inspector")

describe("integration.neovim.keymap_inspector", function()
  it("reports no conflicts when relevant native keys are unmapped", function()
    local buf = vim.api.nvim_create_buf(false, true)
    local conflicts = keymap_inspector.inspect(buf, {
      { mode = "n", lhs = "w" },
      { mode = "n", lhs = "d" },
    })
    vim.api.nvim_buf_delete(buf, { force = true })

    assert.deep_equal(conflicts, {})
  end)

  it("detects global rhs, expr, and opaque Lua callback mappings without modifying them", function()
    vim.keymap.set("n", ",r", "dw", { remap = false, desc = "rhs map" })
    vim.keymap.set("n", ",e", function()
      return "w"
    end, { expr = true, desc = "expr map" })
    vim.keymap.set("n", ",l", function() end, { desc = "lua map" })

    local buf = vim.api.nvim_create_buf(false, true)
    local conflicts = keymap_inspector.inspect(buf, {
      { mode = "n", lhs = ",r" },
      { mode = "n", lhs = ",e" },
      { mode = "n", lhs = ",l" },
    })
    vim.api.nvim_buf_delete(buf, { force = true })

    local still_exists = false
    for _, m in ipairs(vim.api.nvim_get_keymap("n")) do
      if m.lhs == ",r" and m.rhs == "dw" then
        still_exists = true
      end
    end

    vim.keymap.del("n", ",r")
    vim.keymap.del("n", ",e")
    vim.keymap.del("n", ",l")

    assert.truthy(still_exists)
    assert.equal(#conflicts, 3)
    assert.equal(conflicts[1].kind, "rhs_map")
    assert.equal(conflicts[1].rhs, "dw")
    assert.equal(conflicts[2].kind, "expr_map")
    assert.equal(conflicts[3].kind, "opaque_lua_callback")
  end)

  it("prioritizes buffer-local mappings over global mappings", function()
    local buf = vim.api.nvim_create_buf(false, true)
    vim.keymap.set("n", ",b", "dw", { remap = false })
    vim.keymap.set("n", ",b", function() end, { buffer = buf })

    local conflicts = keymap_inspector.inspect(buf, {
      { mode = "n", lhs = ",b" },
    })

    vim.api.nvim_buf_delete(buf, { force = true })
    vim.keymap.del("n", ",b")

    assert.equal(#conflicts, 1)
    assert.equal(conflicts[1].scope, "buffer")
    assert.equal(conflicts[1].kind, "opaque_lua_callback")
  end)
end)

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

describe("adaptation engine and :CadenceInspect E2E", function()
  it("reports environment options, shadowed keys, and adapted banner hints without mutating mappings", function()
    vim.keymap.set("n", ",d", "dw", { remap = false })
    vim.keymap.set("n", "w", function() end, { desc = "custom opaque w" })

    cadence.reset()
    assert.truthy(cadence.setup({
      notify = false,
      ui = true,
      persist = false,
      semantic_mappings = {
        {
          mode = "n",
          lhs = ",z",
          operation = { kind = "operator_motion", operator = "d", motion = "w" },
        },
      },
    }))

    local env = cadence.inspect_environment()
    assert.truthy(type(env.neovim_version) == "string" and #env.neovim_version > 0)
    assert.equal(env.declared_semantic_count, 1)
    assert.equal(env.undeclared_opaque_count, 1)

    local buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_set_current_buf(buf)

    local ok_start, info = cadence.start("delete-word-dw")
    assert.truthy(ok_start)
    assert.equal(info.adaptation.is_adapted, true)
    assert.equal(#info.adaptation.equivalents, 2)
    assert.equal(#info.adaptation.warnings, 1)

    local ex_buf = vim.api.nvim_get_current_buf()
    local marks = vim.api.nvim_buf_get_extmarks(ex_buf, ui.banner_namespace(), 0, -1, { details = true })
    local banner_text = {}
    for _, line in ipairs(marks[1][4].virt_lines) do
      table.insert(banner_text, line[1][1])
    end
    local joined = table.concat(banner_text, "\n")
    assert.truthy(joined:find(",d", 1, true) ~= nil)
    assert.truthy(joined:find(",z", 1, true) ~= nil)
    assert.truthy(joined:find("semantic_mappings", 1, true) ~= nil)

    assert.truthy(cadence.cancel())
    assert.equal(vim.fn.exists(":CadenceInspect"), 2)
    feed(":CadenceInspect<CR>")

    local w_still_present = false
    for _, m in ipairs(vim.api.nvim_get_keymap("n")) do
      if m.lhs == "w" and type(m.callback) == "function" then
        w_still_present = true
      end
    end

    vim.keymap.del("n", ",d")
    vim.keymap.del("n", "w")

    assert.truthy(w_still_present)
  end)

  it("detects Normal-mode <Tab> mappings shadowing <C-i> in jump-forward-ctrl-i and inspect_environment", function()
    vim.keymap.set("n", "<Tab>", "<Nop>", { desc = "shadow tab" })

    cadence.reset()
    assert.truthy(cadence.setup({ notify = false, ui = true, persist = false, auto_check = false }))

    local env = cadence.inspect_environment()
    local saw_ci_conflict = false
    for _, conflict in ipairs(env.conflicts or {}) do
      if conflict.lhs == "<C-i>" then
        saw_ci_conflict = true
        break
      end
    end

    local ok_start, info = cadence.start("jump-forward-ctrl-i")
    assert.truthy(ok_start)
    local has_warning = false
    for _, w in ipairs(info.adaptation.warnings or {}) do
      if w:find("<C-i>", 1, true) ~= nil then
        has_warning = true
        break
      end
    end

    assert.truthy(cadence.cancel())
    vim.keymap.del("n", "<Tab>")

    assert.truthy(saw_ci_conflict)
    assert.truthy(has_warning)
  end)
end)

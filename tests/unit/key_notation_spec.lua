local runner = ...
local describe = runner.describe
local it = runner.it
local assert = runner.assert

local key_notation = require("cadence.core.key_notation")

describe("core.key_notation", function()
  it("describes modifier and special Vim key tokens", function()
    assert.equal(key_notation.describe_token("<C-w>"), "Ctrl + w")
    assert.equal(key_notation.describe_token("<C-o>"), "Ctrl + o")
    assert.equal(key_notation.describe_token("<C-^>"), "Ctrl + ^ (or Ctrl + 6)")
    assert.equal(key_notation.describe_token("<S-Tab>"), "Shift + Tab")
    assert.equal(key_notation.describe_token("<S-a>"), "Shift + a")
    assert.equal(key_notation.describe_token("<A-j>"), "Alt + j")
    assert.equal(key_notation.describe_token("<M-k>"), "Alt + k")
    assert.equal(key_notation.describe_token("<CR>"), "Enter")
    assert.equal(key_notation.describe_token("<Esc>"), "Escape")
    assert.equal(key_notation.describe_token("<Tab>"), "Tab")
    assert.equal(key_notation.describe_token("<BS>"), "Backspace")
    assert.equal(key_notation.describe_token("<Space>"), "Space")
  end)

  it("ignores non-key angle bracket text such as HTML tags", function()
    assert.equal(key_notation.describe_token("<span>"), nil)
    assert.equal(key_notation.describe_token("</span>"), nil)
    assert.equal(key_notation.describe_token("<foo>"), nil)
  end)

  it("extracts deduplicated notations in order from visible exercise fields and revealed hints only", function()
    local exercise = {
      title = "Visual Block insert with <C-v> and <Esc>",
      description = "Use <C-v>jI# <Esc> on <span> tags and confirm with <CR>.",
      hints = { "Press <C-v> then <S-Tab>." },
    }

    local hidden = key_notation.for_exercise(exercise)
    assert.deep_equal(hidden, {
      { token = "<C-v>", label = "Ctrl + v" },
      { token = "<Esc>", label = "Escape" },
      { token = "<CR>", label = "Enter" },
    })

    local revealed = key_notation.for_exercise(exercise, exercise.hints)
    assert.deep_equal(revealed, {
      { token = "<C-v>", label = "Ctrl + v" },
      { token = "<Esc>", label = "Escape" },
      { token = "<CR>", label = "Enter" },
      { token = "<S-Tab>", label = "Shift + Tab" },
    })
    assert.equal(
      key_notation.format_inline(revealed),
      "<C-v> = Ctrl + v, <Esc> = Escape, <CR> = Enter, <S-Tab> = Shift + Tab"
    )
  end)

  it("handles missing title without dropping description or revealed hints", function()
    local entries = key_notation.for_exercise(
      { description = "Jump back with <C-o>." },
      { "Use <C-i> to go forward." }
    )
    assert.deep_equal(entries, {
      { token = "<C-o>", label = "Ctrl + o" },
      { token = "<C-i>", label = "Ctrl + i" },
    })
  end)

  it("returns reference lines covering Ctrl, Shift, Alt, and special keys", function()
    local ref = table.concat(key_notation.reference_lines(), "\n")
    assert.truthy(ref:find("Ctrl", 1, true) ~= nil)
    assert.truthy(ref:find("Shift", 1, true) ~= nil)
    assert.truthy(ref:find("Enter", 1, true) ~= nil)
    assert.truthy(ref:find("Escape", 1, true) ~= nil)
  end)
end)

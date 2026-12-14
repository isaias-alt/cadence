local runner = ...
local describe = runner.describe
local it = runner.it
local assert = runner.assert

local cli_args = require("cadence.interface.cli.args")

describe("interface.cli.args", function()
  it("defaults to interactive open when no arguments are passed", function()
    local ok, parsed = cli_args.parse({})
    assert.truthy(ok)
    assert.equal(parsed.command, "open")
    assert.equal(parsed.interactive, true)
    assert.equal(parsed.flags.user_config, false)
    assert.equal(parsed.flags.auto_check, true)
    assert.equal(parsed.flags.json, false)
  end)

  it("parses commands, repeatable --exercises, --storage, and flags", function()
    local ok, parsed = cli_args.parse({
      "start",
      "delete-word-dw",
      "--storage",
      "/tmp/prog.json",
      "--exercises=/tmp/a.lua",
      "--exercises",
      "/tmp/b.lua",
      "--user-config",
      "--no-auto-check",
    })
    assert.truthy(ok)
    assert.equal(parsed.command, "start")
    assert.equal(parsed.interactive, true)
    assert.deep_equal(parsed.args, { "delete-word-dw" })
    assert.equal(parsed.flags.storage, "/tmp/prog.json")
    assert.deep_equal(parsed.flags.exercise_files, { "/tmp/a.lua", "/tmp/b.lua" })
    assert.equal(parsed.flags.user_config, true)
    assert.equal(parsed.flags.auto_check, false)
  end)

  it("parses help, version, validate, and reset-progress flags", function()
    local ok1, p1 = cli_args.parse({ "--help" })
    assert.truthy(ok1)
    assert.equal(p1.command, "help")
    assert.equal(p1.interactive, false)

    local ok2, p2 = cli_args.parse({ "-v" })
    assert.truthy(ok2)
    assert.equal(p2.command, "version")

    local ok3, p3 = cli_args.parse({ "validate", "a.lua", "b.lua", "--json" })
    assert.truthy(ok3)
    assert.equal(p3.command, "validate")
    assert.deep_equal(p3.args, { "a.lua", "b.lua" })
    assert.equal(p3.flags.json, true)

    local ok4, p4 = cli_args.parse({ "reset-progress", "-y" })
    assert.truthy(ok4)
    assert.equal(p4.command, "reset-progress")
    assert.equal(p4.flags.yes, true)

    local ok5, p5 = cli_args.parse({ "packs", "--pack", "/tmp/p1", "--pack=/tmp/p2", "--json" })
    assert.truthy(ok5)
    assert.equal(p5.command, "packs")
    assert.equal(p5.interactive, false)
    assert.deep_equal(p5.flags.packs, { "/tmp/p1", "/tmp/p2" })
    assert.equal(p5.flags.json, true)
  end)

  it("rejects unknown commands, unknown options, invalid tabs, and missing values", function()
    local ok1, err1 = cli_args.parse({ "bogus" })
    assert.falsy(ok1)
    assert.truthy(err1:find("unknown command", 1, true) ~= nil)

    local ok2, err2 = cli_args.parse({ "--bogus" })
    assert.falsy(ok2)
    assert.truthy(err2:find("unknown option", 1, true) ~= nil)

    local ok3, err3 = cli_args.parse({ "open", "invalid-tab" })
    assert.falsy(ok3)
    assert.truthy(err3:find("invalid tab", 1, true) ~= nil)

    local ok4, err4 = cli_args.parse({ "validate" })
    assert.falsy(ok4)
    assert.truthy(err4:find("at least one", 1, true) ~= nil)

    local ok5, err5 = cli_args.parse({ "list", "--storage" })
    assert.falsy(ok5)
    assert.truthy(err5:find("requires a value", 1, true) ~= nil)
  end)
end)

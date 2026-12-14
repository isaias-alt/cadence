local runner = ...
local describe = runner.describe
local it = runner.it
local assert = runner.assert

local health_mod = require("cadence.health")
local cadence = require("cadence")

describe("healthcheck and vimdoc helptags", function()
  it("runs cadence healthcheck cleanly with ok checks and zero errors", function()
    cadence.reset()
    cadence.setup({ notify = false, ui = false, persist = false })

    local recorded = { start = {}, ok = {}, warn = {}, error = {}, info = {} }
    local orig_health = vim.health
    vim.health = {
      start = function(msg)
        table.insert(recorded.start, msg)
      end,
      ok = function(msg)
        table.insert(recorded.ok, msg)
      end,
      warn = function(msg)
        table.insert(recorded.warn, msg)
      end,
      error = function(msg)
        table.insert(recorded.error, msg)
      end,
      info = function(msg)
        table.insert(recorded.info, msg)
      end,
    }

    local ok_call, err_call = pcall(health_mod.check)
    vim.health = orig_health
    assert.truthy(ok_call, tostring(err_call))
    assert.equal(#recorded.start, 1)
    assert.equal(recorded.start[1], "cadence")
    assert.equal(#recorded.error, 0)
    assert.truthy(#recorded.ok >= 3)
  end)

  it("generates helptags for doc/cadence.txt cleanly with expected tags", function()
    local tmp_doc = vim.fn.tempname() .. "_doc"
    vim.fn.mkdir(tmp_doc, "p")

    local src = io.open("doc/cadence.txt", "r")
    assert.truthy(src, "doc/cadence.txt missing")
    local content = src:read("*a")
    src:close()

    local dst = io.open(tmp_doc .. "/cadence.txt", "w")
    assert.truthy(dst)
    dst:write(content)
    dst:close()

    local ok_tags, err_tags = pcall(vim.cmd, "helptags " .. vim.fn.fnameescape(tmp_doc))
    assert.truthy(ok_tags, tostring(err_tags))

    local tags_file = io.open(tmp_doc .. "/tags", "r")
    assert.truthy(tags_file, "helptags did not create tags file")
    local tags_text = tags_file:read("*a")
    tags_file:close()

    pcall(vim.fn.delete, tmp_doc, "rf")

    for _, tag in ipairs({
      "cadence.txt",
      "cadence",
      "cadence-keys",
      "cadence-commands",
      "cadence-config",
      "cadence-cli",
      "cadence-packs",
      "cadence-health",
      ":Cadence",
      ":CadenceLoadPack",
      ":CadenceResetProgress",
    }) do
      assert.truthy(tags_text:find(tag .. "\tcadence.txt", 1, true) ~= nil, "missing tag: " .. tag)
    end
  end)
end)

local runner = ...
local describe = runner.describe
local it = runner.it
local assert = runner.assert

local loader = require("cadence.exercises.loader")
local registry_mod = require("cadence.core.registry")

describe("exercises.loader packs", function()
  it("validates pack manifests and rejects path traversal or empty packs", function()
    local ok, norm = loader.validate_pack_manifest({
      id = "my-pack",
      name = "My Pack",
      version = "1.2.0",
      description = "Custom drills",
      author = "tester",
      exercises = { "drills/one.lua" },
    })
    assert.truthy(ok)
    assert.equal(norm.id, "my-pack")
    assert.equal(norm.name, "My Pack")
    assert.equal(norm.version, "1.2.0")

    local ok_trav, errs_trav = loader.validate_pack_manifest({
      id = "bad-pack",
      exercises = { "../escape.lua" },
    })
    assert.falsy(ok_trav)
    assert.truthy(table.concat(errs_trav, ";"):find("safe relative path", 1, true) ~= nil)

    local ok_abs, errs_abs = loader.validate_pack_manifest({
      id = "bad-abs",
      exercises = { "/etc/passwd" },
    })
    assert.falsy(ok_abs)
    assert.truthy(table.concat(errs_abs, ";"):find("safe relative path", 1, true) ~= nil)

    local ok_empty, errs_empty = loader.validate_pack_manifest({
      id = "empty-pack",
    })
    assert.falsy(ok_empty)
    assert.truthy(table.concat(errs_empty, ";"):find("at least one", 1, true) ~= nil)
  end)

  it("loads a manifest pack from disk, sets custom/pack defaults, and filters by pack in registry", function()
    local tmp_dir = os.tmpname()
    os.remove(tmp_dir)
    assert.truthy(os.execute("mkdir -p " .. string.format("%q", tmp_dir .. "/drills")))

    local ex_file = io.open(tmp_dir .. "/drills/one.lua", "w")
    assert.truthy(ex_file)
    ex_file:write([[
return {
  {
    id = "pack-drill-1",
    title = "Pack drill one",
    topic = "pack-drills",
    evaluation_mode = "outcome",
    initial_state = { lines = { "foo bar" }, cursor = { 1, 0 } },
    target_state = { lines = { "bar" }, mode = "n" },
  },
}
]])
    ex_file:close()

    local manifest = io.open(tmp_dir .. "/pack.lua", "w")
    assert.truthy(manifest)
    manifest:write([[
return {
  id = "sample-pack",
  name = "Sample Pack",
  version = "0.2.0",
  description = "Unit test pack",
  exercises = { "drills/one.lua" },
  definitions = {
    {
      id = "pack-drill-2",
      title = "Inline pack drill",
      topic = "pack-drills",
      evaluation_mode = "outcome",
      initial_state = { lines = { "a b" }, cursor = { 1, 0 } },
      target_state = { lines = { "b" }, mode = "n" },
    },
  },
}
]])
    manifest:close()

    local ok, loaded = loader.load_pack(tmp_dir)
    assert.truthy(ok, tostring(loaded))
    assert.equal(loaded.meta.id, "sample-pack")
    assert.equal(loaded.meta.count, 2)
    assert.equal(loaded.meta.has_manifest, true)

    local reg = registry_mod.new()
    local reg_ok, reg_err = reg:register_many(loaded.definitions)
    assert.truthy(reg_ok, tostring(reg_err))

    local filtered = reg:list({ pack = "sample-pack" })
    assert.equal(#filtered, 2)
    assert.equal(filtered[1].stage, "custom")
    assert.equal(filtered[1].pack, "sample-pack")

    os.execute("rm -rf " .. string.format("%q", tmp_dir))
  end)

  it("loads a plain directory pack via list_lua_files and rejects duplicate IDs within a pack", function()
    local tmp_dir = os.tmpname()
    os.remove(tmp_dir)
    assert.truthy(os.execute("mkdir -p " .. string.format("%q", tmp_dir)))

    local f1 = io.open(tmp_dir .. "/a.lua", "w")
    assert.truthy(f1)
    f1:write([[
return {
  id = "dup-id",
  title = "First",
  evaluation_mode = "outcome",
  initial_state = { lines = { "x" }, cursor = { 1, 0 } },
  target_state = { lines = { "y" }, mode = "n" },
}
]])
    f1:close()

    local f2 = io.open(tmp_dir .. "/b.lua", "w")
    assert.truthy(f2)
    f2:write([[
return {
  id = "dup-id",
  title = "Second",
  evaluation_mode = "outcome",
  initial_state = { lines = { "x" }, cursor = { 1, 0 } },
  target_state = { lines = { "y" }, mode = "n" },
}
]])
    f2:close()

    local ok_single, single = loader.load_pack(tmp_dir, {
      list_lua_files = function()
        return { "a.lua" }, nil
      end,
    })
    assert.truthy(ok_single, tostring(single))
    assert.equal(single.meta.has_manifest, false)
    assert.equal(single.meta.count, 1)

    local ok_dup, err_dup = loader.load_pack(tmp_dir, {
      list_lua_files = function()
        return { "a.lua", "b.lua" }, nil
      end,
    })
    assert.falsy(ok_dup)
    assert.truthy(err_dup:find("duplicate exercise id", 1, true) ~= nil)

    local ok_missing, err_missing = loader.load_pack(tmp_dir .. "/pack.lua", {
      list_lua_files = function()
        return { "a.lua" }, nil
      end,
    })
    assert.falsy(ok_missing)
    assert.truthy(err_missing:find("pack manifest not found", 1, true) ~= nil)

    os.execute("rm -rf " .. string.format("%q", tmp_dir))
  end)
end)

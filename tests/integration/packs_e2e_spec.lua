local runner = ...
local describe = runner.describe
local it = runner.it
local assert = runner.assert

local cadence = require("cadence")

local function feed(keys)
  local tc = vim.api.nvim_replace_termcodes(keys, true, false, true)
  vim.api.nvim_feedkeys(tc, "mtx", false)
end

local function run_validator(args, opts)
  opts = opts or {}
  local script = opts.script or "scripts/validate.lua"
  local cmd = { "nvim", "--clean", "-l", script }
  for _, a in ipairs(args) do
    table.insert(cmd, a)
  end
  local result = vim.system(cmd, { text = true, cwd = opts.cwd }):wait()
  return result.code, result.stdout or "", result.stderr or ""
end

local function write_file(path, content)
  local f = io.open(path, "w")
  assert.truthy(f, "failed to open " .. path)
  f:write(content)
  f:close()
end

describe("exercise packs plugin and validator script E2E", function()
  it("loads manifest and plain-directory packs via setup(), :CadenceLoadPack, and :CadencePacks", function()
    local root = vim.fn.tempname() .. "_packs_e2e"
    local manifest_dir = root .. "/manifest-pack"
    local plain_dir = root .. "/plain pack"
    vim.fn.mkdir(manifest_dir .. "/exercises", "p")
    vim.fn.mkdir(plain_dir, "p")

    write_file(
      manifest_dir .. "/exercises/drills.lua",
      [[
return {
  {
    id = "mpack-dw",
    title = "Manifest pack delete word",
    topic = "pack-drills",
    evaluation_mode = "skill",
    initial_state = { lines = { "drop keep" }, cursor = { 1, 0 } },
    target_state = { lines = { "keep" }, mode = "n" },
    expected_operations = {
      { kind = "operator_motion", operator = "d", motion = "w" },
    },
  },
}
]]
    )

    write_file(
      manifest_dir .. "/pack.lua",
      [[
return {
  id = "manifest-pack",
  name = "Manifest Pack",
  version = "1.0.0",
  description = "E2E manifest pack",
  exercises = { "exercises/drills.lua" },
}
]]
    )

    write_file(
      plain_dir .. "/plain_drill.lua",
      [[
return {
  id = "ppack-dd",
  title = "Plain dir delete line",
  topic = "plain-drills",
  evaluation_mode = "skill",
  initial_state = { lines = { "first", "second" }, cursor = { 1, 0 } },
  target_state = { lines = { "second" }, mode = "n" },
  expected_operations = {
    { kind = "operator_motion", operator = "d", motion = "d" },
  },
}
]]
    )

    local ok_test, test_err = pcall(function()
      cadence.reset()
      local ok, err = cadence.setup({
        notify = false,
        ui = false,
        persist = false,
        auto_check = false,
        exercise_packs = { manifest_dir },
      })
      assert.truthy(ok, tostring(err))

      local packs = cadence.packs()
      assert.equal(#packs, 1)
      assert.equal(packs[1].id, "manifest-pack")
      assert.equal(packs[1].count, 1)

      local buf = vim.api.nvim_create_buf(false, true)
      vim.api.nvim_set_current_buf(buf)

      assert.truthy(cadence.start("mpack-dw"))
      feed("dw")
      local chk_ok, res = cadence.check()
      assert.truthy(chk_ok)
      assert.equal(res.status, "successful")
      assert.equal(res.score.total, 100)

      vim.cmd("CadenceLoadPack " .. vim.fn.fnameescape(plain_dir))
      vim.cmd("CadencePacks")
      local packs_after = cadence.packs()
      assert.equal(#packs_after, 2)
      assert.equal(packs_after[2].id, "plain pack")
      assert.equal(packs_after[2].has_manifest, false)

      local ok_bad_setup = cadence.setup({
        notify = false,
        ui = false,
        persist = false,
        exercise_packs = { manifest_dir, root .. "/missing/pack.lua" },
      })
      assert.falsy(ok_bad_setup)
      assert.equal(#cadence.packs(), 2)

      assert.truthy(cadence.start("ppack-dd"))
      feed("dd")
      local chk_ok2, res2 = cadence.check()
      assert.truthy(chk_ok2)
      assert.equal(res2.status, "successful")

      local c_core, out_core = run_validator({})
      assert.equal(c_core, 0)
      assert.truthy(out_core:find("OK   core", 1, true) ~= nil)

      local c_subdir, out_subdir = run_validator({}, { script = "validate.lua", cwd = "scripts" })
      assert.equal(c_subdir, 0)
      assert.truthy(out_subdir:find("OK   core", 1, true) ~= nil)

      local c_val, out_val = run_validator({ manifest_dir, plain_dir })
      assert.equal(c_val, 0)
      assert.truthy(out_val:find("pack manifest-pack, 1 exercises", 1, true) ~= nil)
      assert.truthy(out_val:find("pack plain pack, 1 exercises", 1, true) ~= nil)

      local c_file, out_file = run_validator({ manifest_dir .. "/exercises/drills.lua" })
      assert.equal(c_file, 0)
      assert.truthy(out_file:find("(1 exercises)", 1, true) ~= nil)

      local c_dup, _, err_dup = run_validator({ manifest_dir, manifest_dir .. "/exercises/drills.lua" })
      assert.equal(c_dup, 1)
      assert.truthy(err_dup:find("duplicate", 1, true) ~= nil)

      local invalid_file = root .. "/bad_exercise.lua"
      write_file(invalid_file, "return { id = '' }\n")
      local c_bad, _, err_bad = run_validator({ invalid_file })
      assert.equal(c_bad, 1)
      assert.truthy(err_bad:find("FAIL", 1, true) ~= nil)

      local missing_id_file = root .. "/missing_id.lua"
      write_file(missing_id_file, "return { title = 'Missing ID' }\n")
      local c_missing, _, err_missing = run_validator({ missing_id_file })
      assert.equal(c_missing, 1)
      assert.truthy(err_missing:find("FAIL", 1, true) ~= nil)

      local empty_file = root .. "/empty.lua"
      write_file(empty_file, "return {}\n")
      local c_empty, _, err_empty = run_validator({ empty_file })
      assert.equal(c_empty, 1)
      assert.truthy(err_empty:find("FAIL", 1, true) ~= nil)

      cadence.reset()
    end)

    pcall(vim.fn.delete, root, "rf")
    assert.truthy(ok_test, tostring(test_err))
  end)
end)

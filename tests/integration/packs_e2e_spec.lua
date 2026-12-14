local runner = ...
local describe = runner.describe
local it = runner.it
local assert = runner.assert

local cadence = require("cadence")
local interactive = require("cadence.interface.cli.interactive")

local function feed(keys)
  local tc = vim.api.nvim_replace_termcodes(keys, true, false, true)
  vim.api.nvim_feedkeys(tc, "mtx", false)
end

local function run_cli(args)
  local cmd = { "./bin/cadence" }
  for _, a in ipairs(args) do
    table.insert(cmd, a)
  end
  local result = vim.system(cmd, { text = true }):wait()
  return result.code, result.stdout or "", result.stderr or ""
end

local function write_file(path, content)
  local f = io.open(path, "w")
  assert.truthy(f, "failed to open " .. path)
  f:write(content)
  f:close()
end

describe("exercise packs plugin and CLI E2E", function()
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

      local c_packs, out_packs = run_cli({ "packs", "--pack", manifest_dir, "--pack", plain_dir, "--json" })
      assert.equal(c_packs, 0)
      local dec_packs = vim.json.decode(out_packs)
      assert.equal(dec_packs.count, 2)

      local c_val, out_val = run_cli({ "validate", manifest_dir, plain_dir, "--json" })
      assert.equal(c_val, 0)
      local dec_val = vim.json.decode(out_val)
      assert.equal(dec_val.valid, true)
      assert.equal(#dec_val.files, 2)
      assert.equal(dec_val.files[1].kind, "pack")
      assert.equal(dec_val.files[2].kind, "pack")

      local c_list, out_list = run_cli({ "list", "pack-drills", "--pack", manifest_dir, "--json" })
      assert.equal(c_list, 0)
      local dec_list = vim.json.decode(out_list)
      assert.equal(dec_list.count, 1)
      assert.equal(dec_list.exercises[1].id, "mpack-dw")

      local tmp_storage = root .. "/progress.json"
      local boot_ok, boot_err = interactive.boot({
        exit_on_close = false,
        plan = {
          action = "start",
          target = "mpack-dw",
          auto_check = false,
          storage = tmp_storage,
          exercise_files = {},
          packs = { manifest_dir },
        },
      })
      assert.truthy(boot_ok, tostring(boot_err))
      feed("dw")
      local chk_ok3, res3 = cadence.check()
      assert.truthy(chk_ok3)
      assert.equal(res3.status, "successful")
      cadence.close()
      cadence.reset()
    end)

    pcall(vim.fn.delete, root, "rf")
    assert.truthy(ok_test, tostring(test_err))
  end)
end)

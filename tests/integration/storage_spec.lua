local runner = ...
local describe = runner.describe
local it = runner.it
local assert = runner.assert

local json_store = require("cadence.infrastructure.storage.json_store")
local cadence = require("cadence")

local function feed(keys)
  local tc = vim.api.nvim_replace_termcodes(keys, true, false, true)
  vim.api.nvim_feedkeys(tc, "mtx", false)
end

describe("infrastructure.storage.json_store and progress persistence", function()
  it("saves, loads, and detects corrupt JSON files safely", function()
    local dir = vim.fn.tempname()
    local path = dir .. "/nested/progress.json"
    local store = json_store.new({ path = path })

    local missing_data, missing_err = store.load()
    assert.equal(missing_data, nil)
    assert.equal(missing_err, nil)

    local ok_save, save_err = store.save({
      schema_version = 1,
      attempts = {
        { attempt_id = 1, exercise_id = "delete-word-dw", status = "successful" },
      },
    })
    assert.truthy(ok_save, save_err)

    local loaded, load_err = store.load()
    assert.equal(load_err, nil)
    assert.equal(loaded.schema_version, 1)
    assert.equal(#loaded.attempts, 1)
    assert.equal(loaded.attempts[1].exercise_id, "delete-word-dw")

    local handle = io.open(path, "w")
    assert.truthy(handle)
    handle:write("{not valid json")
    handle:close()

    local corrupt_data, corrupt_err = store.load()
    assert.equal(corrupt_data, nil)
    assert.truthy(corrupt_err ~= nil)

    vim.fn.delete(dir, "rf")
  end)

  it("persists attempts across cadence restarts and exposes progress summary", function()
    local dir = vim.fn.tempname()
    local path = dir .. "/progress.json"

    cadence.reset()
    assert.truthy(cadence.setup({
      notify = false,
      ui = false,
      persist = true,
      storage_path = path,
    }))

    local buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_set_current_buf(buf)

    assert.truthy(cadence.start("delete-word-dw"))
    feed("dw")
    local ok_check, res = cadence.check()
    assert.truthy(ok_check)
    assert.equal(res.status, "successful")

    cadence.reset()
    assert.truthy(cadence.setup({
      notify = false,
      ui = false,
      persist = true,
      storage_path = path,
    }))

    local summary = cadence.progress()
    assert.equal(summary.total_attempts, 1)
    assert.equal(summary.exercises_attempted, 1)
    assert.equal(summary.exercises_completed, 1)
    assert.equal(#cadence.attempts("delete-word-dw"), 1)
    assert.equal(vim.fn.exists(":CadenceProgress"), 2)

    feed(":CadenceProgress<CR>")

    local orig_select = vim.ui.select
    vim.ui.select = function(items, _, on_choice)
      on_choice(items[1])
    end
    feed(":CadenceResetProgress<CR>")
    vim.ui.select = orig_select
    assert.equal(cadence.progress().total_attempts, 1)

    feed(":CadenceResetProgress!<CR>")
    assert.equal(cadence.progress().total_attempts, 0)

    cadence.reset()
    assert.truthy(cadence.setup({
      notify = false,
      ui = false,
      persist = true,
      storage_path = path,
    }))
    assert.equal(cadence.progress().total_attempts, 0)

    vim.fn.delete(dir, "rf")
  end)
end)

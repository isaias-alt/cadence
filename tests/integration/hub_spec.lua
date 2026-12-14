local runner = ...
local describe = runner.describe
local it = runner.it
local assert = runner.assert

local cadence = require("cadence")

local function feed(keys)
  local tc = vim.api.nvim_replace_termcodes(keys, true, false, true)
  vim.api.nvim_feedkeys(tc, "mtx", false)
end

describe("interface.neovim.hub (:Cadence dual-pane studio)", function()
  it("opens menu with live preview, switches tabs, practices, shows result, and supports n/r/m/q", function()
    local orig_win = vim.api.nvim_get_current_win()
    local orig_buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_buf_set_lines(orig_buf, 0, -1, false, { "user code stays intact" })
    vim.api.nvim_win_set_buf(orig_win, orig_buf)

    local global_maps_before = #vim.api.nvim_get_keymap("n")
    cadence.reset()
    assert.truthy(cadence.setup({
      notify = false,
      ui = true,
      persist = false,
      auto_check = false,
    }))

    feed(":Cadence<CR>")
    assert.equal(cadence.is_open(), true)
    assert.equal(cadence.hub_mode(), "menu")
    assert.equal(#vim.api.nvim_get_keymap("n"), global_maps_before)

    local hub_ws = cadence.workspace()
    assert.equal(vim.api.nvim_get_option_value("number", { win = hub_ws:left_win() }), true)
    assert.equal(vim.api.nvim_get_option_value("relativenumber", { win = hub_ws:left_win() }), true)
    assert.equal(vim.api.nvim_get_option_value("relativenumber", { win = hub_ws:right_win() }), false)
    local initial_preview = table.concat(vim.api.nvim_buf_get_lines(hub_ws:right_buf(), 0, -1, false), "\n")
    assert.truthy(initial_preview:find("nav-vertical-j", 1, true) ~= nil)

    feed("j")
    vim.api.nvim_exec_autocmds("CursorMoved", { buffer = vim.api.nvim_get_current_buf() })
    local next_preview = table.concat(vim.api.nvim_buf_get_lines(hub_ws:right_buf(), 0, -1, false), "\n")
    assert.truthy(next_preview:find("nav-count-3j", 1, true) ~= nil)

    feed("2")
    local curr_lines = table.concat(vim.api.nvim_buf_get_lines(vim.api.nvim_get_current_buf(), 0, -1, false), "\n")
    assert.truthy(curr_lines:find("basic-navigation", 1, true) ~= nil)

    feed("3")
    local prog_lines = table.concat(vim.api.nvim_buf_get_lines(vim.api.nvim_get_current_buf(), 0, -1, false), "\n")
    assert.truthy(prog_lines:find("Progress", 1, true) ~= nil)

    feed("4")
    local env_lines = table.concat(vim.api.nvim_buf_get_lines(vim.api.nvim_get_current_buf(), 0, -1, false), "\n")
    assert.truthy(env_lines:find("Neovim", 1, true) ~= nil)
    local env_right = table.concat(vim.api.nvim_buf_get_lines(hub_ws:right_buf(), 0, -1, false), "\n")
    assert.truthy(env_right:find("KEY NOTATION", 1, true) ~= nil)
    assert.truthy(env_right:find("Ctrl + key", 1, true) ~= nil)
    assert.truthy(env_right:find("Shift + key", 1, true) ~= nil)

    feed("1")
    local restored_preview = table.concat(vim.api.nvim_buf_get_lines(hub_ws:right_buf(), 0, -1, false), "\n")
    assert.truthy(restored_preview:find("nav-count-3j", 1, true) ~= nil)
    feed("k")
    vim.api.nvim_exec_autocmds("CursorMoved", { buffer = vim.api.nvim_get_current_buf() })
    feed("<CR>")
    assert.equal(cadence.hub_mode(), "practice")
    assert.equal(cadence.status(), "active")
    assert.equal(cadence.current_exercise().id, "nav-vertical-j")
    assert.equal(vim.api.nvim_get_current_win(), hub_ws:left_win())
    assert.equal(vim.api.nvim_get_option_value("number", { win = hub_ws:left_win() }), true)
    assert.equal(vim.api.nvim_get_option_value("relativenumber", { win = hub_ws:left_win() }), true)
    assert.equal(vim.api.nvim_win_get_buf(orig_win), orig_buf)

    local brief = table.concat(vim.api.nvim_buf_get_lines(hub_ws:right_buf(), 0, -1, false), "\n")
    assert.truthy(brief:find("OBJECTIVE", 1, true) ~= nil)

    feed("j")
    feed(":CadenceCheck<CR>")
    assert.equal(cadence.hub_mode(), "result")
    assert.equal(cadence.last_result().status, "successful")

    local result_pane = table.concat(vim.api.nvim_buf_get_lines(hub_ws:right_buf(), 0, -1, false), "\n")
    assert.truthy(result_pane:find("SUCCESSFUL", 1, true) ~= nil)
    assert.truthy(result_pane:find("100/100", 1, true) ~= nil)

    feed("r")
    assert.equal(cadence.hub_mode(), "practice")
    assert.equal(cadence.current_exercise().id, "nav-vertical-j")

    feed("j")
    feed(":CadenceCheck<CR>")
    assert.equal(cadence.hub_mode(), "result")

    feed("n")
    assert.equal(cadence.hub_mode(), "practice")
    assert.equal(cadence.current_exercise().id, "nav-count-3j")

    feed(":CadenceCancel<CR>")
    assert.equal(cadence.hub_mode(), "menu")
    assert.equal(cadence.status(), "cancelled")

    local menu_after = table.concat(vim.api.nvim_buf_get_lines(vim.api.nvim_get_current_buf(), 0, -1, false), "\n")
    assert.truthy(menu_after:find("[x]", 1, true) ~= nil)

    feed("q")
    assert.equal(cadence.is_open(), false)
    assert.equal(vim.api.nvim_get_current_win(), orig_win)
    assert.equal(vim.api.nvim_get_current_buf(), orig_buf)
    assert.deep_equal(vim.api.nvim_buf_get_lines(orig_buf, 0, -1, false), { "user code stays intact" })
    assert.equal(#vim.api.nvim_get_keymap("n"), global_maps_before)
  end)

  it("auto-completes inside the hub and cleans up active session if closed mid-exercise", function()
    cadence.reset()
    assert.truthy(cadence.setup({
      notify = false,
      ui = true,
      persist = false,
      auto_check = true,
      auto_check_debounce_ms = 30,
    }))

    assert.truthy(cadence.open())
    feed("<CR>")
    assert.equal(cadence.hub_mode(), "practice")
    feed("j")
    vim.api.nvim_exec_autocmds("CursorMoved", { buffer = vim.api.nvim_get_current_buf() })

    local done = vim.wait(500, function()
      return cadence.hub_mode() == "result"
    end, 10)
    assert.truthy(done)
    assert.equal(cadence.last_result().status, "successful")

    feed("n")
    assert.equal(cadence.hub_mode(), "practice")
    assert.equal(cadence.status(), "active")

    cadence.close()
    assert.equal(cadence.is_open(), false)
    assert.equal(cadence.status(), "cancelled")
  end)

  it("updates right brief live on :CadenceHint and supports quickfix inside floating workspace", function()
    cadence.reset()
    assert.truthy(cadence.setup({
      notify = false,
      ui = true,
      persist = false,
      auto_check = false,
    }))

    assert.truthy(cadence.open())
    assert.truthy(cadence.start("native-quickfix-cnext"))
    assert.equal(cadence.hub_mode(), "practice")

    feed(":CadenceHint<CR>")
    local brief = table.concat(vim.api.nvim_buf_get_lines(cadence.workspace():right_buf(), 0, -1, false), "\n")
    assert.truthy(brief:find("1/1:", 1, true) ~= nil)

    feed(":cnext<CR>")
    feed(":CadenceCheck<CR>")
    assert.equal(cadence.hub_mode(), "result")
    assert.equal(cadence.last_result().status, "successful")

    feed("m")
    assert.equal(cadence.hub_mode(), "menu")
    feed("3")
    local orig_select = vim.ui.select
    vim.ui.select = function(items, _, on_choice)
      on_choice(items[2])
    end
    feed("X")
    vim.ui.select = orig_select
    assert.equal(cadence.progress().total_attempts, 0)

    feed("1")
    local menu_reset = table.concat(vim.api.nvim_buf_get_lines(vim.api.nvim_get_current_buf(), 0, -1, false), "\n")
    assert.equal(menu_reset:find("[x]", 1, true), nil)

    assert.truthy(cadence.start("jump-back-ctrl-o"))
    local ctrl_brief = table.concat(vim.api.nvim_buf_get_lines(cadence.workspace():right_buf(), 0, -1, false), "\n")
    assert.truthy(ctrl_brief:find("KEYS", 1, true) ~= nil)
    assert.truthy(ctrl_brief:find("<C-o> = Ctrl + o", 1, true) ~= nil)
    assert.truthy(cadence.cancel())

    cadence.close()
  end)
end)

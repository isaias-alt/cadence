local runner = ...
local describe = runner.describe
local it = runner.it
local assert = runner.assert

local function create_probe_session(lines, cursor)
  local buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_set_option_value("buftype", "nofile", { buf = buf })
  vim.api.nvim_set_option_value("bufhidden", "wipe", { buf = buf })
  vim.api.nvim_set_option_value("swapfile", false, { buf = buf })
  vim.api.nvim_set_current_buf(buf)

  local prev_ul = vim.api.nvim_get_option_value("undolevels", { buf = buf })
  vim.api.nvim_set_option_value("undolevels", -1, { buf = buf })
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.api.nvim_set_option_value("undolevels", prev_ul, { buf = buf })
  vim.api.nvim_win_set_cursor(0, cursor or { 1, 0 })

  local events = {}
  local active = true
  local ns = vim.api.nvim_create_namespace("cadence_probe_spec")
  local aug = vim.api.nvim_create_augroup("cadence_probe_spec_aug", { clear = true })

  local function record(kind, data)
    if not active then
      return
    end
    table.insert(events, { kind = kind, data = data })
  end

  vim.on_key(function(key, typed)
    if not active or vim.api.nvim_get_current_buf() ~= buf then
      return
    end
    record("on_key", {
      key = vim.fn.keytrans(key or ""),
      typed = typed ~= nil and vim.fn.keytrans(typed) or nil,
      typed_empty = typed == "",
      mode = vim.api.nvim_get_mode().mode,
      rec = vim.fn.reg_recording(),
      exec = vim.fn.reg_executing(),
    })
  end, ns)

  vim.api.nvim_create_autocmd("ModeChanged", {
    group = aug,
    callback = function(ev)
      if vim.api.nvim_get_current_buf() ~= buf then
        return
      end
      record("ModeChanged", { match = ev.match, operator = vim.v.operator })
    end,
  })

  vim.api.nvim_create_autocmd("TextYankPost", {
    group = aug,
    callback = function()
      if vim.api.nvim_get_current_buf() ~= buf then
        return
      end
      local ev = vim.v.event
      record("TextYankPost", {
        operator = ev.operator,
        regname = ev.regname,
        regtype = ev.regtype,
        visual = ev.visual,
        inclusive = ev.inclusive,
      })
    end,
  })

  vim.api.nvim_create_autocmd("CmdlineLeave", {
    group = aug,
    callback = function()
      record("CmdlineLeave", {
        cmdtype = vim.fn.getcmdtype(),
        cmdline = vim.fn.getcmdline(),
        abort = vim.v.event.abort,
      })
    end,
  })

  vim.api.nvim_buf_attach(buf, false, {
    on_bytes = function(_, _, tick, sr, sc, _, oer, oec, _, ner, nec, _)
      if not active then
        return true
      end
      record("on_bytes", {
        tick = tick,
        start = { sr, sc },
        old_end = { oer, oec },
        new_end = { ner, nec },
      })
    end,
  })

  local function feed(keys, flags)
    local tc = vim.api.nvim_replace_termcodes(keys, true, false, true)
    vim.api.nvim_feedkeys(tc, flags or "mtx", false)
  end

  local function clear_events()
    events = {}
  end

  local function stop()
    active = false
    vim.on_key(nil, ns)
    pcall(vim.api.nvim_del_augroup_by_id, aug)
    if vim.api.nvim_buf_is_valid(buf) then
      local fallback = vim.api.nvim_create_buf(false, true)
      vim.api.nvim_set_current_buf(fallback)
      pcall(vim.api.nvim_buf_delete, buf, { force = true })
    end
  end

  local function filter(kind)
    local out = {}
    for _, ev in ipairs(events) do
      if ev.kind == kind then
        table.insert(out, ev.data)
      end
    end
    return out
  end

  return {
    buf = buf,
    feed = feed,
    clear_events = clear_events,
    stop = stop,
    events = function()
      return events
    end,
    filter = filter,
  }
end

describe("Neovim 0.12 observation probe", function()
  it("runs on Neovim 0.12 or newer", function()
    assert.equal(vim.fn.has("nvim-0.12"), 1)
  end)

  it("captures native dw with key, typed, ModeChanged, TextYankPost, and on_bytes", function()
    local probe = create_probe_session({ "alpha beta gamma" }, { 1, 0 })
    probe.feed("dw")

    local keys = probe.filter("on_key")
    local modes = probe.filter("ModeChanged")
    local yanks = probe.filter("TextYankPost")
    local bytes = probe.filter("on_bytes")
    local lines = vim.api.nvim_buf_get_lines(probe.buf, 0, -1, false)
    probe.stop()

    assert.deep_equal(lines, { "beta gamma" })
    assert.equal(keys[1].key, "d")
    assert.equal(keys[1].typed, "d")
    assert.equal(keys[2].key, "w")
    assert.equal(keys[2].typed, "w")
    assert.equal(modes[1].match, "n:no")
    assert.equal(modes[1].operator, "d")
    assert.equal(modes[2].match, "no:n")
    assert.equal(#yanks, 1)
    assert.equal(yanks[1].operator, "d")
    assert.equal(#bytes, 1)
  end)

  it("captures ciw across operator-pending and insert modes", function()
    local probe = create_probe_session({ "alpha beta gamma" }, { 1, 6 })
    probe.feed("ciwdelta<Esc>")

    local modes = probe.filter("ModeChanged")
    local yanks = probe.filter("TextYankPost")
    local lines = vim.api.nvim_buf_get_lines(probe.buf, 0, -1, false)
    probe.stop()

    assert.deep_equal(lines, { "alpha delta gamma" })
    assert.equal(modes[1].match, "n:no")
    assert.equal(modes[1].operator, "c")
    assert.equal(modes[2].match, "no:i")
    assert.equal(modes[3].match, "i:n")
    assert.equal(yanks[1].operator, "c")
  end)

  it("captures visual operator viwd with visual flag on TextYankPost", function()
    local probe = create_probe_session({ "alpha beta gamma" }, { 1, 6 })
    probe.feed("viwd")

    local modes = probe.filter("ModeChanged")
    local yanks = probe.filter("TextYankPost")
    local lines = vim.api.nvim_buf_get_lines(probe.buf, 0, -1, false)
    probe.stop()

    assert.deep_equal(lines, { "alpha  gamma" })
    assert.equal(modes[1].match, "n:v")
    assert.equal(modes[2].match, "v:n")
    assert.equal(yanks[1].visual, true)
    assert.equal(yanks[1].operator, "d")
  end)

  it("distinguishes RHS and expr mappings via typed vs expanded key", function()
    vim.keymap.set("n", ",d", "dw", { remap = false })
    vim.keymap.set("n", ",e", function()
      return "dw"
    end, { expr = true })

    local probe = create_probe_session({ "alpha beta gamma" }, { 1, 0 })
    probe.feed(",d")
    local rhs_keys = probe.filter("on_key")
    probe.stop()

    local expr_probe = create_probe_session({ "alpha beta gamma" }, { 1, 0 })
    expr_probe.feed(",e")
    local expr_keys = expr_probe.filter("on_key")
    expr_probe.stop()

    vim.keymap.del("n", ",d")
    vim.keymap.del("n", ",e")

    assert.equal(rhs_keys[1].key, "d")
    assert.equal(rhs_keys[1].typed, ",d")
    assert.equal(rhs_keys[2].key, "w")
    assert.equal(rhs_keys[2].typed_empty, true)

    assert.equal(expr_keys[1].key, "d")
    assert.equal(expr_keys[1].typed, ",e")
    assert.equal(expr_keys[2].key, "w")
    assert.equal(expr_keys[2].typed_empty, true)
  end)

  it("confirms Lua callback mappings are opaque in on_key and nvim_get_keymap", function()
    local target_buf = nil
    vim.keymap.set("n", ",x", function()
      vim.api.nvim_buf_set_lines(target_buf, 0, 1, false, { "lua_replaced" })
    end)

    local probe = create_probe_session({ "alpha beta gamma" }, { 1, 0 })
    target_buf = probe.buf
    probe.feed(",x")

    local keys = probe.filter("on_key")
    local yanks = probe.filter("TextYankPost")
    local bytes = probe.filter("on_bytes")
    local map_entry = nil
    for _, m in ipairs(vim.api.nvim_get_keymap("n")) do
      if m.lhs == ",x" then
        map_entry = m
      end
    end
    probe.stop()
    vim.keymap.del("n", ",x")

    assert.equal(#keys, 1)
    assert.equal(keys[1].typed, ",x")
    assert.not_equal(keys[1].key, ",x")
    assert.equal(#yanks, 0)
    assert.equal(#bytes, 1)
    assert.truthy(map_entry ~= nil)
    assert.equal(map_entry.rhs, nil)
    assert.equal(type(map_entry.callback), "function")
  end)

  it("distinguishes dot-repeat from macro execution using reg_executing", function()
    local dot_probe = create_probe_session({ "one two three" }, { 1, 0 })
    dot_probe.feed("dw")
    dot_probe.clear_events()
    dot_probe.feed(".")
    local dot_keys = dot_probe.filter("on_key")
    dot_probe.stop()

    local macro_probe = create_probe_session({ "one two three" }, { 1, 0 })
    macro_probe.feed("qadwq")
    macro_probe.clear_events()
    macro_probe.feed("@a")
    local macro_keys = macro_probe.filter("on_key")
    macro_probe.stop()

    assert.equal(dot_keys[1].typed, ".")
    assert.equal(dot_keys[2].key, "d")
    assert.equal(dot_keys[2].typed_empty, true)
    assert.equal(dot_keys[2].exec, "")

    assert.equal(macro_keys[1].typed, "@")
    assert.equal(macro_keys[2].typed, "a")
    assert.equal(macro_keys[3].key, "d")
    assert.equal(macro_keys[3].typed_empty, true)
    assert.equal(macro_keys[3].exec, "a")
  end)

  it("confirms black-hole delete skips TextYankPost while emitting ModeChanged and on_bytes", function()
    local probe = create_probe_session({ "alpha beta gamma" }, { 1, 0 })
    probe.feed('"_dw')

    local modes = probe.filter("ModeChanged")
    local yanks = probe.filter("TextYankPost")
    local bytes = probe.filter("on_bytes")
    probe.stop()

    assert.equal(#yanks, 0)
    assert.equal(modes[1].match, "n:no")
    assert.equal(modes[1].operator, "d")
    assert.equal(#bytes, 1)
  end)

  it("captures Ex command text via CmdlineLeave and preserves stale vim.v.operator outside no mode", function()
    local probe = create_probe_session({ "alpha beta gamma" }, { 1, 0 })
    probe.feed("dw")
    probe.clear_events()
    probe.feed(":s/beta/BETA/<CR>")

    local cmdlines = probe.filter("CmdlineLeave")
    local modes = probe.filter("ModeChanged")
    local lines = vim.api.nvim_buf_get_lines(probe.buf, 0, -1, false)
    probe.stop()

    assert.deep_equal(lines, { "BETA gamma" })
    assert.equal(cmdlines[1].cmdtype, ":")
    assert.equal(cmdlines[1].cmdline, "s/beta/BETA/")
    assert.equal(cmdlines[1].abort, false)
    assert.equal(modes[1].match, "n:c")
    assert.equal(modes[1].operator, "d")
  end)

  it("detects direct API mutations without on_key and undo via undotree seq_cur", function()
    local probe = create_probe_session({ "alpha beta" }, { 1, 0 })
    vim.api.nvim_buf_set_lines(probe.buf, 0, 1, false, { "api_mutated" })
    local api_keys = probe.filter("on_key")
    local api_bytes = probe.filter("on_bytes")
    probe.stop()

    assert.equal(#api_keys, 0)
    assert.equal(#api_bytes, 1)

    local undo_probe = create_probe_session({ "alpha beta" }, { 1, 0 })
    undo_probe.feed("dw")
    local before_undo = vim.fn.undotree().seq_cur
    undo_probe.feed("u")
    local after_undo = vim.fn.undotree().seq_cur
    undo_probe.stop()

    assert.truthy(before_undo > after_undo)
  end)
end)

local version = require("cadence.integration.neovim.version")
local adapter_mod = require("cadence.integration.neovim.adapter")
local keymap_inspector = require("cadence.integration.neovim.keymap_inspector")
local env_inspector = require("cadence.integration.neovim.env_inspector")
local auto_check_mod = require("cadence.integration.neovim.auto_check")
local session_mod = require("cadence.core.session")
local registry_mod = require("cadence.core.registry")
local progress_mod = require("cadence.core.progress")
local curriculum_mod = require("cadence.core.curriculum")
local configuration = require("cadence.core.configuration")
local adaptation_mod = require("cadence.core.adaptation")
local evaluator_mod = require("cadence.evaluation.evaluator")
local exercise_loader = require("cadence.exercises.loader")
local json_store = require("cadence.infrastructure.storage.json_store")
local commands = require("cadence.interface.neovim.commands")
local ui = require("cadence.interface.neovim.ui")
local picker = require("cadence.interface.neovim.picker")
local hub_mod = require("cadence.interface.neovim.hub")

local M = {}

local initialized = false
local notify_enabled = true
local ui_enabled = true
local layout_mode = "current_window"
local auto_check_enabled = true
local auto_check_debounce_ms = 200
local configured_keymaps = {}
local on_result_callback = nil
local on_hub_close_callback = nil
local adapter = nil
local session = nil
local registry = nil
local progress = nil
local curriculum = nil
local auto_watcher = nil
local hub = nil
local resume_hub_after_tab = false
local configured_semantic_mappings = {}
local configured_pack_paths = {}
local loaded_packs = {}

local function record_pack_meta_into(list, meta)
  for i, existing in ipairs(list) do
    if existing.id == meta.id then
      list[i] = meta
      return
    end
  end
  table.insert(list, meta)
end

local function record_pack_meta(meta)
  record_pack_meta_into(loaded_packs, meta)
end

local function build_ignore_keymap_set(keymaps)
  local set = {}
  if type(keymaps) ~= "table" then
    return set
  end
  for _, lhs in pairs(keymaps) do
    if type(lhs) == "string" and lhs ~= "" then
      set[keymap_inspector.normalize_lhs(lhs)] = true
    end
  end
  return set
end

local function apply_exercise_keymaps(buf)
  if not buf or not vim.api.nvim_buf_is_valid(buf) then
    return
  end
  local actions = {
    check = function()
      M.check()
    end,
    retry = function()
      M.retry()
    end,
    hint = function()
      M.hint()
    end,
    cancel = function()
      M.cancel()
    end,
  }
  for name, lhs in pairs(configured_keymaps) do
    local handler = actions[name]
    if handler and type(lhs) == "string" and lhs ~= "" then
      vim.keymap.set("n", lhs, handler, {
        buffer = buf,
        silent = true,
        desc = "Cadence " .. name,
      })
    end
  end
end

local function stop_auto_watcher()
  if auto_watcher then
    auto_watcher:stop()
  end
end

local function render_exercise_banners(info)
  if not adapter or not info then
    return
  end
  local bufs = adapter.exercise_bufs and adapter.exercise_bufs() or {}
  if #bufs == 0 then
    local buf = adapter.exercise_buf()
    if buf then
      bufs = { buf }
    end
  end
  for _, b in ipairs(bufs) do
    ui.render_banner(b, info)
  end
end

local function start_auto_watcher()
  stop_auto_watcher()
  if not adapter or not session then
    return
  end
  local using_hub = hub ~= nil and hub:is_open()
  if not auto_check_enabled and not using_hub then
    return
  end
  local buf = adapter.exercise_buf()
  local tab = adapter.exercise_tab and adapter.exercise_tab() or nil
  local baseline_tabs = adapter.baseline_tabs and adapter.baseline_tabs() or nil
  local allowed_bufs = {}
  if adapter.exercise_bufs then
    for _, b in ipairs(adapter.exercise_bufs()) do
      allowed_bufs[b] = true
    end
  elseif buf then
    allowed_bufs[buf] = true
  end
  if not buf and not tab then
    return
  end
  auto_watcher = auto_check_mod.new({
    debounce_ms = auto_check_debounce_ms,
    is_ready = function()
      return auto_check_enabled and session ~= nil and session:is_auto_check_ready()
    end,
    on_activity = function()
      if hub and hub:is_open() and session and session:status() == "active" then
        local _, outcome, count = session:live_outcome()
        hub:refresh_practice_status(session:current(), outcome, count)
      end
    end,
    on_match = function()
      M.check()
    end,
  })
  auto_watcher:start(buf, { target_tab = tab, baseline_tabs = baseline_tabs, allowed_bufs = allowed_bufs })
end

local function ensure_initialized()
  if initialized then
    return true
  end
  return M.setup()
end

function M.is_initialized()
  return initialized
end

function M.notifications_enabled()
  return notify_enabled and not (hub and hub:is_open())
end

function M.auto_check_enabled()
  return auto_check_enabled
end

function M.keymaps()
  local copy = {}
  for k, v in pairs(configured_keymaps) do
    copy[k] = v
  end
  return copy
end

function M.is_open()
  return hub ~= nil and hub:is_open()
end

function M.hub_mode()
  return hub and hub:mode() or "closed"
end

function M.workspace()
  return hub and hub:workspace() or nil
end

function M.open(opts)
  local ready, init_err = ensure_initialized()
  if not ready then
    return false, init_err
  end
  if not hub then
    hub = hub_mod.new(M, {
      on_close = function()
        if on_hub_close_callback then
          on_hub_close_callback()
        end
      end,
    })
  end
  return hub:open(opts)
end

function M.close()
  if hub then
    hub:close()
  end
end

function M.setup(opts)
  opts = opts or {}

  local supported, version_err = version.assert_supported()
  if not supported then
    return false, version_err
  end

  local preserve_user_config = opts.preserve_user_config == true
  local next_keymaps = {}
  if type(opts.keymaps) == "table" then
    next_keymaps = opts.keymaps
  elseif preserve_user_config then
    next_keymaps = configured_keymaps
  end

  local next_registry = registry_mod.new()
  local next_loaded_packs = {}

  if opts.load_core ~= false then
    local core_ok, core_defs = exercise_loader.load_core()
    if not core_ok then
      return false, core_defs
    end
    local reg_ok, reg_err = next_registry:register_many(core_defs)
    if not reg_ok then
      return false, reg_err
    end
  end

  local next_pack_paths = {}
  local seen_pack_paths = {}
  if preserve_user_config then
    for _, p in ipairs(configured_pack_paths or {}) do
      if not seen_pack_paths[p] then
        seen_pack_paths[p] = true
        table.insert(next_pack_paths, p)
      end
    end
  end
  if type(opts.exercise_packs) == "table" then
    for _, p in ipairs(opts.exercise_packs) do
      if not seen_pack_paths[p] then
        seen_pack_paths[p] = true
        table.insert(next_pack_paths, p)
      end
    end
  elseif opts.exercise_packs ~= nil then
    return false, "exercise_packs must be a list of pack paths"
  end

  for _, pack_path in ipairs(next_pack_paths) do
    local pack_ok, pack_or_err = exercise_loader.load_pack(pack_path)
    if not pack_ok then
      return false, pack_or_err
    end
    local reg_ok, reg_err = next_registry:register_many(pack_or_err.definitions, { replace = true })
    if not reg_ok then
      return false, reg_err
    end
    record_pack_meta_into(next_loaded_packs, pack_or_err.meta)
  end

  if type(opts.exercise_files) == "table" then
    for _, path in ipairs(opts.exercise_files) do
      local load_ok, defs_or_err = exercise_loader.load_file(path)
      if not load_ok then
        return false, defs_or_err
      end
      local reg_ok, reg_err = next_registry:register_many(defs_or_err, { replace = true })
      if not reg_ok then
        return false, reg_err
      end
    end
  end

  if type(opts.exercises) == "table" then
    local reg_ok, reg_err = next_registry:register_many(opts.exercises, { replace = true })
    if not reg_ok then
      return false, reg_err
    end
  end

  local next_semantic = preserve_user_config and configured_semantic_mappings or {}
  if opts.semantic_mappings ~= nil then
    if type(opts.semantic_mappings) ~= "table" then
      return false, "semantic_mappings must be a list"
    end
    local prepared_mappings = {}
    for i, item in ipairs(opts.semantic_mappings) do
      if type(item) == "table" and type(item.lhs) == "string" and item.lhs ~= "" then
        local copy = {}
        for k, v in pairs(item) do
          copy[k] = v
        end
        copy.lhs = keymap_inspector.normalize_lhs(item.lhs)
        prepared_mappings[i] = copy
      else
        prepared_mappings[i] = item
      end
    end
    local valid_sem, sem_or_errs = configuration.validate_semantic_mappings(prepared_mappings)
    if not valid_sem then
      return false, table.concat(sem_or_errs, "; ")
    end
    next_semantic = sem_or_errs
  end

  stop_auto_watcher()
  on_hub_close_callback = nil
  if hub and hub:is_open() then
    hub:close({ silent = true })
  end
  if session and session:status() == "active" then
    session:cancel()
  end
  ui.close_result()
  resume_hub_after_tab = false

  notify_enabled = opts.notify ~= false
  ui_enabled = opts.ui ~= false
  layout_mode = opts.layout == "float" and "float" or "current_window"
  auto_check_enabled = opts.auto_check ~= false
  auto_check_debounce_ms = type(opts.auto_check_debounce_ms) == "number" and opts.auto_check_debounce_ms or 200
  configured_keymaps = next_keymaps
  on_result_callback = type(opts.on_result) == "function" and opts.on_result or nil
  on_hub_close_callback = type(opts.on_hub_close) == "function" and opts.on_hub_close or nil
  registry = next_registry
  loaded_packs = next_loaded_packs
  configured_pack_paths = next_pack_paths
  configured_semantic_mappings = next_semantic

  adapter = adapter_mod.new({
    ignore_keymaps = build_ignore_keymap_set(configured_keymaps),
  })
  session = session_mod.new(adapter, evaluator_mod, {
    semantic_mappings = configured_semantic_mappings,
  })

  local store = nil
  if opts.persist ~= false then
    store = json_store.new({ path = opts.storage_path })
  end
  progress = progress_mod.new(store)
  curriculum = curriculum_mod.new(registry, progress)
  hub = hub_mod.new(M, {
    on_close = function()
      if on_hub_close_callback then
        on_hub_close_callback()
      end
    end,
  })
  initialized = true

  if opts.register_commands ~= false then
    commands.register(M)
  end

  return true
end

function M.register_exercise(definition, opts)
  local ready, init_err = ensure_initialized()
  if not ready then
    return false, init_err
  end
  return registry:register(definition, opts)
end

function M.load_pack(path, opts)
  local ready, init_err = ensure_initialized()
  if not ready then
    return false, init_err
  end
  local pack_ok, pack_or_err = exercise_loader.load_pack(path, opts)
  if not pack_ok then
    return false, pack_or_err
  end
  local reg_ok, reg_err = registry:register_many(pack_or_err.definitions, { replace = true })
  if not reg_ok then
    return false, reg_err
  end
  record_pack_meta(pack_or_err.meta)
  local tracked = false
  for _, p in ipairs(configured_pack_paths) do
    if p == path then
      tracked = true
      break
    end
  end
  if not tracked then
    table.insert(configured_pack_paths, path)
  end
  if hub and hub:is_open() and hub:mode() == "menu" then
    hub:show_menu()
  end
  return true, pack_or_err.meta
end

function M.packs()
  ensure_initialized()
  local copy = {}
  for i, meta in ipairs(loaded_packs) do
    local item = {}
    for k, v in pairs(meta) do
      item[k] = v
    end
    copy[i] = item
  end
  return copy
end

function M.list_exercises(filter)
  ensure_initialized()
  return registry:list(filter)
end

function M.topics()
  ensure_initialized()
  return registry:topics()
end

function M.current_exercise()
  if not session then
    return nil
  end
  local active = session:current()
  return active and active.exercise or nil
end

function M.start(exercise_or_id)
  local ready, init_err = ensure_initialized()
  if not ready then
    return false, init_err
  end

  local definition = nil
  if exercise_or_id == nil then
    definition = registry:next_after(nil)
  elseif type(exercise_or_id) == "string" then
    definition = registry:get(exercise_or_id)
    if not definition then
      return false, "unknown exercise id: " .. exercise_or_id
    end
  elseif type(exercise_or_id) == "table" then
    definition = exercise_or_id
  else
    return false, "exercise must be an id string or definition table"
  end

  if not definition then
    return false, "no exercise available"
  end

  ui.close_result()
  stop_auto_watcher()

  local wants_isolated_tab = type(definition.initial_state) == "table"
    and (
      definition.initial_state.isolated_tab == true
      or (type(definition.initial_state.tabs) == "table" and #definition.initial_state.tabs > 0)
    )

  if wants_isolated_tab then
    if hub and hub:is_open() then
      resume_hub_after_tab = true
      hub:suspend()
    end
    adapter.set_target_win(nil)
  else
    if resume_hub_after_tab and hub then
      resume_hub_after_tab = false
      if not hub:is_open() then
        hub:open({ skip_menu = true })
      end
    elseif layout_mode == "float" and hub and not hub:is_open() then
      hub:open({ skip_menu = true })
    end
    local using_hub = hub ~= nil and hub:is_open()
    if using_hub then
      adapter.set_target_win(hub:workspace():left_win())
    else
      adapter.set_target_win(nil)
    end
  end

  local using_hub = not wants_isolated_tab and hub ~= nil and hub:is_open()
  local ok, info_or_err = session:start(definition)
  if ok and adapter then
    local buf = adapter.exercise_buf()
    if adapter.exercise_bufs then
      for _, b in ipairs(adapter.exercise_bufs()) do
        apply_exercise_keymaps(b)
      end
    else
      apply_exercise_keymaps(buf)
    end
    if using_hub then
      hub:enter_practice(info_or_err, buf)
    elseif ui_enabled then
      render_exercise_banners(info_or_err)
    end
    start_auto_watcher()
  elseif not ok and resume_hub_after_tab and hub then
    resume_hub_after_tab = false
    hub:open()
  end
  return ok, info_or_err
end

function M.peek_next_exercise()
  if not registry or not session then
    return nil
  end
  local current = session:current()
  local ref = current and current.exercise or session:last_exercise()
  return registry:next_after(ref and ref.id or nil)
end

function M.next()
  local ready, init_err = ensure_initialized()
  if not ready then
    return false, init_err
  end

  local next_ex = M.peek_next_exercise()
  if not next_ex then
    return false, "no next exercise available"
  end

  if session:status() == "active" then
    stop_auto_watcher()
    session:cancel()
  end

  return M.start(next_ex)
end

function M.check()
  if not session then
    return false, "no active exercise session"
  end
  stop_auto_watcher()
  local active = session:current()
  local active_exercise = active and active.exercise or nil
  local ok, result_or_err = session:check()
  if ok then
    if progress and active_exercise then
      progress:record_attempt(active_exercise, result_or_err)
    end
    if resume_hub_after_tab and hub then
      resume_hub_after_tab = false
      hub:open({ skip_menu = true })
      hub:enter_result(result_or_err)
    elseif hub and hub:is_open() then
      hub:enter_result(result_or_err)
    elseif ui_enabled then
      ui.show_result(result_or_err)
    end
    if on_result_callback then
      on_result_callback(result_or_err)
    end
  end
  return ok, result_or_err
end

function M.cancel()
  if not session then
    return false, "no active exercise session"
  end
  stop_auto_watcher()
  ui.close_result()
  local ok, err = session:cancel()
  if ok and resume_hub_after_tab and hub then
    resume_hub_after_tab = false
    hub:open()
  elseif ok and hub and hub:is_open() then
    hub:show_menu("exercises")
  end
  return ok, err
end

function M.retry()
  if not session then
    return false, "no exercise to retry"
  end
  local active = session:current()
  local target = active and active.exercise or session:last_exercise()
  if not target then
    return false, "no exercise to retry"
  end
  if session:status() == "active" then
    stop_auto_watcher()
    session:cancel()
  end
  return M.start(target)
end

function M.hint()
  if not session then
    return false, "no active exercise session"
  end
  local ok, hint_or_err = session:next_hint()
  if ok and adapter then
    local active = session:current()
    if active then
      if hub and hub:is_open() then
        hub:render_practice_brief(active)
      elseif ui_enabled then
        render_exercise_banners(active)
      end
    end
  end
  return ok, hint_or_err
end

function M.curriculum()
  ensure_initialized()
  return curriculum:overview()
end

function M.recommended_next()
  ensure_initialized()
  return curriculum:recommended_next()
end

function M.dismiss_ui()
  ui.close_result()
end

function M.pick(opts)
  local ready, init_err = ensure_initialized()
  if not ready then
    return false, init_err
  end
  return picker.pick(M, opts)
end

function M.inspect_environment()
  ensure_initialized()
  local env = env_inspector.inspect()
  return adaptation_mod.build_environment_report(env, configured_semantic_mappings)
end

function M.status()
  if not session then
    return "idle"
  end
  return session:status()
end

function M.last_result()
  if not session then
    return nil
  end
  return session:last_result()
end

function M.progress()
  ensure_initialized()
  return progress:summary()
end

function M.reset_progress()
  local ready, init_err = ensure_initialized()
  if not ready then
    return false, init_err
  end
  local ok, err = progress:clear()
  if ok and hub and hub:is_open() and hub:mode() == "menu" then
    hub:show_menu()
  end
  return ok, err
end

function M.exercise_stats(exercise_id)
  ensure_initialized()
  return progress:exercise_stats(exercise_id)
end

function M.attempts(exercise_id)
  ensure_initialized()
  return progress:attempts(exercise_id)
end

function M.recommend_review(opts)
  ensure_initialized()
  return progress:recommend_review(registry:list(), opts)
end

function M.review()
  local ready, init_err = ensure_initialized()
  if not ready then
    return false, init_err
  end
  local recommendations = progress:recommend_review(registry:list(), { limit = 1 })
  if #recommendations == 0 then
    return false, "no review recommendations yet"
  end
  if session:status() == "active" then
    session:cancel()
  end
  return M.start(recommendations[1].exercise)
end

function M.reset()
  stop_auto_watcher()
  on_hub_close_callback = nil
  if hub and hub:is_open() then
    hub:close({ silent = true })
  end
  if session and session:status() == "active" then
    session:cancel()
  end
  ui.close_result()
  initialized = false
  notify_enabled = true
  ui_enabled = true
  layout_mode = "current_window"
  auto_check_enabled = true
  auto_check_debounce_ms = 200
  configured_keymaps = {}
  on_result_callback = nil
  on_hub_close_callback = nil
  adapter = nil
  session = nil
  registry = nil
  progress = nil
  curriculum = nil
  auto_watcher = nil
  hub = nil
  resume_hub_after_tab = false
  configured_semantic_mappings = {}
  configured_pack_paths = {}
  loaded_packs = {}
end

return M

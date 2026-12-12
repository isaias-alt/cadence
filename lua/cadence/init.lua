local version = require("cadence.integration.neovim.version")
local adapter_mod = require("cadence.integration.neovim.adapter")
local session_mod = require("cadence.core.session")
local evaluator_mod = require("cadence.evaluation.evaluator")
local seed_exercises = require("cadence.exercises.seed")
local commands = require("cadence.interface.neovim.commands")
local ui = require("cadence.interface.neovim.ui")

local M = {}

local initialized = false
local notify_enabled = true
local ui_enabled = true
local adapter = nil
local session = nil
local registry_order = {}
local registry_by_id = {}

local function register_exercise_list(items)
  for _, definition in ipairs(items) do
    if type(definition) == "table" and type(definition.id) == "string" and definition.id ~= "" then
      if not registry_by_id[definition.id] then
        table.insert(registry_order, definition.id)
      end
      registry_by_id[definition.id] = definition
    end
  end
end

local function ensure_initialized()
  if initialized then
    return true
  end
  return M.setup()
end

function M.notifications_enabled()
  return notify_enabled
end

function M.setup(opts)
  opts = opts or {}

  local supported, version_err = version.assert_supported()
  if not supported then
    return false, version_err
  end

  if session and session:status() == "active" then
    session:cancel()
  end
  ui.close_result()

  notify_enabled = opts.notify ~= false
  ui_enabled = opts.ui ~= false
  registry_order = {}
  registry_by_id = {}
  register_exercise_list(seed_exercises.list())
  if type(opts.exercises) == "table" then
    register_exercise_list(opts.exercises)
  end

  adapter = adapter_mod.new()
  session = session_mod.new(adapter, evaluator_mod)
  initialized = true

  if opts.register_commands ~= false then
    commands.register(M)
  end

  return true
end

function M.list_exercises()
  ensure_initialized()
  local list = {}
  for _, id in ipairs(registry_order) do
    table.insert(list, registry_by_id[id])
  end
  return list
end

function M.start(exercise_or_id)
  local ready, init_err = ensure_initialized()
  if not ready then
    return false, init_err
  end

  local definition = nil
  if exercise_or_id == nil then
    local first_id = registry_order[1]
    definition = first_id and registry_by_id[first_id] or nil
  elseif type(exercise_or_id) == "string" then
    definition = registry_by_id[exercise_or_id]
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
  local ok, info_or_err = session:start(definition)
  if ok and ui_enabled and adapter then
    ui.render_banner(adapter.exercise_buf(), info_or_err)
  end
  return ok, info_or_err
end

function M.check()
  if not session then
    return false, "no active exercise session"
  end
  local ok, result_or_err = session:check()
  if ok and ui_enabled then
    ui.show_result(result_or_err)
  end
  return ok, result_or_err
end

function M.cancel()
  if not session then
    return false, "no active exercise session"
  end
  ui.close_result()
  return session:cancel()
end

function M.retry()
  if not session then
    return false, "no exercise to retry"
  end
  ui.close_result()
  local ok, info_or_err = session:retry()
  if ok and ui_enabled and adapter then
    ui.render_banner(adapter.exercise_buf(), info_or_err)
  end
  return ok, info_or_err
end

function M.dismiss_ui()
  ui.close_result()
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

function M.reset()
  if session and session:status() == "active" then
    session:cancel()
  end
  ui.close_result()
  initialized = false
  notify_enabled = true
  ui_enabled = true
  adapter = nil
  session = nil
  registry_order = {}
  registry_by_id = {}
end

return M

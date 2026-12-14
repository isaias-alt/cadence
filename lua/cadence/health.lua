local version = require("cadence.integration.neovim.version")
local exercise_loader = require("cadence.exercises.loader")
local registry_mod = require("cadence.core.registry")
local json_store = require("cadence.infrastructure.storage.json_store")
local cadence = require("cadence")

local M = {}

function M.check()
  local health = vim.health
  health.start("cadence")

  local supported, ver_err = version.assert_supported()
  if supported then
    local v = vim.version()
    health.ok(string.format("Neovim %d.%d.%d meets >= %s requirement", v.major, v.minor, v.patch, version.MIN_VERSION))
  else
    health.error(tostring(ver_err), { "Upgrade to Neovim >= " .. version.MIN_VERSION })
    return
  end

  local core_ok, core_defs = exercise_loader.load_core()
  if not core_ok then
    health.error("Failed to load built-in curriculum: " .. tostring(core_defs))
  else
    local reg = registry_mod.new()
    local reg_ok, reg_err = reg:register_many(core_defs)
    if reg_ok then
      health.ok(string.format("Built-in curriculum loaded: %d exercises across %d topics", reg:count(), #reg:topics()))
    else
      health.error("Built-in curriculum validation failed: " .. tostring(reg_err))
    end
  end

  local storage_path = json_store.default_path()
  local store = json_store.new({ path = storage_path })
  local data, load_err = store.load()
  if load_err then
    health.warn("Progress file issue (" .. storage_path .. "): " .. tostring(load_err), {
      "Run :CadenceResetProgress! or inspect the file manually",
    })
  elseif data ~= nil then
    local attempts = type(data.attempts) == "table" and #data.attempts or 0
    health.ok(string.format("Progress storage readable (%d attempts at %s)", attempts, storage_path))
  else
    health.ok("Progress storage ready (" .. storage_path .. ")")
  end

  local packs = cadence.packs()
  if #packs > 0 then
    health.ok(string.format("External exercise packs loaded: %d", #packs))
  else
    health.info("No external exercise packs loaded (optional)")
  end

  local report = cadence.inspect_environment()
  if report.undeclared_opaque_count == 0 then
    health.ok(
      string.format("No undeclared opaque keymap conflicts (declared semantic mappings: %d)", report.declared_semantic_count)
    )
  else
    health.warn(
      string.format("%d undeclared opaque Lua callback conflict(s) on core keys", report.undeclared_opaque_count),
      {
        "Run :CadenceInspect to list shadowed keys",
        "Declare custom callback semantics in setup({ semantic_mappings = ... }) if desired",
      }
    )
  end
end

return M

local args_mod = require("cadence.interface.cli.args")
local registry_mod = require("cadence.core.registry")
local progress_mod = require("cadence.core.progress")
local curriculum_mod = require("cadence.core.curriculum")
local exercise_mod = require("cadence.core.exercise")
local exercise_loader = require("cadence.exercises.loader")

local M = {}

local function format_badge(stats)
  if stats and stats.successful > 0 then
    return "[done]"
  end
  if stats and stats.attempts > 0 then
    return "[tried]"
  end
  return "[new]"
end

local function load_state(parsed, deps)
  local registry = registry_mod.new()
  local loaded_packs = {}
  local core_ok, core_defs = exercise_loader.load_core(deps.repo_root)
  if not core_ok then
    return nil, nil, nil, nil, core_defs
  end
  local reg_ok, reg_err = registry:register_many(core_defs)
  if not reg_ok then
    return nil, nil, nil, nil, reg_err
  end

  for _, pack_path in ipairs(parsed.flags.packs or {}) do
    local pack_ok, pack_or_err = exercise_loader.load_pack(pack_path, {
      list_lua_files = deps.list_lua_files,
    })
    if not pack_ok then
      return nil, nil, nil, nil, pack_or_err
    end
    local extra_ok, extra_err = registry:register_many(pack_or_err.definitions, { replace = true })
    if not extra_ok then
      return nil, nil, nil, nil, extra_err
    end
    local replaced = false
    for i, existing in ipairs(loaded_packs) do
      if existing.id == pack_or_err.meta.id then
        loaded_packs[i] = pack_or_err.meta
        replaced = true
        break
      end
    end
    if not replaced then
      table.insert(loaded_packs, pack_or_err.meta)
    end
  end

  for _, path in ipairs(parsed.flags.exercise_files or {}) do
    local load_ok, defs_or_err = exercise_loader.load_file(path)
    if not load_ok then
      return nil, nil, nil, nil, defs_or_err
    end
    local extra_ok, extra_err = registry:register_many(defs_or_err, { replace = true })
    if not extra_ok then
      return nil, nil, nil, nil, extra_err
    end
  end

  local store = deps.store
  if store == nil and deps.create_store then
    store = deps.create_store(parsed.flags.storage)
  end
  local progress = progress_mod.new(store)
  local curriculum = curriculum_mod.new(registry, progress)
  return registry, progress, curriculum, loaded_packs, nil
end

local function encode_json(value, deps)
  if type(deps.encode_json) == "function" then
    return deps.encode_json(value)
  end
  error("JSON encoder is required for --json output", 2)
end

local function run_list(parsed, registry, progress, deps)
  local topic = parsed.args[1]
  local exercises = topic and registry:list({ topic = topic }) or registry:list()
  if topic and #exercises == 0 then
    return 1, "", "unknown or empty topic: " .. topic
  end

  if parsed.flags.json then
    local items = {}
    for _, ex in ipairs(exercises) do
      local stats = progress:exercise_stats(ex.id)
      table.insert(items, {
        id = ex.id,
        title = ex.title,
        topic = ex.topic,
        stage = ex.stage,
        difficulty = ex.difficulty,
        evaluation_mode = ex.evaluation_mode,
        attempts = stats.attempts,
        successful = stats.successful,
        last_status = stats.last_status,
      })
    end
    return 0, encode_json({ count = #items, exercises = items }, deps), ""
  end

  local lines = {}
  local last_topic = nil
  for _, ex in ipairs(exercises) do
    if ex.topic ~= last_topic then
      if #lines > 0 then
        table.insert(lines, "")
      end
      table.insert(lines, ex.topic .. ":")
      last_topic = ex.topic
    end
    local stats = progress:exercise_stats(ex.id)
    table.insert(
      lines,
      string.format("  %-7s %-28s %s (d%d, %s)", format_badge(stats), ex.id, ex.title, ex.difficulty, ex.evaluation_mode)
    )
  end
  table.insert(lines, "")
  table.insert(lines, string.format("Total: %d exercises", #exercises))
  return 0, table.concat(lines, "\n"), ""
end

local function run_curriculum(parsed, curriculum, deps)
  local overview = curriculum:overview()
  local recommended = curriculum:recommended_next()

  if parsed.flags.json then
    return 0,
      encode_json({
        topics = overview,
        recommended_next = recommended and recommended.id or nil,
      }, deps),
      ""
  end

  local lines = {}
  for _, item in ipairs(overview) do
    local tag = item.optional and " (optional)" or ""
    local prereq = (#item.prerequisites > 0) and (" | prereqs: " .. table.concat(item.prerequisites, ", ")) or ""
    table.insert(
      lines,
      string.format(
        "%-22s %-11s %d/%d%s%s",
        item.topic,
        item.status,
        item.completed_exercises,
        item.total_exercises,
        tag,
        prereq
      )
    )
  end
  if recommended then
    table.insert(lines, "")
    table.insert(lines, "Recommended next: " .. recommended.id .. " (" .. recommended.title .. ")")
  end
  return 0, table.concat(lines, "\n"), ""
end

local function run_progress(parsed, progress, deps)
  local summary = progress:summary()

  if parsed.flags.json then
    return 0, encode_json(summary, deps), ""
  end

  local lines = {
    string.format(
      "Attempts: %d | Exercises attempted: %d | Completed: %d",
      summary.total_attempts,
      summary.exercises_attempted,
      summary.exercises_completed
    ),
  }

  if #(summary.skills or {}) > 0 then
    table.insert(lines, "")
    table.insert(lines, "Skills:")
    for _, info in ipairs(summary.skills) do
      table.insert(
        lines,
        string.format(
          "  %-22s %-11s (%d/%d clean, %.0f%% recent)",
          info.skill,
          info.state,
          info.clean_successes,
          info.attempts,
          (info.recent_success_rate or 0) * 100
        )
      )
    end
  end

  if #(summary.weak_areas or {}) > 0 then
    table.insert(lines, "")
    table.insert(lines, "Weak areas: " .. table.concat(summary.weak_areas, ", "))
  end

  return 0, table.concat(lines, "\n"), ""
end

local function is_pack_target(path, deps)
  local normalized = path:gsub("\\", "/"):gsub("/+$", "")
  if normalized == "pack.lua" or normalized:sub(-9) == "/pack.lua" then
    return true
  end
  if type(deps.is_dir) == "function" then
    return deps.is_dir(normalized) == true
  end
  if type(_G.vim) == "table" and _G.vim.fn and type(_G.vim.fn.isdirectory) == "function" then
    return _G.vim.fn.isdirectory(normalized) == 1
  end
  local manifest_handle = io.open(normalized .. "/pack.lua", "r")
  if manifest_handle then
    manifest_handle:close()
    return true
  end
  return false
end

local function run_packs(parsed, loaded_packs, deps)
  if parsed.flags.json then
    return 0, encode_json({ count = #loaded_packs, packs = loaded_packs }, deps), ""
  end

  if #loaded_packs == 0 then
    return 0, "No external packs loaded. Pass --pack <dir> to load an exercise pack.", ""
  end

  local lines = {}
  for _, pack in ipairs(loaded_packs) do
    local desc = (pack.description and pack.description ~= "") and (" - " .. pack.description) or ""
    table.insert(
      lines,
      string.format("%-24s v%-8s %d exercises%s [%s]", pack.id, pack.version, pack.count, desc, pack.path)
    )
  end
  return 0, table.concat(lines, "\n"), ""
end

local function run_validate(parsed, deps)
  local results = {}
  local all_valid = true
  local seen_ids = {}

  for _, path in ipairs(parsed.args) do
    local is_pack = is_pack_target(path, deps)
    local load_ok = false
    local defs_or_err = nil
    local pack_meta = nil

    if is_pack then
      local pack_ok, pack_or_err = exercise_loader.load_pack(path, {
        list_lua_files = deps.list_lua_files,
      })
      load_ok = pack_ok
      if pack_ok then
        defs_or_err = pack_or_err.definitions
        pack_meta = pack_or_err.meta
      else
        defs_or_err = pack_or_err
      end
    else
      load_ok, defs_or_err = exercise_loader.load_file(path)
    end

    if not load_ok then
      all_valid = false
      table.insert(results, {
        path = path,
        kind = is_pack and "pack" or "file",
        valid = false,
        count = 0,
        errors = { tostring(defs_or_err) },
      })
    else
      local file_errors = {}
      for idx, def in ipairs(defs_or_err) do
        local valid, norm_or_errs = exercise_mod.validate(def)
        if not valid then
          for _, err in ipairs(norm_or_errs) do
            table.insert(file_errors, string.format("[%d] %s", idx, err))
          end
        else
          if seen_ids[norm_or_errs.id] then
            table.insert(file_errors, string.format("[%d] duplicate exercise id: %s", idx, norm_or_errs.id))
          else
            seen_ids[norm_or_errs.id] = path
          end
        end
      end
      if #file_errors > 0 then
        all_valid = false
      end
      table.insert(results, {
        path = path,
        kind = is_pack and "pack" or "file",
        pack_id = pack_meta and pack_meta.id or nil,
        valid = #file_errors == 0,
        count = #defs_or_err,
        errors = file_errors,
      })
    end
  end

  if parsed.flags.json then
    return all_valid and 0 or 1, encode_json({ valid = all_valid, files = results }, deps), ""
  end

  local lines = {}
  for _, item in ipairs(results) do
    local label = item.pack_id and (item.path .. " [" .. item.pack_id .. "]") or item.path
    if item.valid then
      table.insert(lines, string.format("OK   %s (%d exercises)", label, item.count))
    else
      table.insert(lines, string.format("FAIL %s", label))
      for _, err in ipairs(item.errors) do
        table.insert(lines, "  - " .. err)
      end
    end
  end
  return all_valid and 0 or 1, table.concat(lines, "\n"), ""
end

local function run_reset_progress(parsed, progress)
  if not parsed.flags.yes then
    return 1, "", "reset-progress deletes all recorded attempts; pass --yes to confirm"
  end
  local ok, err = progress:clear()
  if not ok then
    return 1, "", tostring(err)
  end
  return 0, "Progress reset.", ""
end

function M.prepare_interactive(parsed, deps)
  deps = deps or {}
  local registry, progress, curriculum, _, load_err = load_state(parsed, deps)
  if load_err then
    return false, load_err
  end

  local action = parsed.command
  local target = parsed.args[1] or ""

  if action == "start" then
    if target ~= "" then
      if not registry:get(target) then
        return false, "unknown exercise id: " .. target
      end
    else
      local next_ex = curriculum:recommended_next() or registry:next_after(nil)
      if not next_ex then
        return false, "no exercise available"
      end
      target = next_ex.id
    end
  elseif action == "review" then
    local recs = progress:recommend_review(registry:list(), { limit = 1 })
    if #recs == 0 then
      return false, "no review recommendations yet; complete or attempt an exercise first"
    end
    target = recs[1].exercise.id
  elseif action == "open" then
    target = target ~= "" and target or "exercises"
  end

  return true, {
    action = action,
    target = target,
    user_config = parsed.flags.user_config == true,
    auto_check = parsed.flags.auto_check ~= false,
    storage = parsed.flags.storage or "",
    exercise_files = parsed.flags.exercise_files or {},
    packs = parsed.flags.packs or {},
  }
end

function M.run(argv, deps)
  deps = deps or {}
  local ok, parsed_or_err = args_mod.parse(argv)
  if not ok then
    return 1, "", "cadence: " .. parsed_or_err
  end
  local parsed = parsed_or_err

  if parsed.command == "help" then
    return 0, args_mod.usage(), ""
  end

  if parsed.command == "version" then
    local extra = deps.nvim_version and (" (Neovim " .. deps.nvim_version .. ")") or ""
    return 0, "cadence " .. args_mod.CLI_VERSION .. extra, ""
  end

  if parsed.command == "validate" then
    return run_validate(parsed, deps)
  end

  if parsed.interactive then
    local plan_ok, plan_or_err = M.prepare_interactive(parsed, deps)
    if not plan_ok then
      return 1, "", "cadence: " .. tostring(plan_or_err)
    end
    return 0, "", "", plan_or_err
  end

  local registry, progress, curriculum, loaded_packs, load_err = load_state(parsed, deps)
  if load_err then
    return 1, "", "cadence: " .. tostring(load_err)
  end

  if parsed.command == "list" then
    return run_list(parsed, registry, progress, deps)
  elseif parsed.command == "packs" then
    return run_packs(parsed, loaded_packs, deps)
  elseif parsed.command == "curriculum" then
    return run_curriculum(parsed, curriculum, deps)
  elseif parsed.command == "progress" then
    return run_progress(parsed, progress, deps)
  elseif parsed.command == "reset-progress" then
    return run_reset_progress(parsed, progress)
  end

  return 1, "", "cadence: unsupported command: " .. tostring(parsed.command)
end

return M

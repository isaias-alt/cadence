local M = {}

function M.format_result(result)
  local score_text = result.score and string.format(", score=%d/100", result.score.total) or ""
  local header = string.format(
    "Cadence [%s]: %s (outcome=%s, operation=%s, confidence=%s%s)",
    result.exercise_id,
    result.status,
    result.outcome.correct and "ok" or "fail",
    result.operation.status,
    result.evidence_confidence,
    score_text
  )
  local lines = { header }
  for _, line in ipairs(result.feedback or {}) do
    table.insert(lines, "  " .. line)
  end
  return table.concat(lines, "\n")
end

function M.format_exercise_start(info)
  local lines = {
    string.format("Cadence [%s]: %s", info.exercise.id, info.exercise.title),
  }
  if info.exercise.description ~= "" then
    table.insert(lines, "  " .. info.exercise.description)
  end
  if info.conflicts and #info.conflicts > 0 then
    local keys = {}
    for _, conflict in ipairs(info.conflicts) do
      table.insert(keys, string.format("%s (%s)", conflict.lhs, conflict.kind))
    end
    table.insert(lines, "  Keymap conflicts detected: " .. table.concat(keys, ", "))
  end
  table.insert(lines, "  Run :CadenceCheck to evaluate or :CadenceCancel to exit.")
  return table.concat(lines, "\n")
end

function M.format_progress(summary)
  local lines = {
    string.format(
      "Cadence progress: %d attempts | %d/%d exercises completed",
      summary.total_attempts,
      summary.exercises_completed,
      summary.exercises_attempted
    ),
  }
  for _, entry in ipairs(summary.skills or {}) do
    table.insert(
      lines,
      string.format("  %s: %s (%d/%d clean)", entry.skill, entry.state, entry.clean_successes, entry.attempts)
    )
  end
  if summary.weak_areas and #summary.weak_areas > 0 then
    table.insert(lines, "  Needs review: " .. table.concat(summary.weak_areas, ", "))
  end
  return table.concat(lines, "\n")
end

function M.format_environment_report(report)
  local lines = {
    string.format(
      "Cadence environment: Neovim %s | declared semantic mappings=%d | undeclared opaque conflicts=%d",
      report.neovim_version,
      report.declared_semantic_count,
      report.undeclared_opaque_count
    ),
  }

  local option_names = {}
  for name in pairs(report.options or {}) do
    table.insert(option_names, name)
  end
  table.sort(option_names)
  local opt_parts = {}
  for _, name in ipairs(option_names) do
    table.insert(opt_parts, string.format("%s=%s", name, tostring(report.options[name])))
  end
  if #opt_parts > 0 then
    table.insert(lines, "  Options: " .. table.concat(opt_parts, ", "))
  end

  if #report.conflicts == 0 then
    table.insert(lines, "  Core native keys: no shadowed mappings detected.")
  else
    table.insert(lines, "  Shadowed core keys:")
    for _, conflict in ipairs(report.conflicts) do
      local extra = conflict.rhs and (" -> " .. conflict.rhs) or ""
      table.insert(lines, string.format("    %s (%s)%s", conflict.lhs, conflict.kind, extra))
    end
  end

  return table.concat(lines, "\n")
end

function M.format_curriculum(overview)
  local lines = { "Cadence curriculum:" }
  for _, item in ipairs(overview or {}) do
    local tag = item.optional and "optional" or item.stage
    local prereq = item.prerequisites_met and "" or " (prereqs pending)"
    table.insert(
      lines,
      string.format(
        "  [%s] %s: %s (%d/%d)%s",
        tag,
        item.topic,
        item.status,
        item.completed_exercises,
        item.total_exercises,
        prereq
      )
    )
  end
  return table.concat(lines, "\n")
end

function M.format_packs(packs)
  if not packs or #packs == 0 then
    return "Cadence packs: none loaded (pass exercise_packs in setup() or run :CadenceLoadPack <path>)."
  end
  local lines = { "Cadence packs:" }
  for _, pack in ipairs(packs) do
    local desc = (pack.description and pack.description ~= "") and (" - " .. pack.description) or ""
    table.insert(
      lines,
      string.format("  %s v%s (%d exercises)%s [%s]", pack.id, pack.version, pack.count, desc, pack.path)
    )
  end
  return table.concat(lines, "\n")
end

local function emit(cadence, message, level)
  if cadence.notifications_enabled() then
    vim.notify(message, level or vim.log.levels.INFO)
  end
end

function M.register(cadence)
  vim.api.nvim_create_user_command("Cadence", function(opts)
    local tab = opts.args ~= "" and opts.args or nil
    local ok, err = cadence.open({ tab = tab })
    if not ok then
      emit(cadence, "Cadence: " .. tostring(err), vim.log.levels.ERROR)
    end
  end, {
    nargs = "?",
    force = true,
    complete = function(arg_lead)
      local tabs = { "exercises", "curriculum", "progress", "environment" }
      local matches = {}
      for _, name in ipairs(tabs) do
        if arg_lead == "" or name:sub(1, #arg_lead) == arg_lead then
          table.insert(matches, name)
        end
      end
      return matches
    end,
    desc = "Open the Cadence dual-pane interactive workspace",
  })

  vim.api.nvim_create_user_command("CadenceStart", function(opts)
    local id = opts.args ~= "" and opts.args or nil
    local ok, info_or_err = cadence.start(id)
    if not ok then
      emit(cadence, "Cadence: " .. tostring(info_or_err), vim.log.levels.ERROR)
      return
    end
    emit(cadence, M.format_exercise_start(info_or_err), vim.log.levels.INFO)
  end, {
    nargs = "?",
    force = true,
    complete = function(arg_lead)
      local matches = {}
      for _, ex in ipairs(cadence.list_exercises()) do
        if arg_lead == "" or ex.id:sub(1, #arg_lead) == arg_lead then
          table.insert(matches, ex.id)
        end
      end
      return matches
    end,
    desc = "Start a Cadence exercise",
  })

  vim.api.nvim_create_user_command("CadenceCheck", function()
    local ok, result_or_err = cadence.check()
    if not ok then
      emit(cadence, "Cadence: " .. tostring(result_or_err), vim.log.levels.ERROR)
      return
    end
    local level = result_or_err.status == "successful" and vim.log.levels.INFO or vim.log.levels.WARN
    emit(cadence, M.format_result(result_or_err), level)
  end, {
    nargs = 0,
    force = true,
    desc = "Evaluate the active Cadence exercise",
  })

  vim.api.nvim_create_user_command("CadenceCancel", function()
    local ok, err = cadence.cancel()
    if not ok then
      emit(cadence, "Cadence: " .. tostring(err), vim.log.levels.ERROR)
      return
    end
    emit(cadence, "Cadence: exercise cancelled.", vim.log.levels.INFO)
  end, {
    nargs = 0,
    force = true,
    desc = "Cancel the active Cadence exercise",
  })

  vim.api.nvim_create_user_command("CadenceRetry", function()
    local ok, info_or_err = cadence.retry()
    if not ok then
      emit(cadence, "Cadence: " .. tostring(info_or_err), vim.log.levels.ERROR)
      return
    end
    emit(cadence, M.format_exercise_start(info_or_err), vim.log.levels.INFO)
  end, {
    nargs = 0,
    force = true,
    desc = "Retry the current or last Cadence exercise",
  })

  vim.api.nvim_create_user_command("CadenceHint", function()
    local ok, hint_or_err = cadence.hint()
    if not ok then
      emit(cadence, "Cadence: " .. tostring(hint_or_err), vim.log.levels.INFO)
      return
    end
    emit(
      cadence,
      string.format("Cadence hint %d/%d: %s", hint_or_err.index, hint_or_err.total, hint_or_err.text),
      vim.log.levels.INFO
    )
  end, {
    nargs = 0,
    force = true,
    desc = "Reveal the next hint for the active Cadence exercise",
  })

  vim.api.nvim_create_user_command("CadenceCurriculum", function()
    local overview = cadence.curriculum()
    emit(cadence, M.format_curriculum(overview), vim.log.levels.INFO)
  end, {
    nargs = 0,
    force = true,
    desc = "Show Cadence curriculum overview",
  })

  vim.api.nvim_create_user_command("CadenceDismiss", function()
    cadence.dismiss_ui()
  end, {
    nargs = 0,
    force = true,
    desc = "Close the Cadence result window",
  })

  vim.api.nvim_create_user_command("CadenceNext", function()
    local ok, info_or_err = cadence.next()
    if not ok then
      emit(cadence, "Cadence: " .. tostring(info_or_err), vim.log.levels.ERROR)
      return
    end
    emit(cadence, M.format_exercise_start(info_or_err), vim.log.levels.INFO)
  end, {
    nargs = 0,
    force = true,
    desc = "Start the next Cadence exercise",
  })

  vim.api.nvim_create_user_command("CadencePick", function(opts)
    local filter = opts.args ~= "" and { topic = opts.args } or nil
    local ok, err = cadence.pick({
      filter = filter,
      on_selected = function(started, info_or_err)
        if not started then
          emit(cadence, "Cadence: " .. tostring(info_or_err), vim.log.levels.ERROR)
          return
        end
        emit(cadence, M.format_exercise_start(info_or_err), vim.log.levels.INFO)
      end,
    })
    if not ok then
      emit(cadence, "Cadence: " .. tostring(err), vim.log.levels.INFO)
    end
  end, {
    nargs = "?",
    force = true,
    complete = function(arg_lead)
      local matches = {}
      for _, entry in ipairs(cadence.topics()) do
        if arg_lead == "" or entry.topic:sub(1, #arg_lead) == arg_lead then
          table.insert(matches, entry.topic)
        end
      end
      return matches
    end,
    desc = "Pick a Cadence exercise interactively",
  })

  vim.api.nvim_create_user_command("CadenceReview", function()
    local ok, info_or_err = cadence.review()
    if not ok then
      emit(cadence, "Cadence: " .. tostring(info_or_err), vim.log.levels.INFO)
      return
    end
    emit(cadence, M.format_exercise_start(info_or_err), vim.log.levels.INFO)
  end, {
    nargs = 0,
    force = true,
    desc = "Start a recommended Cadence review exercise",
  })

  vim.api.nvim_create_user_command("CadenceProgress", function()
    local summary = cadence.progress()
    emit(cadence, M.format_progress(summary), vim.log.levels.INFO)
  end, {
    nargs = 0,
    force = true,
    desc = "Show Cadence progress summary",
  })

  vim.api.nvim_create_user_command("CadenceResetProgress", function(opts)
    local function perform_reset()
      local ok, err = cadence.reset_progress()
      if not ok then
        emit(cadence, "Cadence: " .. tostring(err), vim.log.levels.ERROR)
        return
      end
      emit(cadence, "Cadence: progress history cleared.", vim.log.levels.INFO)
    end

    if opts.bang then
      perform_reset()
      return
    end

    vim.ui.select({ "Cancel", "Reset all progress" }, {
      prompt = "Delete all Cadence progress history?",
    }, function(choice)
      if choice == "Reset all progress" then
        perform_reset()
      end
    end)
  end, {
    nargs = 0,
    bang = true,
    force = true,
    desc = "Clear all Cadence progress history (use ! to skip confirmation)",
  })

  vim.api.nvim_create_user_command("CadenceInspect", function()
    local report = cadence.inspect_environment()
    emit(cadence, M.format_environment_report(report), vim.log.levels.INFO)
  end, {
    nargs = 0,
    force = true,
    desc = "Inspect Neovim environment and keymap conflicts for Cadence",
  })

  vim.api.nvim_create_user_command("CadenceList", function(opts)
    local filter = opts.args ~= "" and { topic = opts.args } or nil
    local exercises = cadence.list_exercises(filter)
    local lines = { filter and ("Cadence exercises (" .. filter.topic .. "):") or "Cadence exercises:" }
    for _, ex in ipairs(exercises) do
      table.insert(lines, string.format("  [%s] %s - %s", ex.topic, ex.id, ex.title))
    end
    emit(cadence, table.concat(lines, "\n"), vim.log.levels.INFO)
  end, {
    nargs = "?",
    force = true,
    complete = function(arg_lead)
      local matches = {}
      for _, entry in ipairs(cadence.topics()) do
        if arg_lead == "" or entry.topic:sub(1, #arg_lead) == arg_lead then
          table.insert(matches, entry.topic)
        end
      end
      return matches
    end,
    desc = "List available Cadence exercises",
  })

  vim.api.nvim_create_user_command("CadencePacks", function()
    emit(cadence, M.format_packs(cadence.packs()), vim.log.levels.INFO)
  end, {
    nargs = 0,
    force = true,
    desc = "List loaded external Cadence exercise packs",
  })

  vim.api.nvim_create_user_command("CadenceLoadPack", function(opts)
    local raw_path = (#opts.fargs == 1 and opts.fargs[1]) or opts.args
    local expanded = vim.fn.expand(raw_path)
    local ok, meta_or_err = cadence.load_pack(expanded)
    if not ok then
      emit(cadence, "Cadence: " .. tostring(meta_or_err), vim.log.levels.ERROR)
      return
    end
    emit(
      cadence,
      string.format("Cadence: loaded pack '%s' (%d exercises).", meta_or_err.id, meta_or_err.count),
      vim.log.levels.INFO
    )
  end, {
    nargs = 1,
    complete = "file",
    force = true,
    desc = "Load an external Cadence exercise pack directory or pack.lua",
  })
end

return M

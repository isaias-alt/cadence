local M = {}

local function status_badge(stats)
  if stats and stats.successful > 0 then
    return "done"
  end
  if stats and stats.attempts > 0 then
    return "tried"
  end
  return "new"
end

function M.format_item(entry)
  local ex = entry.exercise
  return string.format("[%s] [%s] %s (%s)", status_badge(entry.stats), ex.topic, ex.title, ex.id)
end

function M.pick(cadence, opts)
  opts = opts or {}
  local exercises = cadence.list_exercises(opts.filter)
  if #exercises == 0 then
    return false, "no matching exercises"
  end

  local entries = {}
  for i, ex in ipairs(exercises) do
    entries[i] = {
      exercise = ex,
      stats = cadence.exercise_stats(ex.id),
    }
  end

  local prompt = opts.prompt
  if not prompt then
    prompt = opts.filter and opts.filter.topic
      and ("Cadence exercises (" .. opts.filter.topic .. "):")
      or "Cadence exercises:"
  end

  vim.ui.select(entries, {
    prompt = prompt,
    format_item = M.format_item,
  }, function(choice)
    if not choice then
      return
    end
    if cadence.status() == "active" then
      cadence.cancel()
    end
    local ok, info_or_err = cadence.start(choice.exercise.id)
    if opts.on_selected then
      opts.on_selected(ok, info_or_err)
    end
  end)

  return true
end

return M

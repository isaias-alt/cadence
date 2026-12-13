local M = {}

local VALID_EVALUATION_MODES = {
  outcome = true,
  skill = true,
  workflow = true,
}

local VALID_OPERATION_KINDS = {
  motion = true,
  operator_motion = true,
  operator_text_object = true,
  visual_operator = true,
  ex_command = true,
  search = true,
  replace_char = true,
  register_op = true,
  dot_repeat = true,
  mark_set = true,
  mark_jump = true,
  insert_entry = true,
  macro_record = true,
  macro_exec = true,
  fold_op = true,
  diagnostic_jump = true,
  window_op = true,
  undo = true,
  redo = true,
}

local ALLOWED_WINDOW_OPTIONS = {
  foldenable = "boolean",
  foldmethod = "string",
  foldlevel = "number",
}

local ALLOWED_BUFFER_OPTIONS = {
  shiftwidth = "number",
  tabstop = "number",
  expandtab = "boolean",
}

local VALID_STAGES = {
  native = true,
  user_config = true,
  automation = true,
  custom = true,
}

local VALID_EXERCISE_KINDS = {
  focused = true,
  applied = true,
  combined = true,
  challenge = true,
  review = true,
}

local function copy_array(items)
  local result = {}
  for i = 1, #items do
    result[i] = items[i]
  end
  return result
end

local function is_non_empty_string(value)
  return type(value) == "string" and value ~= ""
end

local function is_string_array(value, allow_empty)
  if type(value) ~= "table" then
    return false
  end
  if not allow_empty and #value == 0 then
    return false
  end
  for i = 1, #value do
    if type(value[i]) ~= "string" then
      return false
    end
  end
  return true
end

local function validate_cursor(cursor, line_count, label, errors)
  if type(cursor) ~= "table" or #cursor ~= 2 then
    table.insert(errors, label .. " must be a {row, col} tuple")
    return
  end
  local row = cursor[1]
  local col = cursor[2]
  if type(row) ~= "number" or math.floor(row) ~= row or row < 1 then
    table.insert(errors, label .. " row must be an integer >= 1")
  elseif line_count and row > line_count then
    table.insert(errors, label .. " row exceeds line count")
  end
  if type(col) ~= "number" or math.floor(col) ~= col or col < 0 then
    table.insert(errors, label .. " col must be an integer >= 0")
  end
end

local function validate_expected_operation(spec, label, errors)
  if type(spec) ~= "table" then
    table.insert(errors, label .. " must be a table")
    return
  end
  if not VALID_OPERATION_KINDS[spec.kind] then
    table.insert(errors, label .. " has unsupported kind")
    return
  end
  if spec.kind == "motion" then
    if not is_non_empty_string(spec.key) then
      table.insert(errors, label .. " motion requires non-empty key")
    end
    if spec.count ~= nil and (type(spec.count) ~= "number" or math.floor(spec.count) ~= spec.count or spec.count < 1) then
      table.insert(errors, label .. " count must be an integer >= 1")
    end
  elseif spec.kind == "operator_motion" then
    if not is_non_empty_string(spec.operator) or not is_non_empty_string(spec.motion) then
      table.insert(errors, label .. " operator_motion requires operator and motion")
    end
    if spec.count ~= nil and (type(spec.count) ~= "number" or math.floor(spec.count) ~= spec.count or spec.count < 1) then
      table.insert(errors, label .. " count must be an integer >= 1")
    end
  elseif spec.kind == "operator_text_object" then
    if not is_non_empty_string(spec.operator) or not is_non_empty_string(spec.text_object) then
      table.insert(errors, label .. " operator_text_object requires operator and text_object")
    end
  elseif spec.kind == "visual_operator" then
    if not is_non_empty_string(spec.operator) then
      table.insert(errors, label .. " visual_operator requires operator")
    end
    if spec.visual_mode ~= nil and not is_non_empty_string(spec.visual_mode) then
      table.insert(errors, label .. " visual_mode must be a non-empty string")
    end
  elseif spec.kind == "ex_command" then
    if not is_non_empty_string(spec.pattern) then
      table.insert(errors, label .. " ex_command requires pattern")
    end
  elseif spec.kind == "search" then
    if spec.direction ~= nil and spec.direction ~= "/" and spec.direction ~= "?" then
      table.insert(errors, label .. " search direction must be '/' or '?'")
    end
    if spec.pattern ~= nil and type(spec.pattern) ~= "string" then
      table.insert(errors, label .. " search pattern must be a string")
    end
  elseif spec.kind == "replace_char" then
    if spec.char ~= nil and not is_non_empty_string(spec.char) then
      table.insert(errors, label .. " replace_char char must be a non-empty string")
    end
  elseif spec.kind == "register_op" then
    if spec.operator ~= nil and not is_non_empty_string(spec.operator) then
      table.insert(errors, label .. " register_op operator must be a non-empty string")
    end
    if spec.register ~= nil and type(spec.register) ~= "string" then
      table.insert(errors, label .. " register_op register must be a string")
    end
  elseif spec.kind == "dot_repeat" then
    if spec.operator ~= nil and not is_non_empty_string(spec.operator) then
      table.insert(errors, label .. " dot_repeat operator must be a non-empty string")
    end
  elseif spec.kind == "mark_set" then
    if spec.mark ~= nil and not is_non_empty_string(spec.mark) then
      table.insert(errors, label .. " mark_set mark must be a non-empty string")
    end
  elseif spec.kind == "mark_jump" then
    if spec.mark ~= nil and not is_non_empty_string(spec.mark) then
      table.insert(errors, label .. " mark_jump mark must be a non-empty string")
    end
    if spec.style ~= nil and spec.style ~= "'" and spec.style ~= "`" then
      table.insert(errors, label .. " mark_jump style must be \"'\" or \"`\"")
    end
  elseif spec.kind == "insert_entry" then
    if spec.key ~= nil and not is_non_empty_string(spec.key) then
      table.insert(errors, label .. " insert_entry key must be a non-empty string")
    end
  elseif spec.kind == "macro_record" or spec.kind == "macro_exec" then
    if spec.register ~= nil and not is_non_empty_string(spec.register) then
      table.insert(errors, label .. " " .. spec.kind .. " register must be a non-empty string")
    end
  elseif spec.kind == "fold_op" then
    if spec.key ~= nil and not is_non_empty_string(spec.key) then
      table.insert(errors, label .. " fold_op key must be a non-empty string")
    end
  elseif spec.kind == "diagnostic_jump" then
    if spec.direction ~= nil and spec.direction ~= "next" and spec.direction ~= "prev" then
      table.insert(errors, label .. " diagnostic_jump direction must be 'next' or 'prev'")
    end
  elseif spec.kind == "window_op" then
    if spec.key ~= nil and not is_non_empty_string(spec.key) then
      table.insert(errors, label .. " window_op key must be a non-empty string")
    end
  end
end

M.validate_operation = validate_expected_operation

local function validate_relevant_keys(relevant_keys, errors)
  if relevant_keys == nil then
    return {}
  end
  if type(relevant_keys) ~= "table" then
    table.insert(errors, "relevant_keys must be a list")
    return {}
  end
  local normalized = {}
  for i = 1, #relevant_keys do
    local entry = relevant_keys[i]
    if type(entry) ~= "table" or not is_non_empty_string(entry.mode) or not is_non_empty_string(entry.lhs) then
      table.insert(errors, "relevant_keys[" .. i .. "] requires mode and lhs")
    else
      table.insert(normalized, { mode = entry.mode, lhs = entry.lhs })
    end
  end
  return normalized
end

local function validate_scoped_options(options, allowed, label, errors)
  if options == nil then
    return nil
  end
  if type(options) ~= "table" then
    table.insert(errors, label .. " must be a table")
    return nil
  end
  local normalized = {}
  for name, value in pairs(options) do
    local expected_type = allowed[name]
    if not expected_type then
      table.insert(errors, label .. "." .. tostring(name) .. " is not supported")
    elseif type(value) ~= expected_type then
      table.insert(errors, label .. "." .. name .. " must be a " .. expected_type)
    else
      normalized[name] = value
    end
  end
  return normalized
end

local function validate_location_items(items, line_count, label, errors)
  if items == nil then
    return nil
  end
  if type(items) ~= "table" or #items == 0 then
    table.insert(errors, label .. " must be a non-empty list")
    return nil
  end
  local normalized = {}
  for i, item in ipairs(items) do
    if type(item) ~= "table" then
      table.insert(errors, label .. "[" .. i .. "] must be a table")
    else
      local lnum = item.lnum
      local col = item.col or 1
      local text = item.text or ""
      if type(lnum) ~= "number" or math.floor(lnum) ~= lnum or lnum < 1 or (line_count and lnum > line_count) then
        table.insert(errors, label .. "[" .. i .. "].lnum is out of bounds")
      elseif type(col) ~= "number" or math.floor(col) ~= col or col < 1 then
        table.insert(errors, label .. "[" .. i .. "].col must be >= 1")
      elseif type(text) ~= "string" then
        table.insert(errors, label .. "[" .. i .. "].text must be a string")
      else
        table.insert(normalized, { lnum = lnum, col = col, text = text })
      end
    end
  end
  return normalized
end

local function validate_tabs(tabs, errors)
  if tabs == nil then
    return nil
  end
  if type(tabs) ~= "table" or #tabs == 0 then
    table.insert(errors, "initial_state.tabs must be a non-empty list")
    return nil
  end
  local normalized = {}
  for i, item in ipairs(tabs) do
    if type(item) ~= "table" or not is_string_array(item.lines, false) then
      table.insert(errors, "initial_state.tabs[" .. i .. "] must be a table with non-empty lines")
    else
      table.insert(normalized, {
        lines = copy_array(item.lines),
      })
    end
  end
  return normalized
end

local function validate_alternate_buffer(spec, errors)
  if spec == nil then
    return nil
  end
  if type(spec) ~= "table" or not is_string_array(spec.lines, false) then
    table.insert(errors, "initial_state.alternate_buffer must be a table with non-empty lines")
    return nil
  end
  return {
    lines = copy_array(spec.lines),
  }
end

local VALID_DIAG_SEVERITIES = {
  error = true,
  warn = true,
  info = true,
  hint = true,
}

local function validate_diagnostics(items, line_count, errors)
  if items == nil then
    return nil
  end
  if type(items) ~= "table" or #items == 0 then
    table.insert(errors, "initial_state.diagnostics must be a non-empty list")
    return nil
  end
  local normalized = {}
  for i, item in ipairs(items) do
    if type(item) ~= "table" then
      table.insert(errors, "initial_state.diagnostics[" .. i .. "] must be a table")
    else
      local lnum = item.lnum
      local col = item.col or 0
      local severity = item.severity or "error"
      local message = item.message or "diagnostic"
      if type(lnum) ~= "number" or math.floor(lnum) ~= lnum or lnum < 1 or (line_count and lnum > line_count) then
        table.insert(errors, "initial_state.diagnostics[" .. i .. "].lnum is out of bounds")
      elseif type(col) ~= "number" or math.floor(col) ~= col or col < 0 then
        table.insert(errors, "initial_state.diagnostics[" .. i .. "].col must be >= 0")
      elseif not VALID_DIAG_SEVERITIES[severity] then
        table.insert(errors, "initial_state.diagnostics[" .. i .. "].severity is invalid")
      elseif type(message) ~= "string" then
        table.insert(errors, "initial_state.diagnostics[" .. i .. "].message must be a string")
      else
        table.insert(normalized, { lnum = lnum, col = col, severity = severity, message = message })
      end
    end
  end
  return normalized
end

local function validate_splits(splits, errors)
  if splits == nil then
    return nil
  end
  if type(splits) ~= "table" then
    table.insert(errors, "initial_state.splits must be a list")
    return nil
  end
  local normalized = {}
  for i, item in ipairs(splits) do
    if type(item) ~= "table" then
      table.insert(errors, "initial_state.splits[" .. i .. "] must be a table")
    else
      local dir = item.direction or "vertical"
      if dir ~= "vertical" and dir ~= "horizontal" then
        table.insert(errors, "initial_state.splits[" .. i .. "].direction must be 'vertical' or 'horizontal'")
      elseif not is_string_array(item.lines, false) then
        table.insert(errors, "initial_state.splits[" .. i .. "].lines must be a non-empty string array")
      else
        table.insert(normalized, {
          direction = dir,
          lines = copy_array(item.lines),
        })
      end
    end
  end
  return normalized
end

local function validate_scoring(scoring, errors)
  if scoring == nil then
    return nil
  end
  if type(scoring) ~= "table" then
    table.insert(errors, "scoring must be a table")
    return nil
  end

  local normalized = {}

  if scoring.weights ~= nil then
    if type(scoring.weights) ~= "table" then
      table.insert(errors, "scoring.weights must be a table")
    else
      local weights = {}
      local total = 0
      for _, key in ipairs({ "outcome", "operation", "precision", "efficiency" }) do
        local v = scoring.weights[key]
        if v ~= nil then
          if type(v) ~= "number" or v < 0 then
            table.insert(errors, "scoring.weights." .. key .. " must be a number >= 0")
          else
            weights[key] = v
            total = total + v
          end
        end
      end
      if total <= 0 then
        table.insert(errors, "scoring.weights must sum to a positive number")
      else
        normalized.weights = weights
      end
    end
  end

  if scoring.expected_operation_count ~= nil then
    local n = scoring.expected_operation_count
    if type(n) ~= "number" or math.floor(n) ~= n or n < 1 then
      table.insert(errors, "scoring.expected_operation_count must be an integer >= 1")
    else
      normalized.expected_operation_count = n
    end
  end

  if scoring.expected_buffer_mutations ~= nil then
    local n = scoring.expected_buffer_mutations
    if type(n) ~= "number" or math.floor(n) ~= n or n < 0 then
      table.insert(errors, "scoring.expected_buffer_mutations must be an integer >= 0")
    else
      normalized.expected_buffer_mutations = n
    end
  end

  return normalized
end

local function copy_operations(operations)
  local copied = {}
  for i = 1, #operations do
    local op = operations[i]
    local clone = {}
    for k, v in pairs(op) do
      clone[k] = v
    end
    copied[i] = clone
  end
  return copied
end

function M.validate(definition)
  if type(definition) ~= "table" then
    return false, { "exercise definition must be a table" }
  end

  local errors = {}

  if not is_non_empty_string(definition.id) then
    table.insert(errors, "id must be a non-empty string")
  end
  if not is_non_empty_string(definition.title) then
    table.insert(errors, "title must be a non-empty string")
  end
  if definition.description ~= nil and type(definition.description) ~= "string" then
    table.insert(errors, "description must be a string")
  end

  local evaluation_mode = definition.evaluation_mode or "outcome"
  if not VALID_EVALUATION_MODES[evaluation_mode] then
    table.insert(errors, "evaluation_mode must be 'outcome', 'skill', or 'workflow'")
  end

  local pack = nil
  if definition.pack ~= nil then
    if not is_non_empty_string(definition.pack) then
      table.insert(errors, "pack must be a non-empty string")
    else
      pack = definition.pack
    end
  end

  local stage = definition.stage or "native"
  if not VALID_STAGES[stage] then
    table.insert(errors, "stage must be native, user_config, automation, or custom")
  end

  local topic = definition.topic or "general"
  if not is_non_empty_string(topic) then
    table.insert(errors, "topic must be a non-empty string")
  end

  local kind = definition.kind or "focused"
  if not VALID_EXERCISE_KINDS[kind] then
    table.insert(errors, "kind must be focused, applied, combined, challenge, or review")
  end

  local difficulty = definition.difficulty or 1
  if type(difficulty) ~= "number" or math.floor(difficulty) ~= difficulty or difficulty < 1 or difficulty > 5 then
    table.insert(errors, "difficulty must be an integer between 1 and 5")
  end

  local skills = {}
  if definition.skills ~= nil then
    if not is_string_array(definition.skills, true) then
      table.insert(errors, "skills must be an array of strings")
    else
      skills = copy_array(definition.skills)
    end
  end

  local hints = {}
  if definition.hints ~= nil then
    if not is_string_array(definition.hints, true) then
      table.insert(errors, "hints must be an array of strings")
    else
      hints = copy_array(definition.hints)
    end
  end

  local initial = definition.initial_state
  local initial_lines = nil
  local initial_cursor = { 1, 0 }
  local initial_mode = "n"
  local initial_win_options = nil
  local initial_buf_options = nil
  local initial_quickfix = nil
  local initial_loclist = nil
  local initial_loclist_idx = nil
  local initial_alternate_buffer = nil
  local initial_diagnostics = nil
  local initial_isolated_tab = false
  local initial_splits = nil
  local initial_tabs = nil
  if type(initial) ~= "table" then
    table.insert(errors, "initial_state must be a table")
  else
    if not is_string_array(initial.lines, false) then
      table.insert(errors, "initial_state.lines must be a non-empty string array")
    else
      initial_lines = copy_array(initial.lines)
    end
    if initial.cursor ~= nil then
      validate_cursor(initial.cursor, initial_lines and #initial_lines or nil, "initial_state.cursor", errors)
      if type(initial.cursor) == "table" and #initial.cursor == 2 then
        initial_cursor = { initial.cursor[1], initial.cursor[2] }
      end
    end
    if initial.mode ~= nil then
      if not is_non_empty_string(initial.mode) then
        table.insert(errors, "initial_state.mode must be a non-empty string")
      else
        initial_mode = initial.mode
      end
    end
    initial_win_options = validate_scoped_options(
      initial.window_options,
      ALLOWED_WINDOW_OPTIONS,
      "initial_state.window_options",
      errors
    )
    initial_buf_options = validate_scoped_options(
      initial.buffer_options,
      ALLOWED_BUFFER_OPTIONS,
      "initial_state.buffer_options",
      errors
    )
    initial_quickfix = validate_location_items(initial.quickfix, initial_lines and #initial_lines or nil, "initial_state.quickfix", errors)
    initial_loclist = validate_location_items(initial.loclist, initial_lines and #initial_lines or nil, "initial_state.loclist", errors)
    if initial.loclist_idx ~= nil then
      local idx = initial.loclist_idx
      if initial.loclist == nil then
        table.insert(errors, "initial_state.loclist_idx requires initial_state.loclist")
      elseif type(idx) ~= "number" or math.floor(idx) ~= idx or idx < 1 or (initial_loclist and idx > #initial_loclist) then
        table.insert(errors, "initial_state.loclist_idx must be within loclist bounds")
      else
        initial_loclist_idx = idx
      end
    end
    initial_alternate_buffer = validate_alternate_buffer(initial.alternate_buffer, errors)
    initial_diagnostics = validate_diagnostics(initial.diagnostics, initial_lines and #initial_lines or nil, errors)
    if initial.isolated_tab ~= nil then
      if type(initial.isolated_tab) ~= "boolean" then
        table.insert(errors, "initial_state.isolated_tab must be a boolean")
      else
        initial_isolated_tab = initial.isolated_tab
      end
    end
    initial_splits = validate_splits(initial.splits, errors)
    initial_tabs = validate_tabs(initial.tabs, errors)
    if initial_tabs ~= nil and not initial_isolated_tab then
      initial_isolated_tab = true
    end
  end

  local target = definition.target_state
  local target_lines = nil
  local target_cursor = nil
  local target_mode = "n"
  local target_fold_closed_at = nil
  local target_fold_open_at = nil
  local target_window_count = nil
  local target_active_window_lines = nil
  local target_active_buffer_lines = nil
  local target_tab_count = nil
  local target_active_tab_lines = nil
  if type(target) ~= "table" then
    table.insert(errors, "target_state must be a table")
  else
    if not is_string_array(target.lines, false) then
      table.insert(errors, "target_state.lines must be a non-empty string array")
    else
      target_lines = copy_array(target.lines)
    end
    if target.cursor ~= nil then
      validate_cursor(target.cursor, target_lines and #target_lines or nil, "target_state.cursor", errors)
      if type(target.cursor) == "table" and #target.cursor == 2 then
        target_cursor = { target.cursor[1], target.cursor[2] }
      end
    end
    if target.mode ~= nil then
      if not is_non_empty_string(target.mode) then
        table.insert(errors, "target_state.mode must be a non-empty string")
      else
        target_mode = target.mode
      end
    end
    if target.fold_closed_at ~= nil then
      local line = target.fold_closed_at
      if type(line) ~= "number" or math.floor(line) ~= line or line < 1 or (target_lines and line > #target_lines) then
        table.insert(errors, "target_state.fold_closed_at must be a valid line number")
      else
        target_fold_closed_at = line
      end
    end
    if target.fold_open_at ~= nil then
      local line = target.fold_open_at
      if type(line) ~= "number" or math.floor(line) ~= line or line < 1 or (target_lines and line > #target_lines) then
        table.insert(errors, "target_state.fold_open_at must be a valid line number")
      else
        target_fold_open_at = line
      end
    end
    if target.window_count ~= nil then
      local n = target.window_count
      if type(n) ~= "number" or math.floor(n) ~= n or n < 1 then
        table.insert(errors, "target_state.window_count must be an integer >= 1")
      else
        target_window_count = n
      end
    end
    if target.active_window_lines ~= nil then
      if not is_string_array(target.active_window_lines, false) then
        table.insert(errors, "target_state.active_window_lines must be a non-empty string array")
      else
        target_active_window_lines = copy_array(target.active_window_lines)
      end
    end
    if target.active_buffer_lines ~= nil then
      if not is_string_array(target.active_buffer_lines, false) then
        table.insert(errors, "target_state.active_buffer_lines must be a non-empty string array")
      else
        target_active_buffer_lines = copy_array(target.active_buffer_lines)
      end
    end
    if target.tab_count ~= nil then
      local n = target.tab_count
      if type(n) ~= "number" or math.floor(n) ~= n or n < 1 then
        table.insert(errors, "target_state.tab_count must be an integer >= 1")
      else
        target_tab_count = n
      end
    end
    if target.active_tab_lines ~= nil then
      if not is_string_array(target.active_tab_lines, false) then
        table.insert(errors, "target_state.active_tab_lines must be a non-empty string array")
      else
        target_active_tab_lines = copy_array(target.active_tab_lines)
      end
    end
  end

  local expected_operations = {}
  if definition.expected_operations ~= nil then
    if type(definition.expected_operations) ~= "table" then
      table.insert(errors, "expected_operations must be a list")
    else
      for i = 1, #definition.expected_operations do
        validate_expected_operation(definition.expected_operations[i], "expected_operations[" .. i .. "]", errors)
      end
      expected_operations = copy_operations(definition.expected_operations)
    end
  end

  if (evaluation_mode == "skill" or evaluation_mode == "workflow") and #expected_operations == 0 then
    table.insert(errors, evaluation_mode .. " exercises require at least one expected operation")
  end

  local relevant_keys = validate_relevant_keys(definition.relevant_keys, errors)
  local scoring = validate_scoring(definition.scoring, errors)

  if #errors > 0 then
    return false, errors
  end

  return true, {
    id = definition.id,
    title = definition.title,
    description = definition.description or "",
    pack = pack,
    stage = stage,
    topic = topic,
    kind = kind,
    difficulty = difficulty,
    skills = skills,
    hints = hints,
    evaluation_mode = evaluation_mode,
    scoring = scoring,
    initial_state = {
      lines = initial_lines,
      cursor = initial_cursor,
      mode = initial_mode,
      window_options = initial_win_options,
      buffer_options = initial_buf_options,
      quickfix = initial_quickfix,
      loclist = initial_loclist,
      loclist_idx = initial_loclist_idx,
      alternate_buffer = initial_alternate_buffer,
      diagnostics = initial_diagnostics,
      isolated_tab = initial_isolated_tab,
      splits = initial_splits,
      tabs = initial_tabs,
    },
    target_state = {
      lines = target_lines,
      cursor = target_cursor,
      mode = target_mode,
      fold_closed_at = target_fold_closed_at,
      fold_open_at = target_fold_open_at,
      window_count = target_window_count,
      active_window_lines = target_active_window_lines,
      active_buffer_lines = target_active_buffer_lines,
      tab_count = target_tab_count,
      active_tab_lines = target_active_tab_lines,
    },
    expected_operations = expected_operations,
    relevant_keys = relevant_keys,
  }
end

return M

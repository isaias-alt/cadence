local scoring = require("cadence.evaluation.scoring")

local M = {}

local function lines_equal(actual, expected)
  if type(actual) ~= "table" or type(expected) ~= "table" then
    return false
  end
  if #actual ~= #expected then
    return false
  end
  for i = 1, #expected do
    if actual[i] ~= expected[i] then
      return false
    end
  end
  return true
end

local function cursor_equal(actual, expected)
  if type(actual) ~= "table" or type(expected) ~= "table" then
    return false
  end
  return actual[1] == expected[1] and actual[2] == expected[2]
end

local function canonical_key(key)
  if type(key) ~= "string" then
    return key
  end
  if key == "<C-6>" or key == "<c-6>" or key == "<c-^>" or key == "<C-^>" then
    return "<C-^>"
  end
  local ctrl = key:match("^<[cC]%-(%a)>$")
  if ctrl then
    local upper = ctrl:upper()
    if upper == "I" then
      return "<Tab>"
    end
    return "<C-" .. upper .. ">"
  end
  return key
end

local function canonical_visual_mode(mode)
  if mode == "<C-v>" or mode == "<C-V>" then
    return "\22"
  end
  return mode
end

local function operation_matches(observed, expected)
  if expected.kind == "dot_repeat" then
    if observed.kind ~= "dot_repeat" and observed.via_dot ~= true then
      return false
    end
    if expected.operator ~= nil and observed.operator ~= expected.operator then
      return false
    end
    return true
  end

  if expected.kind == "register_op" then
    local is_reg_capable = observed.kind == "register_op"
      or observed.kind == "operator_motion"
      or observed.kind == "operator_text_object"
      or observed.kind == "visual_operator"
    if not is_reg_capable then
      return false
    end
    if expected.operator ~= nil and observed.operator ~= expected.operator then
      return false
    end
    if expected.register ~= nil and observed.register ~= expected.register then
      return false
    end
    return true
  end

  if observed.kind ~= expected.kind then
    return false
  end
  if expected.kind == "motion" then
    if canonical_key(observed.key) ~= canonical_key(expected.key) then
      return false
    end
    if expected.count ~= nil and observed.count ~= expected.count then
      return false
    end
    return true
  end
  if expected.kind == "operator_motion" then
    if observed.operator ~= expected.operator or observed.motion ~= expected.motion then
      return false
    end
    if expected.count ~= nil and observed.count ~= expected.count then
      return false
    end
    return true
  end
  if expected.kind == "operator_text_object" then
    return observed.operator == expected.operator and observed.text_object == expected.text_object
  end
  if expected.kind == "visual_operator" then
    if observed.operator ~= expected.operator then
      return false
    end
    if expected.visual_mode ~= nil and canonical_visual_mode(observed.visual_mode) ~= canonical_visual_mode(expected.visual_mode) then
      return false
    end
    if expected.text_object ~= nil then
      return observed.text_object == expected.text_object
    end
    return true
  end
  if expected.kind == "ex_command" then
    return type(observed.cmdline) == "string" and observed.cmdline:find(expected.pattern) ~= nil
  end
  if expected.kind == "search" then
    if expected.direction ~= nil and observed.direction ~= expected.direction then
      return false
    end
    if expected.pattern ~= nil and observed.pattern ~= expected.pattern then
      return false
    end
    return true
  end
  if expected.kind == "replace_char" then
    if expected.char ~= nil and observed.char ~= expected.char then
      return false
    end
    return true
  end
  if expected.kind == "mark_set" then
    if expected.mark ~= nil and observed.mark ~= expected.mark then
      return false
    end
    return true
  end
  if expected.kind == "mark_jump" then
    if expected.mark ~= nil and observed.mark ~= expected.mark then
      return false
    end
    if expected.style ~= nil and observed.style ~= expected.style then
      return false
    end
    return true
  end
  if expected.kind == "insert_entry" then
    if expected.key ~= nil and observed.key ~= expected.key then
      return false
    end
    return true
  end
  if expected.kind == "macro_record" or expected.kind == "macro_exec" then
    if expected.register ~= nil and observed.register ~= expected.register then
      return false
    end
    return true
  end
  if expected.kind == "fold_op" then
    if expected.key ~= nil and observed.key ~= expected.key then
      return false
    end
    return true
  end
  if expected.kind == "diagnostic_jump" then
    if expected.direction ~= nil and observed.direction ~= expected.direction then
      return false
    end
    return true
  end
  if expected.kind == "window_op" then
    if expected.key ~= nil and canonical_key(observed.key) ~= canonical_key(expected.key) then
      return false
    end
    return true
  end
  if expected.kind == "undo" or expected.kind == "redo" then
    return true
  end
  return false
end

local function match_expected_operations(observed_ops, expected_ops)
  local matched = {}
  local all_matched = true
  for _, expected in ipairs(expected_ops) do
    local found = nil
    for _, observed in ipairs(observed_ops) do
      if operation_matches(observed, expected) then
        found = observed
        break
      end
    end
    if found then
      table.insert(matched, found)
    else
      all_matched = false
    end
  end
  return all_matched, matched
end

local function match_workflow_operations(observed_ops, expected_ops)
  local matched = {}
  local cursor = 1
  for _, expected in ipairs(expected_ops) do
    local found = nil
    for i = cursor, #observed_ops do
      if operation_matches(observed_ops[i], expected) then
        found = observed_ops[i]
        cursor = i + 1
        break
      end
    end
    if found then
      table.insert(matched, found)
    else
      return false, matched
    end
  end
  return true, matched
end

local function build_feedback(status, outcome, operation_status, confidence, reasons, in_order)
  local messages = {}

  if not outcome.buf_valid then
    table.insert(messages, "Exercise buffer is no longer valid.")
    return messages
  end

  if not outcome.lines_match then
    table.insert(messages, "Final buffer content does not match the target state.")
  end
  if outcome.cursor_match == false then
    table.insert(messages, "Final cursor position does not match the target position.")
  end
  if outcome.mode_match == false then
    table.insert(messages, "Final editor mode does not match the expected mode.")
  end
  if outcome.fold_match == false then
    table.insert(messages, "Final fold state does not match the target fold state.")
  end
  if outcome.window_match == false then
    table.insert(messages, "Final window layout or active split does not match the target state.")
  end
  if outcome.buffer_match == false then
    table.insert(messages, "Active buffer content does not match the target buffer.")
  end
  if outcome.tab_match == false then
    table.insert(messages, "Final tab layout or active tab does not match the target state.")
  end

  if status == "successful" then
    if confidence == "high" then
      table.insert(messages, "Target state achieved with expected operation.")
    else
      table.insert(messages, "Target state achieved; operation attribution relied on inferred evidence.")
    end
  elseif status == "partially_successful" then
    if in_order == false then
      table.insert(messages, "Target state achieved, but workflow operations were not performed in the required sequence.")
    else
      table.insert(messages, "Target state achieved, but the expected operation was not observed.")
    end
  elseif status == "inconclusive" then
    table.insert(messages, "Target state achieved, but operation attribution is inconclusive due to low evidence confidence.")
  elseif operation_status == "matched" then
    table.insert(messages, "Expected operation was observed, but the final state is incorrect.")
  end

  if confidence ~= "high" and #reasons > 0 then
    table.insert(messages, "Evidence limitations: " .. table.concat(reasons, ", ") .. ".")
  end

  return messages
end

function M.matches_target_state(exercise, final_snapshot)
  local target = exercise.target_state
  local buf_valid = final_snapshot ~= nil and final_snapshot.buf_valid ~= false
  local lines_match = buf_valid and lines_equal(final_snapshot.lines, target.lines) or false
  local cursor_match = nil
  if target.cursor ~= nil then
    cursor_match = buf_valid and cursor_equal(final_snapshot.cursor, target.cursor) or false
  end
  local mode_match = nil
  if target.mode ~= nil then
    mode_match = buf_valid and final_snapshot.mode == target.mode or false
  end

  local fold_match = nil
  if target.fold_closed_at ~= nil or target.fold_open_at ~= nil then
    local closed_lines = final_snapshot and final_snapshot.folds and final_snapshot.folds.closed_lines or {}
    local closed_ok = target.fold_closed_at == nil or closed_lines[target.fold_closed_at] == true
    local open_ok = target.fold_open_at == nil or closed_lines[target.fold_open_at] ~= true
    fold_match = buf_valid and closed_ok and open_ok
  end

  local window_match = nil
  if target.window_count ~= nil or target.active_window_lines ~= nil then
    local wins = final_snapshot and final_snapshot.windows or nil
    local count_ok = target.window_count == nil or (wins ~= nil and wins.count == target.window_count)
    local active_ok = target.active_window_lines == nil
      or (wins ~= nil and lines_equal(wins.active_lines, target.active_window_lines))
    window_match = buf_valid and count_ok and active_ok
  end

  local buffer_match = nil
  if target.active_buffer_lines ~= nil then
    local active_lines = final_snapshot and final_snapshot.active_buffer_lines or nil
    buffer_match = buf_valid and lines_equal(active_lines, target.active_buffer_lines)
  end

  local tab_match = nil
  if target.tab_count ~= nil or target.active_tab_lines ~= nil then
    local tabs = final_snapshot and final_snapshot.tabs or nil
    local count_ok = target.tab_count == nil or (tabs ~= nil and tabs.count == target.tab_count)
    local active_ok = target.active_tab_lines == nil
      or (tabs ~= nil and lines_equal(tabs.active_lines, target.active_tab_lines))
    tab_match = buf_valid and count_ok and active_ok
  end

  local outcome_correct = buf_valid
    and lines_match
    and (cursor_match ~= false)
    and (mode_match ~= false)
    and (fold_match ~= false)
    and (window_match ~= false)
    and (buffer_match ~= false)
    and (tab_match ~= false)

  local outcome = {
    buf_valid = buf_valid,
    correct = outcome_correct,
    lines_match = lines_match,
    cursor_match = cursor_match,
    mode_match = mode_match,
    fold_match = fold_match,
    window_match = window_match,
    buffer_match = buffer_match,
    tab_match = tab_match,
    expected_lines = target.lines,
    actual_lines = final_snapshot and final_snapshot.lines or {},
    expected_cursor = target.cursor,
    actual_cursor = final_snapshot and final_snapshot.cursor or nil,
    expected_mode = target.mode,
    actual_mode = final_snapshot and final_snapshot.mode or nil,
  }

  return outcome_correct, outcome
end

function M.evaluate(exercise, initial_snapshot, final_snapshot, evidence_summary)
  local summary = evidence_summary or {
    operations = {},
    stats = {
      key_events = 0,
      buffer_mutations = 0,
      undo_count = 0,
      external_mutations = 0,
      opaque_callbacks = 0,
      inferred_operations = 0,
      left_exercise_buf = false,
    },
    conflicts = {},
    confidence = "low",
    confidence_reasons = { "missing_evidence" },
  }

  local outcome_correct, outcome = M.matches_target_state(exercise, final_snapshot)

  local operation_status = "not_required"
  local matched_operations = {}
  local in_order = nil

  if exercise.evaluation_mode == "workflow" and #exercise.expected_operations > 0 then
    local seq_matched, found = match_workflow_operations(summary.operations, exercise.expected_operations)
    matched_operations = found
    in_order = seq_matched
    if seq_matched then
      operation_status = "matched"
    elseif summary.confidence == "low" then
      operation_status = "inconclusive"
    else
      operation_status = "unmatched"
    end
  elseif exercise.evaluation_mode == "skill" and #exercise.expected_operations > 0 then
    local all_matched, found = match_expected_operations(summary.operations, exercise.expected_operations)
    matched_operations = found
    if all_matched then
      operation_status = "matched"
    elseif summary.confidence == "low" then
      operation_status = "inconclusive"
    else
      operation_status = "unmatched"
    end
  end

  local status = "unsuccessful"
  if outcome_correct then
    if operation_status == "not_required" or operation_status == "matched" then
      status = "successful"
    elseif operation_status == "inconclusive" then
      status = "inconclusive"
    else
      status = "partially_successful"
    end
  end

  local operation = {
    status = operation_status,
    in_order = in_order,
    expected = exercise.expected_operations,
    matched_operations = matched_operations,
  }

  local precision = {
    undo_count = summary.stats.undo_count,
    external_mutations = summary.stats.external_mutations,
    buffer_mutations = summary.stats.buffer_mutations,
    initial_lines_count = initial_snapshot and initial_snapshot.lines and #initial_snapshot.lines or 0,
  }

  local score = scoring.score(exercise, outcome, operation, precision, summary)

  return {
    exercise_id = exercise.id,
    status = status,
    score = score,
    outcome = outcome,
    operation = operation,
    precision = precision,
    evidence_confidence = summary.confidence,
    confidence_reasons = summary.confidence_reasons,
    evidence_summary = summary,
    feedback = build_feedback(status, outcome, operation_status, summary.confidence, summary.confidence_reasons, in_order),
  }
end

return M

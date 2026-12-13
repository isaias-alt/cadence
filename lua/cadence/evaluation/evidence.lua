local M = {}

local CONFIDENCE_RANK = {
  high = 3,
  medium = 2,
  low = 1,
}

local SINGLE_MOTIONS = {
  h = true,
  j = true,
  k = true,
  l = true,
  w = true,
  W = true,
  b = true,
  B = true,
  e = true,
  E = true,
  ["0"] = true,
  ["^"] = true,
  ["$"] = true,
  G = true,
  ["{"] = true,
  ["}"] = true,
  [";"] = true,
  [","] = true,
  n = true,
  N = true,
  ["*"] = true,
  ["#"] = true,
  H = true,
  M = true,
  L = true,
  ["<C-D>"] = true,
  ["<C-U>"] = true,
  ["<C-F>"] = true,
  ["<C-B>"] = true,
  ["<C-O>"] = true,
  ["<Tab>"] = true,
  ["<C-^>"] = true,
}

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

local TWO_KEY_MOTION_PREFIXES = {
  g = true,
  f = true,
  F = true,
  t = true,
  T = true,
}

local G_MOTIONS = {
  g = true,
  e = true,
  E = true,
  ["_"] = true,
  ["0"] = true,
  ["^"] = true,
  ["$"] = true,
  j = true,
  k = true,
  ["*"] = true,
  ["#"] = true,
  [";"] = true,
  [","] = true,
  t = true,
  T = true,
}

local VISUAL_MODES = {
  v = true,
  V = true,
  ["\22"] = true,
}

local VISUAL_NON_YANK_OPS = {
  [">"] = true,
  ["<"] = true,
  ["="] = true,
  U = true,
  u = true,
  ["~"] = true,
}

local INSERT_ENTRY_KEYS = {
  i = true,
  I = true,
  a = true,
  A = true,
  o = true,
  O = true,
  s = true,
  S = true,
  C = true,
}

local FOLD_SUFFIX_KEYS = {
  a = true,
  c = true,
  o = true,
  M = true,
  R = true,
  d = true,
}

local BUILTIN_DIAGNOSTIC_KEYS = {
  ["]d"] = "next",
  ["[d"] = "prev",
}

local function is_operator_pending_mode(mode)
  return type(mode) == "string" and mode:sub(1, 2) == "no"
end

local function is_opaque_key(key)
  if type(key) ~= "string" then
    return false
  end
  if key:sub(1, 3) == "<t_" or key:sub(1, 4) == "<80>" or key:find("Lua", 1, true) then
    return true
  end
  return false
end

local function strip_leading_counts(keys)
  local start_index = 1
  while start_index <= #keys do
    local k = keys[start_index]
    if start_index == 1 and k:match("^[1-9]$") then
      start_index = start_index + 1
    elseif start_index > 1 and k:match("^[0-9]$") then
      start_index = start_index + 1
    else
      break
    end
  end
  local result = {}
  for i = start_index, #keys do
    table.insert(result, keys[i])
  end
  return result
end

local function extract_text_object(keys)
  local filtered = strip_leading_counts(keys)
  if #filtered == 2 and (filtered[1] == "i" or filtered[1] == "a") then
    return filtered[1] .. filtered[2]
  end
  return nil
end

local function copy_conflicts(conflicts)
  local copied = {}
  if type(conflicts) ~= "table" then
    return copied
  end
  for i = 1, #conflicts do
    local item = conflicts[i]
    local clone = {}
    for k, v in pairs(item) do
      clone[k] = v
    end
    copied[i] = clone
  end
  return copied
end

local function build_declared_index(semantic_mappings)
  local index = {}
  if type(semantic_mappings) ~= "table" then
    return index
  end
  for _, item in ipairs(semantic_mappings) do
    if type(item) == "table" and type(item.mode) == "string" and type(item.lhs) == "string" and type(item.operation) == "table" then
      index[item.mode .. ":" .. item.lhs] = item
    end
  end
  return index
end

local function clone_declared_operation(declaration, typed)
  local op = {}
  for k, v in pairs(declaration.operation) do
    op[k] = v
  end
  op.certainty = "declared"
  op.via_declared_mapping = typed
  return op
end

function M.analyze(raw_events, conflicts, semantic_mappings)
  local events = raw_events or {}
  local conflict_list = copy_conflicts(conflicts)
  local declared_index = build_declared_index(semantic_mappings)

  local operations = {}
  local confidence = "high"
  local reason_set = {}
  local confidence_reasons = {}

  local stats = {
    key_events = 0,
    buffer_mutations = 0,
    undo_count = 0,
    external_mutations = 0,
    opaque_callbacks = 0,
    declared_callbacks = 0,
    inferred_operations = 0,
    left_exercise_buf = false,
  }

  local function degrade_confidence(level, reason)
    if CONFIDENCE_RANK[level] < CONFIDENCE_RANK[confidence] then
      confidence = level
    end
    if reason and not reason_set[reason] then
      reason_set[reason] = true
      table.insert(confidence_reasons, reason)
    end
  end

  for _, conflict in ipairs(conflict_list) do
    local lookup_key = conflict.mode .. ":" .. (conflict.normalized_lhs or conflict.lhs or "")
    if conflict.kind == "opaque_lua_callback" then
      if declared_index[lookup_key] then
        conflict.declared = true
      else
        degrade_confidence("low", "opaque_keymap_conflict")
      end
    elseif conflict.kind == "rhs_map" or conflict.kind == "expr_map" then
      degrade_confidence("medium", "mapped_rhs_conflict")
    end
  end

  local pending_op = nil
  local pending_visual = nil
  local visual_block_insert = false
  local pending_motion_prefix = nil
  local pending_count = ""
  local pending_replace_char = false
  local pending_replace_candidate = nil
  local pending_mark_set = false
  local pending_mark_jump_style = nil
  local pending_fold_prefix = false
  local pending_win_prefix = false
  local pending_dot_emit = false
  local last_normal_insert_key = nil
  local active_macro_rec = ""
  local active_macro_exec = ""
  local suppress_builtin_jump_keys = false
  local expecting_register = false
  local selected_register = nil
  local blackhole_pending = false
  local dot_active = false
  local active_mapping_typed = nil
  local input_credit = false
  local opaque_active = false
  local last_attributed_tick = nil

  local function finalize_pending_op(next_mode)
    if not pending_op then
      return
    end
    local op = pending_op
    pending_op = nil

    if op.aborted or #op.keys == 0 then
      return
    end
    if not op.saw_yank and not op.saw_bytes and next_mode ~= "i" then
      return
    end

    local certainty = "direct"
    if op.had_blackhole and not op.saw_yank then
      certainty = "inferred"
      stats.inferred_operations = stats.inferred_operations + 1
      degrade_confidence("medium", "blackhole_operator_inferred")
    elseif op.via_dot then
      certainty = "inferred"
      stats.inferred_operations = stats.inferred_operations + 1
      degrade_confidence("medium", "dot_repeat_inferred")
    end

    if op.via_dot then
      pending_dot_emit = false
    end

    local text_object = extract_text_object(op.keys)
    if text_object then
      table.insert(operations, {
        kind = "operator_text_object",
        operator = op.operator,
        text_object = text_object,
        register = op.register or "",
        count = op.count,
        certainty = certainty,
        via_mapping = op.via_mapping,
        via_dot = op.via_dot,
        via_macro = op.via_macro,
      })
    else
      local motion_keys = strip_leading_counts(op.keys)
      table.insert(operations, {
        kind = "operator_motion",
        operator = op.operator,
        motion = table.concat(motion_keys),
        register = op.register or "",
        count = op.count,
        certainty = certainty,
        via_mapping = op.via_mapping,
        via_dot = op.via_dot,
        via_macro = op.via_macro,
      })
    end
  end

  for _, ev in ipairs(events) do
    if ev.kind == "focus_change" then
      if ev.in_exercise_buf == false then
        stats.left_exercise_buf = true
        pending_visual = nil
        visual_block_insert = false
      end
    elseif ev.kind == "undo_change" then
      if ev.to_seq < ev.from_seq then
        stats.undo_count = stats.undo_count + 1
        table.insert(operations, {
          kind = "undo",
          certainty = "direct",
        })
      elseif ev.to_seq > ev.from_seq and ev.from_seq_last ~= nil and ev.to_seq_last == ev.from_seq_last then
        table.insert(operations, {
          kind = "redo",
          certainty = "direct",
        })
      end
    elseif ev.kind == "cmdline_leave" then
      if ev.in_exercise_buf ~= false and ev.abort == false then
        input_credit = true
        opaque_active = false
        if ev.cmdtype == ":" then
          table.insert(operations, {
            kind = "ex_command",
            cmdline = ev.cmdline,
            certainty = "direct",
          })
        elseif ev.cmdtype == "/" or ev.cmdtype == "?" then
          table.insert(operations, {
            kind = "search",
            direction = ev.cmdtype,
            pattern = ev.cmdline,
            certainty = "direct",
          })
        end
      end
    elseif ev.kind == "mode_changed" then
      if ev.in_exercise_buf ~= false and not ev.in_ex_normal then
        if is_operator_pending_mode(ev.to) then
          pending_motion_prefix = nil
          pending_replace_char = false
          local op_count = pending_count ~= "" and tonumber(pending_count) or nil
          pending_count = ""
          pending_op = {
            operator = ev.operator,
            register = selected_register or "",
            count = op_count,
            keys = {},
            had_blackhole = blackhole_pending,
            via_dot = dot_active,
            via_macro = nil,
            via_mapping = active_mapping_typed,
            saw_yank = false,
            saw_bytes = false,
            aborted = false,
          }
          selected_register = nil
          blackhole_pending = false
        elseif is_operator_pending_mode(ev.from) and not is_operator_pending_mode(ev.to) then
          finalize_pending_op(ev.to)
        end

        if VISUAL_MODES[ev.to] then
          pending_motion_prefix = nil
          pending_replace_char = false
          pending_count = ""
          pending_visual = { mode = ev.to, keys = {}, saw_bytes = false, emitted = false }
        elseif VISUAL_MODES[ev.from] and not VISUAL_MODES[ev.to] then
          if ev.from == "\22" and ev.to == "i" then
            visual_block_insert = true
          end
          if pending_visual and not pending_visual.emitted then
            local last_key = pending_visual.keys[#pending_visual.keys]
            if ev.from == "\22" and ev.to == "i" and (last_key == "I" or last_key == "A") then
              table.insert(operations, {
                kind = "visual_operator",
                operator = last_key,
                visual_mode = "\22",
                register = "",
                certainty = "direct",
              })
            elseif pending_visual.saw_bytes and VISUAL_NON_YANK_OPS[last_key] then
              table.insert(operations, {
                kind = "visual_operator",
                operator = last_key,
                visual_mode = pending_visual.mode,
                register = "",
                certainty = "direct",
              })
            end
          end
          pending_visual = nil
        end

        if visual_block_insert and ev.to:sub(1, 1) ~= "i" and ev.to ~= "c" then
          visual_block_insert = false
        end

        if ev.from == "n" and ev.to == "i" then
          table.insert(operations, {
            kind = "insert_entry",
            key = last_normal_insert_key or "",
            certainty = dot_active and "inferred" or "direct",
            via_mapping = active_mapping_typed,
          })
          last_normal_insert_key = nil
        end
      end
    elseif ev.kind == "text_yank" then
      if ev.in_exercise_buf ~= false then
        if pending_op then
          pending_op.saw_yank = true
          if ev.regname ~= nil then
            pending_op.register = ev.regname
          end
        elseif ev.visual and pending_visual then
          local visual_keys = {}
          for i = 1, #pending_visual.keys - 1 do
            visual_keys[i] = pending_visual.keys[i]
          end
          pending_visual.emitted = true
          table.insert(operations, {
            kind = "visual_operator",
            operator = ev.operator,
            visual_mode = pending_visual.mode,
            register = ev.regname or "",
            text_object = extract_text_object(visual_keys),
            certainty = "direct",
          })
        end
      end
    elseif ev.kind == "buffer_bytes" then
      stats.buffer_mutations = stats.buffer_mutations + 1
      if pending_op then
        pending_op.saw_bytes = true
      end
      if pending_visual then
        pending_visual.saw_bytes = true
      end
      if pending_replace_candidate then
        local candidate = pending_replace_candidate
        pending_replace_candidate = nil
        if candidate.via_dot then
          pending_dot_emit = false
        end
        table.insert(operations, {
          kind = "replace_char",
          char = candidate.char,
          certainty = candidate.via_dot and "inferred" or "direct",
          via_dot = candidate.via_dot,
          via_mapping = candidate.via_mapping,
        })
      elseif pending_dot_emit and not pending_op then
        pending_dot_emit = false
        stats.inferred_operations = stats.inferred_operations + 1
        degrade_confidence("medium", "dot_repeat_inferred")
        table.insert(operations, {
          kind = "dot_repeat",
          certainty = "inferred",
          via_dot = true,
        })
      end
      if opaque_active then
        degrade_confidence("low", "opaque_lua_callback")
      elseif input_credit or ev.in_ex_cmd or pending_visual ~= nil or visual_block_insert or (last_attributed_tick ~= nil and ev.tick == last_attributed_tick) then
        last_attributed_tick = ev.tick
        input_credit = false
      else
        stats.external_mutations = stats.external_mutations + 1
        degrade_confidence("low", "external_buffer_mutation")
        table.insert(operations, {
          kind = "external_mutation",
          certainty = "opaque",
          tick = ev.tick,
        })
      end
    elseif ev.kind == "on_key" and ev.in_exercise_buf ~= false then
      if ev.in_ex_normal and ev.typed_empty then
        input_credit = true
      else
      stats.key_events = stats.key_events + 1

      if is_opaque_key(ev.key) then
        local lookup_key = (ev.mode or "") .. ":" .. (ev.typed or "")
        local declared = declared_index[lookup_key]
        local builtin_diag = ev.mode == "n" and BUILTIN_DIAGNOSTIC_KEYS[ev.typed or ""] or nil
        pending_motion_prefix = nil
        pending_count = ""
        if declared then
          stats.declared_callbacks = stats.declared_callbacks + 1
          input_credit = true
          opaque_active = false
          suppress_builtin_jump_keys = false
          table.insert(operations, clone_declared_operation(declared, ev.typed))
        elseif builtin_diag then
          input_credit = true
          opaque_active = false
          suppress_builtin_jump_keys = true
          table.insert(operations, {
            kind = "diagnostic_jump",
            direction = builtin_diag,
            certainty = "direct",
          })
        else
          stats.opaque_callbacks = stats.opaque_callbacks + 1
          opaque_active = true
          input_credit = false
          suppress_builtin_jump_keys = false
          degrade_confidence("low", "opaque_lua_callback")
          table.insert(operations, {
            kind = "opaque_callback",
            typed = ev.typed,
            certainty = "opaque",
          })
        end
      else
        local has_typed = not ev.typed_empty and ev.typed ~= nil and ev.typed ~= ""
        if suppress_builtin_jump_keys and not has_typed then
          input_credit = true
        else
          suppress_builtin_jump_keys = false
          input_credit = true
          opaque_active = false
        if has_typed then
          dot_active = ev.mode == "n" and ev.typed == "." and ev.key == "."
          pending_dot_emit = dot_active
          if ev.mode ~= "i" and ev.mode ~= "c" and ev.typed ~= ev.key then
            active_mapping_typed = ev.typed
          else
            active_mapping_typed = nil
          end
        end

        if pending_op and ev.exec ~= nil and ev.exec ~= "" then
          pending_op.via_macro = ev.exec
        end

        local rec_reg = ev.rec or ""
        if rec_reg ~= "" then
          if active_macro_rec == "" then
            active_macro_rec = rec_reg
          end
          if ev.mode == "n" and ev.key == "q" then
            table.insert(operations, {
              kind = "macro_record",
              register = active_macro_rec,
              certainty = "direct",
            })
            active_macro_rec = ""
          end
        elseif active_macro_rec ~= "" then
          table.insert(operations, {
            kind = "macro_record",
            register = active_macro_rec,
            certainty = "direct",
          })
          active_macro_rec = ""
        end

        local exec_reg = ev.exec or ""
        if exec_reg ~= "" then
          if active_macro_exec == "" then
            active_macro_exec = exec_reg
            table.insert(operations, {
              kind = "macro_exec",
              register = exec_reg,
              certainty = "direct",
            })
          end
        else
          active_macro_exec = ""
        end

        if pending_replace_char and (ev.mode == "R" or ev.mode == "n") then
          pending_replace_char = false
          pending_count = ""
          if ev.key ~= "<Esc>" and ev.key ~= "<C-c>" then
            pending_replace_candidate = {
              char = ev.key,
              via_dot = dot_active,
              via_mapping = active_mapping_typed,
            }
          end
        elseif is_operator_pending_mode(ev.mode) and pending_op then
          if ev.key == "<Esc>" or ev.key == "<C-c>" then
            pending_op.aborted = true
          else
            table.insert(pending_op.keys, ev.key)
          end
        elseif VISUAL_MODES[ev.mode] and pending_visual then
          table.insert(pending_visual.keys, ev.key)
        elseif ev.mode == "n" then
          if expecting_register then
            expecting_register = false
            selected_register = ev.key
            blackhole_pending = ev.key == "_"
          elseif pending_mark_set then
            pending_mark_set = false
            pending_count = ""
            if ev.key ~= "<Esc>" and ev.key ~= "<C-c>" then
              table.insert(operations, {
                kind = "mark_set",
                mark = ev.key,
                certainty = "direct",
              })
            end
          elseif pending_mark_jump_style then
            local style = pending_mark_jump_style
            pending_mark_jump_style = nil
            pending_count = ""
            if ev.key ~= "<Esc>" and ev.key ~= "<C-c>" then
              table.insert(operations, {
                kind = "mark_jump",
                style = style,
                mark = ev.key,
                certainty = "direct",
              })
            end
          elseif pending_win_prefix then
            pending_win_prefix = false
            pending_count = ""
            if ev.key ~= "<Esc>" and ev.key ~= "<C-c>" then
              table.insert(operations, {
                kind = "window_op",
                key = canonical_key(ev.key),
                certainty = "direct",
                via_mapping = active_mapping_typed,
              })
            end
          elseif pending_fold_prefix then
            pending_fold_prefix = false
            pending_count = ""
            if FOLD_SUFFIX_KEYS[ev.key] then
              table.insert(operations, {
                kind = "fold_op",
                key = "z" .. ev.key,
                certainty = "direct",
                via_mapping = active_mapping_typed,
              })
            end
          elseif pending_motion_prefix then
            local prefix = pending_motion_prefix
            pending_motion_prefix = nil
            local motion_count = pending_count ~= "" and tonumber(pending_count) or nil
            pending_count = ""
            if ev.key ~= "<Esc>" and ev.key ~= "<C-c>" then
              if prefix == "g" and ev.key == "i" then
                last_normal_insert_key = "gi"
              elseif prefix ~= "g" or G_MOTIONS[ev.key] then
                table.insert(operations, {
                  kind = "motion",
                  key = prefix .. ev.key,
                  count = motion_count,
                  certainty = dot_active and "inferred" or "direct",
                  via_mapping = active_mapping_typed,
                })
              end
            end
          elseif canonical_key(ev.key) == "<C-W>" then
            pending_win_prefix = true
            pending_count = ""
          elseif ev.key == "z" then
            pending_fold_prefix = true
            pending_count = ""
          elseif ev.key == '"' then
            expecting_register = true
            pending_count = ""
          elseif ev.key == "m" then
            pending_mark_set = true
            pending_count = ""
          elseif ev.key == "'" or ev.key == "`" then
            pending_mark_jump_style = ev.key
            pending_count = ""
          elseif ev.key == "r" then
            pending_replace_char = true
            selected_register = nil
          elseif ev.key == "p" or ev.key == "P" then
            local reg = selected_register or ""
            selected_register = nil
            blackhole_pending = false
            pending_count = ""
            table.insert(operations, {
              kind = "register_op",
              operator = ev.key,
              register = reg,
              certainty = dot_active and "inferred" or "direct",
              via_mapping = active_mapping_typed,
            })
          elseif INSERT_ENTRY_KEYS[ev.key] then
            last_normal_insert_key = ev.key
            pending_count = ""
          elseif pending_count == "" and ev.key:match("^[1-9]$") then
            pending_count = ev.key
          elseif pending_count ~= "" and ev.key:match("^[0-9]$") then
            pending_count = pending_count .. ev.key
          elseif TWO_KEY_MOTION_PREFIXES[ev.key] then
            pending_motion_prefix = ev.key
          elseif SINGLE_MOTIONS[canonical_key(ev.key)] then
            local motion_count = pending_count ~= "" and tonumber(pending_count) or nil
            pending_count = ""
            table.insert(operations, {
              kind = "motion",
              key = canonical_key(ev.key),
              count = motion_count,
              certainty = dot_active and "inferred" or "direct",
              via_mapping = active_mapping_typed,
            })
          elseif ev.key == "<Esc>" or ev.key == "<C-c>" then
            pending_count = ""
            pending_motion_prefix = nil
          end
        end
        end
      end
      end
    end
  end

  return {
    operations = operations,
    stats = stats,
    conflicts = conflict_list,
    confidence = confidence,
    confidence_reasons = confidence_reasons,
  }
end

return M

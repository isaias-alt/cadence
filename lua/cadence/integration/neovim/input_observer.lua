local M = {}

local instance_counter = 0

local function is_operator_pending(mode)
  return type(mode) == "string" and mode:sub(1, 2) == "no"
end

local function read_undo_state(buf)
  if vim.api.nvim_get_current_buf() == buf then
    local ok, tree = pcall(vim.fn.undotree)
    if ok and tree then
      return { seq_cur = tree.seq_cur, seq_last = tree.seq_last }
    end
    return nil
  end
  local ok, state = pcall(vim.api.nvim_buf_call, buf, function()
    local tree = vim.fn.undotree()
    return { seq_cur = tree.seq_cur, seq_last = tree.seq_last }
  end)
  if ok then
    return state
  end
  return nil
end

function M.new()
  local active = false
  local events = {}
  local ns = nil
  local aug = nil
  local target_buf = nil
  local target_tab = nil
  local in_ex_cmd = false
  local in_ex_normal = false
  local cmdline_start_idx = nil
  local skip_next_c_to_n = false
  local last_undo_state = nil

  local observer = {}

  local function record(event)
    if not active then
      return
    end
    table.insert(events, event)
  end

  local function check_undo_transition()
    if not active or not target_buf or not vim.api.nvim_buf_is_valid(target_buf) then
      return
    end
    local current = read_undo_state(target_buf)
    if current ~= nil and last_undo_state ~= nil and current.seq_cur ~= last_undo_state.seq_cur then
      record({
        kind = "undo_change",
        from_seq = last_undo_state.seq_cur,
        to_seq = current.seq_cur,
        from_seq_last = last_undo_state.seq_last,
        to_seq_last = current.seq_last,
      })
    end
    if current ~= nil then
      last_undo_state = current
    end
  end

  local function in_scope()
    if target_tab ~= nil then
      return vim.api.nvim_tabpage_is_valid(target_tab)
        and vim.api.nvim_get_current_tabpage() == target_tab
    end
    return vim.api.nvim_get_current_buf() == target_buf
  end

  function observer:start(buf, opts)
    if active then
      self:stop()
    end

    opts = opts or {}
    local ignore_pattern = opts.ignore_cmdline_pattern or "^%s*Cadence%w*"
    local ignore_keymaps = opts.ignore_keymaps or {}

    instance_counter = instance_counter + 1
    target_buf = buf
    target_tab = opts.target_tab or nil
    events = {}
    active = true
    in_ex_cmd = false
    in_ex_normal = false
    cmdline_start_idx = nil
    skip_next_c_to_n = false
    last_undo_state = read_undo_state(buf)

    ns = vim.api.nvim_create_namespace("cadence_input_" .. tostring(instance_counter))
    aug = vim.api.nvim_create_augroup("CadenceInputObserver_" .. tostring(instance_counter), { clear = true })

    vim.on_key(function(key, typed)
      if not active or not in_scope() then
        return
      end

      check_undo_transition()
      if typed ~= "" then
        in_ex_cmd = false
        in_ex_normal = false
      elseif not in_ex_normal then
        in_ex_cmd = false
      end
      local mode = vim.api.nvim_get_mode().mode
      local key_str = vim.fn.keytrans(key or "")
      local typed_str = typed ~= nil and vim.fn.keytrans(typed) or nil

      if mode == "n" and typed_str ~= nil and ignore_keymaps[typed_str] then
        return
      end

      if mode == "n" and key_str == ":" then
        cmdline_start_idx = #events + 1
      end

      record({
        kind = "on_key",
        key = key_str,
        typed = typed_str,
        typed_empty = typed == "",
        mode = mode,
        rec = vim.fn.reg_recording(),
        exec = vim.fn.reg_executing(),
        in_ex_normal = in_ex_normal,
        in_exercise_buf = true,
      })
    end, ns)

    vim.api.nvim_create_autocmd("ModeChanged", {
      group = aug,
      callback = function(ev)
        if not active or not in_scope() then
          return
        end
        local from, to = ev.match:match("^([^:]+):(.+)$")
        if not from or not to then
          return
        end
        if skip_next_c_to_n and from == "c" and to == "n" then
          skip_next_c_to_n = false
          return
        end
        -- NOTE: vim.v.operator retains stale values outside operator-pending modes.
        local operator = (is_operator_pending(from) or is_operator_pending(to)) and vim.v.operator or ""
        record({
          kind = "mode_changed",
          from = from,
          to = to,
          operator = operator,
          in_ex_normal = in_ex_normal,
          in_exercise_buf = true,
        })
      end,
    })

    vim.api.nvim_create_autocmd("TextYankPost", {
      group = aug,
      callback = function()
        if not active or not in_scope() then
          return
        end
        local ev = vim.v.event
        record({
          kind = "text_yank",
          operator = ev.operator,
          regname = ev.regname,
          regtype = ev.regtype,
          visual = ev.visual,
          inclusive = ev.inclusive,
          in_exercise_buf = true,
        })
      end,
    })

    vim.api.nvim_create_autocmd("CmdlineLeave", {
      group = aug,
      callback = function()
        if not active then
          return
        end
        local cmdtype = vim.fn.getcmdtype()
        local cmdline = vim.fn.getcmdline()
        local abort = vim.v.event.abort

        if cmdtype == ":" and ignore_pattern and cmdline:match(ignore_pattern) then
          if cmdline_start_idx ~= nil then
            while #events >= cmdline_start_idx do
              table.remove(events)
            end
          end
          cmdline_start_idx = nil
          skip_next_c_to_n = true
          return
        end

        cmdline_start_idx = nil
        if not abort and cmdtype == ":" then
          in_ex_cmd = true
          in_ex_normal = cmdline:find("norm", 1, true) ~= nil
          vim.schedule(function()
            in_ex_cmd = false
            in_ex_normal = false
          end)
        end

        record({
          kind = "cmdline_leave",
          cmdtype = cmdtype,
          cmdline = cmdline,
          abort = abort,
          in_exercise_buf = in_scope(),
        })
      end,
    })

    vim.api.nvim_create_autocmd({ "BufEnter", "BufLeave" }, {
      group = aug,
      callback = function(ev)
        if not active or target_tab ~= nil then
          return
        end
        if ev.event == "BufLeave" and ev.buf == target_buf then
          record({ kind = "focus_change", in_exercise_buf = false })
        elseif ev.event == "BufEnter" and ev.buf == target_buf then
          record({ kind = "focus_change", in_exercise_buf = true })
        end
      end,
    })

    vim.api.nvim_create_autocmd({ "TextChanged", "TextChangedI" }, {
      group = aug,
      buffer = target_buf,
      callback = function()
        check_undo_transition()
      end,
    })

    vim.api.nvim_buf_attach(target_buf, false, {
      on_bytes = function(_, _, tick, sr, sc, _, oer, oec, _, ner, nec, _)
        if not active then
          return true
        end
        record({
          kind = "buffer_bytes",
          tick = tick,
          in_ex_cmd = in_ex_cmd,
          start_row = sr,
          start_col = sc,
          old_end_row = oer,
          old_end_col = oec,
          new_end_row = ner,
          new_end_col = nec,
        })
      end,
    })
  end

  function observer:peek_events()
    check_undo_transition()
    return events
  end

  function observer:stop()
    if not active then
      return events
    end
    check_undo_transition()
    active = false
    if ns ~= nil then
      vim.on_key(nil, ns)
      ns = nil
    end
    if aug ~= nil then
      pcall(vim.api.nvim_del_augroup_by_id, aug)
      aug = nil
    end
    target_buf = nil
    target_tab = nil
    in_ex_cmd = false
    in_ex_normal = false
    cmdline_start_idx = nil
    skip_next_c_to_n = false
    return events
  end

  return observer
end

return M

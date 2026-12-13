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
  local active_run_id = 0
  local events = {}
  local ns = nil
  local aug = nil
  local target_buf = nil
  local target_tab = nil
  local baseline_tabs = nil
  local allowed_bufs = nil
  local was_in_allowed = true
  local in_ex_cmd = false
  local in_ex_normal = false
  local cmdline_start_idx = nil
  local skip_next_c_to_n = false
  local last_undo_by_buf = {}

  local observer = {}

  local function record(event)
    if not active then
      return
    end
    table.insert(events, event)
  end

  local function is_allowed_buf(buf)
    if buf == nil then
      return false
    end
    if allowed_bufs ~= nil then
      return allowed_bufs[buf] == true
    end
    return buf == target_buf
  end

  local function in_scope()
    if baseline_tabs ~= nil then
      return not baseline_tabs[vim.api.nvim_get_current_tabpage()]
    end
    if target_tab ~= nil then
      return vim.api.nvim_tabpage_is_valid(target_tab)
        and vim.api.nvim_get_current_tabpage() == target_tab
    end
    return is_allowed_buf(vim.api.nvim_get_current_buf())
  end

  local function check_undo_transition(buf_opt)
    local buf = buf_opt or (in_scope() and vim.api.nvim_get_current_buf() or target_buf)
    if not active or not buf or not vim.api.nvim_buf_is_valid(buf) then
      return
    end
    if not is_allowed_buf(buf) then
      return
    end
    local current = read_undo_state(buf)
    local last_state = last_undo_by_buf[buf]
    if current ~= nil and last_state ~= nil and current.seq_cur ~= last_state.seq_cur then
      record({
        kind = "undo_change",
        from_seq = last_state.seq_cur,
        to_seq = current.seq_cur,
        from_seq_last = last_state.seq_last,
        to_seq_last = current.seq_last,
      })
    end
    if current ~= nil then
      last_undo_by_buf[buf] = current
    end
  end

  function observer:start(buf, opts)
    if active then
      self:stop()
    end

    opts = opts or {}
    local ignore_pattern = opts.ignore_cmdline_pattern or "^%s*Cadence%w*"
    local ignore_keymaps = opts.ignore_keymaps or {}

    instance_counter = instance_counter + 1
    local run_id = instance_counter
    active_run_id = run_id
    target_buf = buf
    target_tab = opts.target_tab or nil
    baseline_tabs = opts.baseline_tabs or nil
    allowed_bufs = {}
    if type(opts.allowed_bufs) == "table" then
      for b, flag in pairs(opts.allowed_bufs) do
        if flag and vim.api.nvim_buf_is_valid(b) then
          allowed_bufs[b] = true
        end
      end
    end
    if buf and vim.api.nvim_buf_is_valid(buf) then
      allowed_bufs[buf] = true
    end
    was_in_allowed = is_allowed_buf(vim.api.nvim_get_current_buf())
    events = {}
    active = true
    in_ex_cmd = false
    in_ex_normal = false
    cmdline_start_idx = nil
    skip_next_c_to_n = false
    last_undo_by_buf = {}
    for b, _ in pairs(allowed_bufs) do
      last_undo_by_buf[b] = read_undo_state(b)
    end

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

    vim.api.nvim_create_autocmd("BufEnter", {
      group = aug,
      callback = function(ev)
        if not active or target_tab ~= nil or baseline_tabs ~= nil then
          return
        end
        local now_in_allowed = is_allowed_buf(ev.buf)
        if not now_in_allowed and was_in_allowed then
          was_in_allowed = false
          record({ kind = "focus_change", in_exercise_buf = false })
        elseif now_in_allowed and not was_in_allowed then
          was_in_allowed = true
          record({ kind = "focus_change", in_exercise_buf = true })
        end
      end,
    })

    for watched_buf, _ in pairs(allowed_bufs) do
      vim.api.nvim_create_autocmd({ "TextChanged", "TextChangedI" }, {
        group = aug,
        buffer = watched_buf,
        callback = function()
          check_undo_transition(watched_buf)
        end,
      })

      vim.api.nvim_buf_attach(watched_buf, false, {
        on_bytes = function(_, _, tick, sr, sc, _, oer, oec, _, ner, nec, _)
          if not active or active_run_id ~= run_id then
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
    active_run_id = 0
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
    baseline_tabs = nil
    allowed_bufs = nil
    was_in_allowed = true
    last_undo_by_buf = {}
    in_ex_cmd = false
    in_ex_normal = false
    cmdline_start_idx = nil
    skip_next_c_to_n = false
    return events
  end

  return observer
end

return M

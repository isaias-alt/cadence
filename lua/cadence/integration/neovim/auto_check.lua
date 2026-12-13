local M = {}

local instance_counter = 0

function M.new(opts)
  opts = opts or {}
  local debounce_ms = opts.debounce_ms or 200
  local is_ready = opts.is_ready
  local on_match = opts.on_match
  local on_activity = opts.on_activity

  local active = false
  local aug = nil
  local ns = nil
  local timer = nil
  local scheduled_key_check = false

  local watcher = {}

  local function cancel_timer()
    if timer then
      pcall(timer.stop, timer)
      if not timer:is_closing() then
        pcall(timer.close, timer)
      end
      timer = nil
    end
  end

  local function schedule_check()
    cancel_timer()
    if not active then
      return
    end
    if on_activity then
      pcall(on_activity)
    end
    if not is_ready or not is_ready() then
      return
    end
    timer = vim.uv.new_timer()
    if not timer then
      return
    end
    timer:start(debounce_ms, 0, vim.schedule_wrap(function()
      cancel_timer()
      if not active or not is_ready then
        return
      end
      if is_ready() then
        watcher:stop()
        if on_match then
          on_match()
        end
      end
    end))
  end

  function watcher:start(buf, start_opts)
    self:stop()
    start_opts = start_opts or {}
    local target_tab = start_opts.target_tab or nil
    local baseline_tabs = start_opts.baseline_tabs or nil
    local allowed_bufs = start_opts.allowed_bufs or nil

    local valid_allowed_count = 0
    if type(allowed_bufs) == "table" then
      for b, flag in pairs(allowed_bufs) do
        if flag and vim.api.nvim_buf_is_valid(b) then
          valid_allowed_count = valid_allowed_count + 1
        end
      end
    end
    local multi_buf = valid_allowed_count > 1

    if not target_tab and not baseline_tabs and valid_allowed_count == 0 and (not buf or not vim.api.nvim_buf_is_valid(buf)) then
      return
    end

    local function in_scope()
      if baseline_tabs ~= nil then
        return not baseline_tabs[vim.api.nvim_get_current_tabpage()]
      end
      if target_tab ~= nil then
        return vim.api.nvim_tabpage_is_valid(target_tab)
          and vim.api.nvim_get_current_tabpage() == target_tab
      end
      local cur = vim.api.nvim_get_current_buf()
      if type(allowed_bufs) == "table" then
        return allowed_bufs[cur] == true
      end
      return buf ~= nil and vim.api.nvim_buf_is_valid(buf) and cur == buf
    end

    instance_counter = instance_counter + 1
    active = true
    scheduled_key_check = false
    aug = vim.api.nvim_create_augroup("CadenceAutoCheck_" .. tostring(instance_counter), { clear = true })
    ns = vim.api.nvim_create_namespace("cadence_auto_check_" .. tostring(instance_counter))

    if target_tab ~= nil or baseline_tabs ~= nil then
      vim.api.nvim_create_autocmd(
        { "CursorMoved", "TextChanged", "ModeChanged", "WinEnter", "WinNew", "WinClosed", "TabEnter", "TabNew", "TabClosed" },
        {
          group = aug,
          callback = function()
            if not active or not in_scope() then
              return
            end
            schedule_check()
          end,
        }
      )
    elseif multi_buf then
      vim.api.nvim_create_autocmd({ "CursorMoved", "TextChanged", "ModeChanged", "BufEnter" }, {
        group = aug,
        callback = function()
          if not active or not in_scope() then
            return
          end
          schedule_check()
        end,
      })
    else
      vim.api.nvim_create_autocmd({ "CursorMoved", "TextChanged" }, {
        group = aug,
        buffer = buf,
        callback = function()
          schedule_check()
        end,
      })

      vim.api.nvim_create_autocmd("ModeChanged", {
        group = aug,
        callback = function()
          if not active or not in_scope() then
            return
          end
          schedule_check()
        end,
      })
    end

    vim.on_key(function()
      if not active or not in_scope() then
        return
      end
      if scheduled_key_check then
        return
      end
      scheduled_key_check = true
      vim.schedule(function()
        scheduled_key_check = false
        if active and in_scope() then
          schedule_check()
        end
      end)
    end, ns)
  end

  function watcher:stop()
    active = false
    scheduled_key_check = false
    cancel_timer()
    if ns ~= nil then
      vim.on_key(nil, ns)
      ns = nil
    end
    if aug ~= nil then
      pcall(vim.api.nvim_del_augroup_by_id, aug)
      aug = nil
    end
  end

  return watcher
end

return M

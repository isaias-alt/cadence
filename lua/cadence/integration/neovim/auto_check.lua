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

  function watcher:start(buf)
    self:stop()
    if not buf or not vim.api.nvim_buf_is_valid(buf) then
      return
    end

    instance_counter = instance_counter + 1
    active = true
    scheduled_key_check = false
    aug = vim.api.nvim_create_augroup("CadenceAutoCheck_" .. tostring(instance_counter), { clear = true })
    ns = vim.api.nvim_create_namespace("cadence_auto_check_" .. tostring(instance_counter))

    vim.api.nvim_create_autocmd({ "CursorMoved", "TextChanged" }, {
      group = aug,
      buffer = buf,
      callback = function()
        schedule_check()
      end,
    })

    vim.api.nvim_create_autocmd({ "ModeChanged", "SafeState" }, {
      group = aug,
      callback = function()
        if not active or vim.api.nvim_get_current_buf() ~= buf then
          return
        end
        schedule_check()
      end,
    })

    vim.on_key(function()
      if not active or vim.api.nvim_get_current_buf() ~= buf then
        return
      end
      if scheduled_key_check then
        return
      end
      scheduled_key_check = true
      vim.schedule(function()
        scheduled_key_check = false
        if active and vim.api.nvim_buf_is_valid(buf) and vim.api.nvim_get_current_buf() == buf then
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

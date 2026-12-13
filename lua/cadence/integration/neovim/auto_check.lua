local M = {}

local instance_counter = 0

function M.new(opts)
  opts = opts or {}
  local debounce_ms = opts.debounce_ms or 200
  local is_ready = opts.is_ready
  local on_match = opts.on_match

  local active = false
  local aug = nil
  local timer = nil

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
    if not active or not is_ready then
      return
    end
    if not is_ready() then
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
    aug = vim.api.nvim_create_augroup("CadenceAutoCheck_" .. tostring(instance_counter), { clear = true })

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
        if not active or vim.api.nvim_get_current_buf() ~= buf then
          return
        end
        schedule_check()
      end,
    })
  end

  function watcher:stop()
    active = false
    cancel_timer()
    if aug ~= nil then
      pcall(vim.api.nvim_del_augroup_by_id, aug)
      aug = nil
    end
  end

  return watcher
end

return M

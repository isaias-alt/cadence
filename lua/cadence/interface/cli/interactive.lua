local M = {}

local function read_plan_file(path)
  if not path or path == "" then
    return nil, "missing CADENCE_CLI_PLAN_FILE"
  end
  local handle, open_err = io.open(path, "r")
  if not handle then
    return nil, "failed to open launch plan: " .. tostring(open_err)
  end
  local raw = handle:read("*a")
  handle:close()
  pcall(os.remove, path)
  local ok, plan = pcall(vim.json.decode, raw or "")
  if not ok or type(plan) ~= "table" then
    return nil, "invalid CLI launch plan"
  end
  return plan, nil
end

function M.boot(opts)
  opts = opts or {}
  local plan = opts.plan
  local plan_err = nil
  if plan == nil then
    plan, plan_err = read_plan_file(opts.plan_file or os.getenv("CADENCE_CLI_PLAN_FILE"))
  end
  local exit_on_close = opts.exit_on_close ~= false
  local on_close = opts.on_close

  if not plan then
    vim.api.nvim_err_writeln("cadence: " .. tostring(plan_err))
    if exit_on_close then
      vim.cmd("cq!")
    end
    return false, plan_err
  end

  local cadence = require("cadence")
  local setup_ok, setup_err = cadence.setup({
    notify = false,
    ui = true,
    layout = "float",
    persist = true,
    preserve_user_config = plan.user_config == true,
    storage_path = (type(plan.storage) == "string" and plan.storage ~= "") and plan.storage or nil,
    exercise_files = type(plan.exercise_files) == "table" and plan.exercise_files or nil,
    exercise_packs = type(plan.packs) == "table" and plan.packs or nil,
    auto_check = plan.auto_check ~= false,
    on_hub_close = function()
      if type(on_close) == "function" then
        on_close()
      end
      if exit_on_close then
        vim.schedule(function()
          vim.cmd("qa!")
        end)
      end
    end,
  })
  if not setup_ok then
    vim.api.nvim_err_writeln("cadence: " .. tostring(setup_err))
    if exit_on_close then
      vim.cmd("cq!")
    end
    return false, setup_err
  end

  local action = plan.action or "open"
  local ok = false
  local err = nil

  if action == "open" then
    ok, err = cadence.open({ tab = plan.target ~= "" and plan.target or "exercises" })
  elseif action == "start" or action == "review" then
    local open_ok, open_err = cadence.open({ skip_menu = true })
    if not open_ok then
      ok, err = false, open_err
    else
      ok, err = cadence.start(plan.target)
    end
  else
    ok, err = false, "unsupported CLI action: " .. tostring(action)
  end

  if not ok then
    vim.api.nvim_err_writeln("cadence: " .. tostring(err))
    if exit_on_close then
      vim.cmd("cq!")
    end
    return false, err
  end

  return true
end

return M

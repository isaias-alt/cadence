local M = {}

M.CLI_VERSION = "0.1.0"

local KNOWN_COMMANDS = {
  open = true,
  start = true,
  review = true,
  list = true,
  packs = true,
  curriculum = true,
  progress = true,
  validate = true,
  ["reset-progress"] = true,
  help = true,
  version = true,
}

local INTERACTIVE_COMMANDS = {
  open = true,
  start = true,
  review = true,
}

local VALID_TABS = {
  exercises = true,
  curriculum = true,
  progress = true,
  environment = true,
}

function M.is_interactive(command)
  return INTERACTIVE_COMMANDS[command] == true
end

function M.usage()
  return table.concat({
    "Cadence - Interactive Vim and Neovim motions training platform",
    "",
    "Usage:",
    "  cadence [command] [args] [options]",
    "",
    "Interactive commands (launches isolated Neovim >= 0.12):",
    "  open [tab]            Open interactive workspace (exercises|curriculum|progress|environment)",
    "  start [id]            Start a specific exercise (or next recommended exercise)",
    "  review                Start a recommended review exercise based on progress history",
    "",
    "Non-interactive commands:",
    "  list [topic]          List exercises with completion badges",
    "  packs                 List loaded external exercise packs",
    "  curriculum            Show curriculum topics, prerequisites, and completion",
    "  progress              Show attempt statistics and skill proficiency",
    "  validate <path...>    Validate custom exercise files or pack directories",
    "  reset-progress --yes  Delete stored progress history",
    "  help                  Show this help message",
    "  version               Show Cadence CLI version",
    "",
    "Options:",
    "  --storage <path>      Override progress JSON file path",
    "  --exercises <path>    Load additional custom exercise file (repeatable)",
    "  --pack <path>         Load an exercise pack directory or pack.lua (repeatable)",
    "  --user-config         Use your Neovim config instead of --clean in interactive mode",
    "  --no-auto-check       Disable debounced hybrid auto-check in interactive mode",
    "  --json                Output JSON for list, packs, curriculum, progress, and validate",
    "  -y, --yes             Confirm destructive commands (reset-progress)",
    "  -h, --help            Show help",
    "  -v, --version         Show version",
  }, "\n")
end

function M.parse(argv)
  local list = argv or {}
  local flags = {
    storage = nil,
    exercise_files = {},
    packs = {},
    user_config = false,
    auto_check = true,
    json = false,
    yes = false,
  }
  local positionals = {}
  local want_help = false
  local want_version = false
  local stop_flags = false

  local i = 1
  while i <= #list do
    local tok = list[i]
    if not stop_flags and tok == "--" then
      stop_flags = true
      i = i + 1
    elseif not stop_flags and (tok == "-h" or tok == "--help") then
      want_help = true
      i = i + 1
    elseif not stop_flags and (tok == "-v" or tok == "--version") then
      want_version = true
      i = i + 1
    elseif not stop_flags and tok == "--user-config" then
      flags.user_config = true
      i = i + 1
    elseif not stop_flags and tok == "--no-auto-check" then
      flags.auto_check = false
      i = i + 1
    elseif not stop_flags and tok == "--json" then
      flags.json = true
      i = i + 1
    elseif not stop_flags and (tok == "-y" or tok == "--yes") then
      flags.yes = true
      i = i + 1
    elseif not stop_flags and tok == "--storage" then
      local val = list[i + 1]
      if not val or val == "" then
        return false, "option requires a value: --storage"
      end
      flags.storage = val
      i = i + 2
    elseif not stop_flags and tok:sub(1, 10) == "--storage=" then
      local val = tok:sub(11)
      if val == "" then
        return false, "option requires a value: --storage"
      end
      flags.storage = val
      i = i + 1
    elseif not stop_flags and tok == "--exercises" then
      local val = list[i + 1]
      if not val or val == "" then
        return false, "option requires a value: --exercises"
      end
      table.insert(flags.exercise_files, val)
      i = i + 2
    elseif not stop_flags and tok:sub(1, 12) == "--exercises=" then
      local val = tok:sub(13)
      if val == "" then
        return false, "option requires a value: --exercises"
      end
      table.insert(flags.exercise_files, val)
      i = i + 1
    elseif not stop_flags and tok == "--pack" then
      local val = list[i + 1]
      if not val or val == "" then
        return false, "option requires a value: --pack"
      end
      table.insert(flags.packs, val)
      i = i + 2
    elseif not stop_flags and tok:sub(1, 7) == "--pack=" then
      local val = tok:sub(8)
      if val == "" then
        return false, "option requires a value: --pack"
      end
      table.insert(flags.packs, val)
      i = i + 1
    elseif not stop_flags and tok:sub(1, 1) == "-" and tok ~= "-" then
      return false, "unknown option: " .. tok
    else
      table.insert(positionals, tok)
      i = i + 1
    end
  end

  if want_help then
    return true, {
      command = "help",
      args = {},
      flags = flags,
      interactive = false,
    }
  end

  if want_version then
    return true, {
      command = "version",
      args = {},
      flags = flags,
      interactive = false,
    }
  end

  local command = "open"
  local cmd_args = {}
  if #positionals > 0 then
    command = positionals[1]
    if not KNOWN_COMMANDS[command] then
      return false, "unknown command: " .. command
    end
    for idx = 2, #positionals do
      table.insert(cmd_args, positionals[idx])
    end
  end

  if command == "open" then
    if #cmd_args > 1 then
      return false, "open accepts at most one tab argument"
    end
    if cmd_args[1] ~= nil and not VALID_TABS[cmd_args[1]] then
      return false, "invalid tab: " .. cmd_args[1] .. " (expected exercises, curriculum, progress, or environment)"
    end
  elseif command == "start" or command == "list" then
    if #cmd_args > 1 then
      return false, command .. " accepts at most one argument"
    end
  elseif command == "validate" then
    if #cmd_args == 0 then
      return false, "validate requires at least one exercise file path"
    end
  elseif command == "review" or command == "packs" or command == "curriculum" or command == "progress" or command == "reset-progress" or command == "help" or command == "version" then
    if #cmd_args > 0 then
      return false, command .. " does not accept positional arguments"
    end
  end

  return true, {
    command = command,
    args = cmd_args,
    flags = flags,
    interactive = M.is_interactive(command),
  }
end

return M

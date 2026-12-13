local function detect_repo_root()
  local source = debug.getinfo(1, "S").source
  if source:sub(1, 1) == "@" then
    source = source:sub(2)
  end
  local normalized = source:gsub("\\", "/")
  local root = normalized:match("^(.*)/lua/cadence/interface/cli/main%.lua$")
  if root and root ~= "" then
    return root
  end
  return "."
end

local repo_root = detect_repo_root()
package.path = repo_root .. "/lua/?.lua;" .. repo_root .. "/lua/?/init.lua;" .. package.path

local version = require("cadence.integration.neovim.version")
local supported, version_err = version.assert_supported()
if not supported then
  io.stderr:write("cadence: " .. tostring(version_err) .. "\n")
  os.exit(1)
end

local runner = require("cadence.interface.cli.runner")
local json_store = require("cadence.infrastructure.storage.json_store")

local argv = {}
local raw_args = _G.arg or {}
for i = 1, #raw_args do
  argv[i] = raw_args[i]
end

local plan_file = os.getenv("CADENCE_CLI_PLAN_FILE")
local nvim_ver = vim.version()
local ver_str = string.format("%d.%d.%d", nvim_ver.major, nvim_ver.minor, nvim_ver.patch)

local code, stdout_text, stderr_text, interactive_plan = runner.run(argv, {
  repo_root = repo_root,
  nvim_version = ver_str,
  encode_json = vim.json.encode,
  create_store = function(path)
    return json_store.new({ path = path })
  end,
})

if interactive_plan ~= nil then
  if not plan_file or plan_file == "" then
    io.stderr:write("cadence: interactive commands must be launched via bin/cadence\n")
    os.exit(1)
  end
  local handle, open_err = io.open(plan_file, "w")
  if not handle then
    io.stderr:write("cadence: failed to write launch plan: " .. tostring(open_err) .. "\n")
    os.exit(1)
  end
  handle:write(vim.json.encode(interactive_plan))
  handle:close()
  os.exit(interactive_plan.user_config and 11 or 10)
end

if stdout_text and stdout_text ~= "" then
  io.stdout:write(stdout_text .. "\n")
end
if stderr_text and stderr_text ~= "" then
  io.stderr:write(stderr_text .. "\n")
end
os.exit(code)

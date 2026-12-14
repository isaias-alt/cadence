local keymap_inspector = require("cadence.integration.neovim.keymap_inspector")

local M = {}

local CORE_NATIVE_KEYS = {
  { mode = "n", lhs = "h" },
  { mode = "n", lhs = "j" },
  { mode = "n", lhs = "k" },
  { mode = "n", lhs = "l" },
  { mode = "n", lhs = "w" },
  { mode = "n", lhs = "b" },
  { mode = "n", lhs = "e" },
  { mode = "n", lhs = "0" },
  { mode = "n", lhs = "^" },
  { mode = "n", lhs = "$" },
  { mode = "n", lhs = "d" },
  { mode = "n", lhs = "c" },
  { mode = "n", lhs = "y" },
  { mode = "n", lhs = "v" },
  { mode = "n", lhs = "V" },
  { mode = "n", lhs = "/" },
  { mode = "n", lhs = "*" },
  { mode = "n", lhs = "r" },
  { mode = "n", lhs = "p" },
  { mode = "n", lhs = "f" },
  { mode = "n", lhs = "t" },
  { mode = "n", lhs = "m" },
  { mode = "n", lhs = "u" },
  { mode = "n", lhs = "." },
  { mode = "n", lhs = "<C-o>" },
  { mode = "n", lhs = "<C-i>" },
}

local RELEVANT_OPTIONS = {
  "clipboard",
  "ignorecase",
  "smartcase",
  "timeoutlen",
  "virtualedit",
}

local function read_neovim_version()
  local v = vim.version()
  return string.format("%d.%d.%d", v.major, v.minor, v.patch)
end

local function read_relevant_options()
  local opts = {}
  for _, name in ipairs(RELEVANT_OPTIONS) do
    local ok, value = pcall(vim.api.nvim_get_option_value, name, {})
    if ok then
      opts[name] = value
    end
  end
  return opts
end

function M.list_user_rhs_mappings()
  local out = {}
  for _, entry in ipairs(vim.api.nvim_get_keymap("n")) do
    if entry.rhs ~= nil and type(entry.lhs) == "string" and entry.lhs:sub(1, 6) ~= "<Plug>" then
      table.insert(out, {
        mode = "n",
        lhs = entry.lhs,
        normalized_lhs = keymap_inspector.normalize_lhs(entry.lhs),
        rhs = entry.rhs,
        expr = entry.expr == 1,
        desc = entry.desc,
      })
    end
  end
  return out
end

function M.inspect(relevant_keys)
  return {
    neovim_version = read_neovim_version(),
    options = read_relevant_options(),
    core_conflicts = keymap_inspector.inspect(nil, CORE_NATIVE_KEYS),
    conflicts = relevant_keys and keymap_inspector.inspect(nil, relevant_keys) or {},
    user_mappings = M.list_user_rhs_mappings(),
  }
end

return M

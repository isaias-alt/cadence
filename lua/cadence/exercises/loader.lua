local M = {}

local CORE_MODULES = {
  "exercises/core/basic_navigation.lua",
  "exercises/core/word_motions.lua",
  "exercises/core/line_navigation.lua",
  "exercises/core/document_navigation.lua",
  "exercises/core/character_navigation.lua",
  "exercises/core/operators.lua",
  "exercises/core/text_objects.lua",
  "exercises/core/insert_modes.lua",
  "exercises/core/visual_editing.lua",
  "exercises/core/search_navigation.lua",
  "exercises/core/replacement.lua",
  "exercises/core/registers.lua",
  "exercises/core/repeat_and_undo.lua",
  "exercises/core/marks_and_jumps.lua",
  "exercises/core/ex_commands.lua",
  "exercises/core/neovim_native.lua",
  "exercises/core/diagnostics.lua",
  "exercises/core/buffers.lua",
  "exercises/core/windows.lua",
  "exercises/core/tabs.lua",
  "exercises/core/combined.lua",
  "exercises/core/challenges.lua",
  "exercises/core/macros.lua",
}

local function detect_repo_root()
  local source = debug.getinfo(1, "S").source
  if source:sub(1, 1) == "@" then
    source = source:sub(2)
  end
  local normalized = source:gsub("\\", "/")
  local root = normalized:match("^(.*)/lua/cadence/exercises/loader%.lua$")
  if root and root ~= "" then
    return root
  end
  return "."
end

function M.load_file(path)
  if type(path) ~= "string" or path == "" then
    return false, "exercise file path must be a non-empty string"
  end

  local chunk, load_err = loadfile(path)
  if not chunk then
    return false, "failed to load exercise file '" .. path .. "': " .. tostring(load_err)
  end

  local ok, data = pcall(chunk)
  if not ok then
    return false, "failed to execute exercise file '" .. path .. "': " .. tostring(data)
  end

  if type(data) ~= "table" then
    return false, "exercise file '" .. path .. "' must return a table"
  end

  if data.id ~= nil then
    return true, { data }
  end

  return true, data
end

function M.load_core(root_dir)
  local root = root_dir or detect_repo_root()
  local definitions = {}

  for _, rel in ipairs(CORE_MODULES) do
    local ok, items_or_err = M.load_file(root .. "/" .. rel)
    if not ok then
      return false, items_or_err
    end
    for _, item in ipairs(items_or_err) do
      table.insert(definitions, item)
    end
  end

  return true, definitions
end

return M

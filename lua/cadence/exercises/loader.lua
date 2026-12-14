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

local function default_list_lua_files(dir)
  if type(_G.vim) ~= "table" or not _G.vim.fs or type(_G.vim.fs.dir) ~= "function" then
    return nil, "directory listing requires Neovim runtime or list_lua_files option"
  end
  local files = {}
  local ok, iter = pcall(_G.vim.fs.dir, dir)
  if not ok or not iter then
    return nil, "failed to read pack directory '" .. dir .. "'"
  end
  for name, entry_type in iter do
    if (entry_type == "file" or entry_type == "link") and name:sub(-4) == ".lua" and name ~= "pack.lua" then
      table.insert(files, name)
    end
  end
  table.sort(files)
  return files, nil
end

local function normalize_dir(path)
  local normalized = path:gsub("\\", "/"):gsub("/+$", "")
  if normalized == "" then
    return "/"
  end
  return normalized
end

local function basename(path)
  local normalized = normalize_dir(path)
  return normalized:match("([^/]+)$") or normalized
end

local function is_safe_relative_path(rel)
  if type(rel) ~= "string" or rel == "" then
    return false
  end
  local normalized = rel:gsub("\\", "/")
  if normalized:sub(1, 1) == "/" or normalized:match("^%a:") then
    return false
  end
  for segment in normalized:gmatch("[^/]+") do
    if segment == ".." then
      return false
    end
  end
  return true
end

local function file_exists(path)
  local handle = io.open(path, "r")
  if handle then
    handle:close()
    return true
  end
  return false
end

local function clone_with_pack_defaults(def, pack_id)
  if type(def) ~= "table" then
    return def
  end
  local copy = {}
  for k, v in pairs(def) do
    copy[k] = v
  end
  if copy.stage == nil then
    copy.stage = "custom"
  end
  if copy.pack == nil and pack_id ~= nil then
    copy.pack = pack_id
  end
  return copy
end

function M.validate_pack_manifest(manifest)
  local errors = {}
  if type(manifest) ~= "table" then
    return false, { "pack manifest must return a table" }
  end
  if type(manifest.id) ~= "string" or manifest.id == "" then
    table.insert(errors, "pack.id must be a non-empty string")
  end
  if manifest.name ~= nil and (type(manifest.name) ~= "string" or manifest.name == "") then
    table.insert(errors, "pack.name must be a non-empty string")
  end
  if manifest.version ~= nil and type(manifest.version) ~= "string" then
    table.insert(errors, "pack.version must be a string")
  end
  if manifest.description ~= nil and type(manifest.description) ~= "string" then
    table.insert(errors, "pack.description must be a string")
  end
  if manifest.author ~= nil and type(manifest.author) ~= "string" then
    table.insert(errors, "pack.author must be a string")
  end

  local exercise_paths = {}
  if manifest.exercises ~= nil then
    if type(manifest.exercises) ~= "table" then
      table.insert(errors, "pack.exercises must be a list of relative file paths")
    else
      for i, rel in ipairs(manifest.exercises) do
        if not is_safe_relative_path(rel) then
          table.insert(errors, string.format("pack.exercises[%d] must be a safe relative path", i))
        else
          local clean_rel = rel:gsub("\\", "/")
          table.insert(exercise_paths, clean_rel)
        end
      end
    end
  end

  local inline_defs = {}
  if manifest.definitions ~= nil then
    if type(manifest.definitions) ~= "table" then
      table.insert(errors, "pack.definitions must be a list of exercise definitions")
    else
      for i = 1, #manifest.definitions do
        inline_defs[i] = manifest.definitions[i]
      end
    end
  end

  if #exercise_paths == 0 and #inline_defs == 0 then
    table.insert(errors, "pack must declare at least one file in exercises or entry in definitions")
  end

  if #errors > 0 then
    return false, errors
  end

  return true, {
    id = manifest.id,
    name = manifest.name or manifest.id,
    version = manifest.version or "0.1.0",
    description = manifest.description or "",
    author = manifest.author or "",
    exercises = exercise_paths,
    definitions = inline_defs,
  }
end

function M.load_pack(path, opts)
  opts = opts or {}
  if type(path) ~= "string" or path == "" then
    return false, "exercise pack path must be a non-empty string"
  end

  local normalized = normalize_dir(path)
  local pack_dir = normalized
  local manifest_path = normalized .. "/pack.lua"
  local explicit_manifest = normalized:sub(-9) == "/pack.lua" or normalized == "pack.lua"
  if explicit_manifest then
    manifest_path = normalized
    local matched_dir = normalized:match("^(.*)/pack%.lua$")
    pack_dir = (matched_dir == "" and "/") or matched_dir or "."
  end

  local definitions = {}
  local meta = nil

  if explicit_manifest and not file_exists(manifest_path) then
    return false, "pack manifest not found: '" .. manifest_path .. "'"
  end

  if file_exists(manifest_path) then
    local chunk, load_err = loadfile(manifest_path)
    if not chunk then
      return false, "failed to load pack manifest '" .. manifest_path .. "': " .. tostring(load_err)
    end
    local ok_exec, raw = pcall(chunk)
    if not ok_exec then
      return false, "failed to execute pack manifest '" .. manifest_path .. "': " .. tostring(raw)
    end
    local valid, norm_or_errs = M.validate_pack_manifest(raw)
    if not valid then
      return false, "invalid pack manifest '" .. manifest_path .. "': " .. table.concat(norm_or_errs, "; ")
    end

    meta = {
      id = norm_or_errs.id,
      name = norm_or_errs.name,
      version = norm_or_errs.version,
      description = norm_or_errs.description,
      author = norm_or_errs.author,
      path = pack_dir,
      has_manifest = true,
    }

    for _, rel in ipairs(norm_or_errs.exercises) do
      local file_ok, items_or_err = M.load_file(pack_dir .. "/" .. rel)
      if not file_ok then
        return false, items_or_err
      end
      for _, item in ipairs(items_or_err) do
        table.insert(definitions, clone_with_pack_defaults(item, meta.id))
      end
    end

    for _, item in ipairs(norm_or_errs.definitions) do
      table.insert(definitions, clone_with_pack_defaults(item, meta.id))
    end
  else
    local list_fn = opts.list_lua_files or default_list_lua_files
    local files, list_err = list_fn(pack_dir)
    if not files then
      return false, list_err
    end
    if #files == 0 then
      return false, "no exercise files found in pack directory '" .. pack_dir .. "'"
    end

    local pack_id = basename(pack_dir)
    meta = {
      id = pack_id,
      name = pack_id,
      version = "0.1.0",
      description = "",
      author = "",
      path = pack_dir,
      has_manifest = false,
    }

    for _, file in ipairs(files) do
      local file_ok, items_or_err = M.load_file(pack_dir .. "/" .. file)
      if not file_ok then
        return false, items_or_err
      end
      for _, item in ipairs(items_or_err) do
        table.insert(definitions, clone_with_pack_defaults(item, meta.id))
      end
    end
  end

  local seen_ids = {}
  for idx, def in ipairs(definitions) do
    if type(def) == "table" and type(def.id) == "string" and def.id ~= "" then
      if seen_ids[def.id] then
        return false, string.format("duplicate exercise id '%s' within pack '%s' (entry %d)", def.id, meta.id, idx)
      end
      seen_ids[def.id] = true
    end
  end

  meta.count = #definitions
  return true, {
    meta = meta,
    definitions = definitions,
  }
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

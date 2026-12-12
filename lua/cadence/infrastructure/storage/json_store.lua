local M = {}

function M.default_path()
  return vim.fs.joinpath(vim.fn.stdpath("data"), "cadence", "progress.json")
end

function M.new(opts)
  opts = opts or {}
  local file_path = opts.path or M.default_path()

  return {
    path = function()
      return file_path
    end,
    load = function()
      if not vim.uv.fs_stat(file_path) then
        return nil, nil
      end

      local handle, open_err = io.open(file_path, "r")
      if not handle then
        return nil, "failed to read progress file: " .. tostring(open_err)
      end
      local raw = handle:read("*a")
      handle:close()

      if raw == "" then
        return nil, nil
      end

      local ok, decoded = pcall(vim.json.decode, raw)
      if not ok or type(decoded) ~= "table" then
        return nil, "corrupt progress store: " .. tostring(decoded)
      end

      return decoded, nil
    end,
    save = function(data)
      local parent = vim.fs.dirname(file_path)
      if parent and parent ~= "" then
        vim.fn.mkdir(parent, "p")
      end

      local ok_encode, encoded = pcall(vim.json.encode, data)
      if not ok_encode then
        return false, "failed to encode progress data: " .. tostring(encoded)
      end

      local tmp_path = file_path .. ".tmp." .. tostring(vim.uv.hrtime())
      local handle, open_err = io.open(tmp_path, "w")
      if not handle then
        return false, "failed to write progress file: " .. tostring(open_err)
      end

      local ok_write, write_err = handle:write(encoded)
      handle:close()
      if not ok_write then
        os.remove(tmp_path)
        return false, "failed to flush progress file: " .. tostring(write_err)
      end

      local ok_rename, rename_err = vim.uv.fs_rename(tmp_path, file_path)
      if not ok_rename then
        os.remove(tmp_path)
        return false, "failed to commit progress file: " .. tostring(rename_err)
      end

      return true
    end,
  }
end

return M

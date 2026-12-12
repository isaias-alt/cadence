local M = {}

local suites = {}
local active_suite = nil

local function format_value(value)
  local value_type = type(value)
  if value_type == "string" then
    return string.format("%q", value)
  end
  if value_type ~= "table" then
    return tostring(value)
  end
  local parts = {}
  local is_array = true
  local count = 0
  for k, _ in pairs(value) do
    count = count + 1
    if type(k) ~= "number" or k < 1 or k > count or math.floor(k) ~= k then
      is_array = false
    end
  end
  if is_array then
    for i = 1, count do
      parts[i] = format_value(value[i])
    end
    return "[" .. table.concat(parts, ", ") .. "]"
  end
  local keys = {}
  for k, _ in pairs(value) do
    table.insert(keys, k)
  end
  table.sort(keys, function(a, b)
    return tostring(a) < tostring(b)
  end)
  for _, k in ipairs(keys) do
    table.insert(parts, tostring(k) .. "=" .. format_value(value[k]))
  end
  return "{" .. table.concat(parts, ", ") .. "}"
end

local function deep_equal(a, b)
  if a == b then
    return true
  end
  if type(a) ~= "table" or type(b) ~= "table" then
    return false
  end
  for k, v in pairs(a) do
    if not deep_equal(v, b[k]) then
      return false
    end
  end
  for k, _ in pairs(b) do
    if a[k] == nil then
      return false
    end
  end
  return true
end

M.assert = {}

function M.assert.equal(actual, expected, message)
  if actual ~= expected then
    local detail = string.format("expected %s, got %s", format_value(expected), format_value(actual))
    error(message and (message .. ": " .. detail) or detail, 2)
  end
end

function M.assert.not_equal(actual, unexpected, message)
  if actual == unexpected then
    local detail = string.format("expected value different from %s", format_value(unexpected))
    error(message and (message .. ": " .. detail) or detail, 2)
  end
end

function M.assert.deep_equal(actual, expected, message)
  if not deep_equal(actual, expected) then
    local detail = string.format("expected %s, got %s", format_value(expected), format_value(actual))
    error(message and (message .. ": " .. detail) or detail, 2)
  end
end

function M.assert.truthy(value, message)
  if not value then
    error(message or ("expected truthy value, got " .. format_value(value)), 2)
  end
end

function M.assert.falsy(value, message)
  if value then
    error(message or ("expected falsy value, got " .. format_value(value)), 2)
  end
end

function M.assert.throws(fn, pattern, message)
  local ok, err = pcall(fn)
  if ok then
    error(message or "expected function to raise an error", 2)
  end
  if pattern and not tostring(err):find(pattern, 1, false) then
    local detail = string.format("error %q did not match %q", tostring(err), pattern)
    error(message and (message .. ": " .. detail) or detail, 2)
  end
end

function M.reset()
  suites = {}
  active_suite = nil
end

function M.describe(name, fn)
  local suite = { name = name, cases = {} }
  table.insert(suites, suite)
  local previous = active_suite
  active_suite = suite
  fn()
  active_suite = previous
end

function M.it(name, fn)
  if not active_suite then
    error("it() must be called inside describe()", 2)
  end
  table.insert(active_suite.cases, { name = name, fn = fn })
end

function M.run(files)
  M.reset()
  for _, path in ipairs(files) do
    local chunk, load_err = loadfile(path)
    if not chunk then
      io.stderr:write("LOAD FAIL " .. path .. ": " .. tostring(load_err) .. "\n")
      return false, 0, 1
    end
    chunk(M)
  end

  local passed = 0
  local failed = 0
  for _, suite in ipairs(suites) do
    for _, case in ipairs(suite.cases) do
      local ok, err = pcall(case.fn)
      if ok then
        passed = passed + 1
      else
        failed = failed + 1
        io.stderr:write(string.format("FAIL [%s] %s\n  %s\n", suite.name, case.name, tostring(err)))
      end
    end
  end

  io.write(string.format("Tests: %d passed, %d failed\n", passed, failed))
  return failed == 0, passed, failed
end

return M

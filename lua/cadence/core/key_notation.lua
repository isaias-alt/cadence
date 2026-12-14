local M = {}

local SPECIAL_LABELS = {
  cr = "Enter",
  enter = "Enter",
  ["return"] = "Enter",
  esc = "Escape",
  tab = "Tab",
  bs = "Backspace",
  space = "Space",
  leader = "Leader key",
}

local function format_named_key(name)
  local lower = name:lower()
  if SPECIAL_LABELS[lower] then
    return SPECIAL_LABELS[lower]
  end
  if #name == 1 then
    return name
  end
  return nil
end

function M.describe_token(token)
  if type(token) ~= "string" then
    return nil
  end
  local inner = token:match("^<([^<>%s]+)>$")
  if not inner then
    return nil
  end

  local lower = inner:lower()
  if SPECIAL_LABELS[lower] then
    return SPECIAL_LABELS[lower]
  end

  local mod, rest = inner:match("^([cCsSmMaA])%-(.+)$")
  if not mod or not rest then
    return nil
  end

  local key_label = format_named_key(rest)
  if not key_label then
    return nil
  end

  local mod_upper = mod:upper()
  if mod_upper == "C" then
    if rest == "^" then
      return "Ctrl + ^ (or Ctrl + 6)"
    end
    return "Ctrl + " .. key_label
  end
  if mod_upper == "S" then
    return "Shift + " .. key_label
  end
  if mod_upper == "M" or mod_upper == "A" then
    return "Alt + " .. key_label
  end

  return nil
end

function M.extract(texts)
  local list = type(texts) == "table" and texts or { texts }
  local result = {}
  local seen = {}

  for _, text in ipairs(list) do
    if type(text) == "string" then
      for token in text:gmatch("<[^<>%s]+>") do
        if not seen[token] then
          local label = M.describe_token(token)
          if label then
            seen[token] = true
            table.insert(result, { token = token, label = label })
          end
        end
      end
    end
  end

  return result
end

function M.for_exercise(exercise, revealed_hints)
  if type(exercise) ~= "table" then
    return {}
  end
  local texts = {}
  if type(exercise.title) == "string" then
    table.insert(texts, exercise.title)
  end
  if type(exercise.description) == "string" then
    table.insert(texts, exercise.description)
  end
  if type(revealed_hints) == "table" then
    for _, hint in ipairs(revealed_hints) do
      if type(hint) == "string" then
        table.insert(texts, hint)
      end
    end
  end
  return M.extract(texts)
end

function M.format_inline(entries)
  if type(entries) ~= "table" or #entries == 0 then
    return nil
  end
  local parts = {}
  for _, entry in ipairs(entries) do
    table.insert(parts, entry.token .. " = " .. entry.label)
  end
  return table.concat(parts, ", ")
end

function M.reference_lines()
  return {
    "<C-key>   Ctrl + key (e.g. <C-w> = Ctrl + w)",
    "<S-key>   Shift + key (e.g. <S-Tab> = Shift + Tab)",
    "<A-key>   Alt + key (also written <M-key>)",
    "<CR> = Enter  |  <Esc> = Escape  |  <Tab> = Tab",
    "<BS> = Backspace  |  <Space> = Space",
  }
end

return M

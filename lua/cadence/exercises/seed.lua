local M = {}

local EXERCISES = {
  {
    id = "nav-word-forward",
    title = "Move forward by word",
    description = "Move the cursor to the start of 'beta' using w.",
    evaluation_mode = "skill",
    initial_state = {
      lines = { "alpha beta gamma" },
      cursor = { 1, 0 },
      mode = "n",
    },
    target_state = {
      lines = { "alpha beta gamma" },
      cursor = { 1, 6 },
      mode = "n",
    },
    expected_operations = {
      { kind = "motion", key = "w" },
    },
    relevant_keys = {
      { mode = "n", lhs = "w" },
    },
  },
  {
    id = "delete-word-dw",
    title = "Delete word with dw",
    description = "Delete 'alpha ' from the start of the line using dw.",
    evaluation_mode = "skill",
    initial_state = {
      lines = { "alpha beta gamma" },
      cursor = { 1, 0 },
      mode = "n",
    },
    target_state = {
      lines = { "beta gamma" },
      cursor = { 1, 0 },
      mode = "n",
    },
    expected_operations = {
      { kind = "operator_motion", operator = "d", motion = "w" },
    },
    relevant_keys = {
      { mode = "n", lhs = "d" },
      { mode = "n", lhs = "w" },
    },
  },
  {
    id = "change-inner-word-ciw",
    title = "Replace inner word with ciw",
    description = "Replace 'beta' with 'delta' using ciw and return to Normal mode.",
    evaluation_mode = "skill",
    initial_state = {
      lines = { "alpha beta gamma" },
      cursor = { 1, 6 },
      mode = "n",
    },
    target_state = {
      lines = { "alpha delta gamma" },
      mode = "n",
    },
    expected_operations = {
      { kind = "operator_text_object", operator = "c", text_object = "iw" },
    },
    relevant_keys = {
      { mode = "n", lhs = "c" },
    },
  },
}

local BY_ID = {}
for _, definition in ipairs(EXERCISES) do
  BY_ID[definition.id] = definition
end

function M.list()
  local copied = {}
  for i = 1, #EXERCISES do
    copied[i] = EXERCISES[i]
  end
  return copied
end

function M.get(id)
  return BY_ID[id]
end

return M

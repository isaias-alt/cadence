return {
  {
    id = "change-inner-word-ciw",
    title = "Replace inner word with ciw",
    description = "Replace 'beta' with 'delta' using ciw and return to Normal mode.",
    stage = "native",
    topic = "text-objects",
    kind = "focused",
    difficulty = 2,
    skills = { "operators", "text_objects" },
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
  {
    id = "delete-inner-quotes",
    title = 'Delete inside quotes with di"',
    description = 'Clear the text inside the double quotes using di".',
    stage = "native",
    topic = "text-objects",
    kind = "focused",
    difficulty = 2,
    skills = { "operators", "text_objects" },
    evaluation_mode = "skill",
    initial_state = {
      lines = { 'local msg = "remove me"' },
      cursor = { 1, 14 },
      mode = "n",
    },
    target_state = {
      lines = { 'local msg = ""' },
      mode = "n",
    },
    expected_operations = {
      { kind = "operator_text_object", operator = "d", text_object = 'i"' },
    },
    relevant_keys = {
      { mode = "n", lhs = "d" },
    },
  },
  {
    id = "delete-around-parens",
    title = "Delete around parentheses with da(",
    description = "Remove '(unused)' including the parentheses using da(.",
    stage = "native",
    topic = "text-objects",
    kind = "focused",
    difficulty = 2,
    skills = { "operators", "text_objects" },
    evaluation_mode = "skill",
    initial_state = {
      lines = { "call(unused) done" },
      cursor = { 1, 6 },
      mode = "n",
    },
    target_state = {
      lines = { "call done" },
      mode = "n",
    },
    expected_operations = {
      { kind = "operator_text_object", operator = "d", text_object = "a(" },
    },
    relevant_keys = {
      { mode = "n", lhs = "d" },
    },
  },
}

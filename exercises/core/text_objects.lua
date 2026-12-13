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
  {
    id = "change-inner-braces",
    title = "Change inside braces with ci{",
    description = "Replace 'old' inside the braces with 'new' using ci{.",
    stage = "native",
    topic = "text-objects",
    kind = "focused",
    difficulty = 2,
    skills = { "operators", "text_objects" },
    hints = {
      "Use c with the inner-braces text object i{.",
      "Press ci{new<Esc>.",
    },
    evaluation_mode = "skill",
    initial_state = {
      lines = { "local cfg = {old}" },
      cursor = { 1, 13 },
      mode = "n",
    },
    target_state = {
      lines = { "local cfg = {new}" },
      mode = "n",
    },
    expected_operations = {
      { kind = "operator_text_object", operator = "c", text_object = "i{" },
    },
    relevant_keys = {
      { mode = "n", lhs = "c" },
    },
  },
  {
    id = "delete-inner-tag",
    title = "Delete inside HTML tag with dit",
    description = "Clear the text inside <span>...</span> using dit.",
    stage = "native",
    topic = "text-objects",
    kind = "focused",
    difficulty = 2,
    skills = { "operators", "text_objects" },
    hints = {
      "Use the inner-tag text object it with operator d.",
      "Press dit.",
    },
    evaluation_mode = "skill",
    initial_state = {
      lines = { "<span>remove</span>" },
      cursor = { 1, 7 },
      mode = "n",
    },
    target_state = {
      lines = { "<span></span>" },
      mode = "n",
    },
    expected_operations = {
      { kind = "operator_text_object", operator = "d", text_object = "it" },
    },
    relevant_keys = {
      { mode = "n", lhs = "d" },
    },
  },
  {
    id = "delete-inner-paragraph",
    title = "Delete inner paragraph with dip",
    description = "Delete the middle paragraph using dip.",
    stage = "native",
    topic = "text-objects",
    kind = "focused",
    difficulty = 2,
    skills = { "operators", "text_objects" },
    hints = {
      "Use the inner-paragraph text object ip with operator d.",
      "Press dip.",
    },
    evaluation_mode = "skill",
    initial_state = {
      lines = { "keep top", "", "drop one", "drop two", "", "keep bottom" },
      cursor = { 3, 0 },
      mode = "n",
    },
    target_state = {
      lines = { "keep top", "", "", "keep bottom" },
      mode = "n",
    },
    expected_operations = {
      { kind = "operator_text_object", operator = "d", text_object = "ip" },
    },
    relevant_keys = {
      { mode = "n", lhs = "d" },
    },
  },
}

return {
  {
    id = "visual-delete-word",
    title = "Select word in Visual mode and delete",
    description = "Select 'beta' with viw and delete it with d.",
    stage = "native",
    topic = "visual-editing",
    kind = "focused",
    difficulty = 2,
    skills = { "visual_editing", "text_objects" },
    evaluation_mode = "skill",
    initial_state = {
      lines = { "alpha beta gamma" },
      cursor = { 1, 6 },
      mode = "n",
    },
    target_state = {
      lines = { "alpha  gamma" },
      mode = "n",
    },
    expected_operations = {
      { kind = "visual_operator", operator = "d", text_object = "iw", visual_mode = "v" },
    },
    relevant_keys = {
      { mode = "n", lhs = "v" },
    },
  },
  {
    id = "visual-line-delete",
    title = "Delete line using Visual Line mode",
    description = "Select the current line with V and delete it with d.",
    stage = "native",
    topic = "visual-editing",
    kind = "focused",
    difficulty = 1,
    skills = { "visual_editing" },
    evaluation_mode = "skill",
    initial_state = {
      lines = { "keep one", "drop two", "keep three" },
      cursor = { 2, 3 },
      mode = "n",
    },
    target_state = {
      lines = { "keep one", "keep three" },
      mode = "n",
    },
    expected_operations = {
      { kind = "visual_operator", operator = "d", visual_mode = "V" },
    },
    relevant_keys = {
      { mode = "n", lhs = "V" },
    },
  },
  {
    id = "visual-block-delete",
    title = "Delete a column in Visual Block mode",
    description = "Select the leading '#' column across all three lines with <C-v>2j and delete it with d.",
    stage = "native",
    topic = "visual-editing",
    kind = "focused",
    difficulty = 2,
    skills = { "visual_editing" },
    hints = {
      "Enter Visual Block mode with <C-v>.",
      "Extend down two lines with 2j, then press d.",
    },
    evaluation_mode = "skill",
    initial_state = {
      lines = { "#alpha", "#beta", "#gamma" },
      cursor = { 1, 0 },
      mode = "n",
    },
    target_state = {
      lines = { "alpha", "beta", "gamma" },
      mode = "n",
    },
    expected_operations = {
      { kind = "visual_operator", operator = "d", visual_mode = "<C-v>" },
    },
    relevant_keys = {
      { mode = "n", lhs = "<C-v>" },
    },
  },
  {
    id = "visual-block-insert",
    title = "Prefix lines in Visual Block mode with I",
    description = "Use <C-v>2jI# <Esc> to insert '# ' at the start of all three lines.",
    stage = "native",
    topic = "visual-editing",
    kind = "applied",
    difficulty = 3,
    skills = { "visual_editing", "insert_modes" },
    hints = {
      "Select column 0 across all 3 lines with <C-v>2j.",
      "Press I, type '# ', then press <Esc> to apply to every line.",
    },
    evaluation_mode = "skill",
    initial_state = {
      lines = { "alpha", "beta", "gamma" },
      cursor = { 1, 0 },
      mode = "n",
    },
    target_state = {
      lines = { "# alpha", "# beta", "# gamma" },
      mode = "n",
    },
    expected_operations = {
      { kind = "visual_operator", operator = "I", visual_mode = "<C-v>" },
    },
    relevant_keys = {
      { mode = "n", lhs = "<C-v>" },
    },
  },
}

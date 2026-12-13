return {
  {
    id = "delete-word-dw",
    title = "Delete word with dw",
    description = "Delete 'alpha ' from the start of the line using dw.",
    stage = "native",
    topic = "operators",
    kind = "focused",
    difficulty = 1,
    skills = { "operators", "word_motions" },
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
    id = "delete-to-eol",
    title = "Delete to end of line with d$",
    description = "Delete from 'beta' to the end of the line using d$.",
    stage = "native",
    topic = "operators",
    kind = "focused",
    difficulty = 2,
    skills = { "operators", "line_navigation" },
    evaluation_mode = "skill",
    initial_state = {
      lines = { "alpha beta gamma" },
      cursor = { 1, 6 },
      mode = "n",
    },
    target_state = {
      lines = { "alpha " },
      cursor = { 1, 5 },
      mode = "n",
    },
    expected_operations = {
      { kind = "operator_motion", operator = "d", motion = "$" },
    },
    relevant_keys = {
      { mode = "n", lhs = "d" },
      { mode = "n", lhs = "$" },
    },
  },
  {
    id = "delete-line-dd",
    title = "Delete line with dd",
    description = "Delete the middle line using dd.",
    stage = "native",
    topic = "operators",
    kind = "focused",
    difficulty = 1,
    skills = { "operators" },
    evaluation_mode = "skill",
    initial_state = {
      lines = { "keep first", "remove middle", "keep last" },
      cursor = { 2, 0 },
      mode = "n",
    },
    target_state = {
      lines = { "keep first", "keep last" },
      cursor = { 2, 0 },
      mode = "n",
    },
    expected_operations = {
      { kind = "operator_motion", operator = "d", motion = "d" },
    },
    relevant_keys = {
      { mode = "n", lhs = "d" },
    },
  },
  {
    id = "uppercase-word-gUiw",
    title = "Uppercase inner word with gUiw",
    description = "Convert 'timeout' to uppercase 'TIMEOUT' using gUiw.",
    stage = "native",
    topic = "operators",
    kind = "focused",
    difficulty = 2,
    skills = { "operators", "text_objects" },
    hints = {
      "Use the gU case operator with the iw text object.",
      "Press gUiw.",
    },
    evaluation_mode = "skill",
    initial_state = {
      lines = { "const timeout = 30" },
      cursor = { 1, 6 },
      mode = "n",
    },
    target_state = {
      lines = { "const TIMEOUT = 30" },
      mode = "n",
    },
    expected_operations = {
      { kind = "operator_text_object", operator = "gU", text_object = "iw" },
    },
    relevant_keys = {
      { mode = "n", lhs = "gU" },
    },
  },
  {
    id = "indent-line-gt",
    title = "Indent line with >>",
    description = "Indent the middle line by one shiftwidth using >>.",
    stage = "native",
    topic = "operators",
    kind = "focused",
    difficulty = 1,
    skills = { "operators" },
    hints = {
      "Press >> in Normal mode to indent the current line.",
    },
    evaluation_mode = "skill",
    initial_state = {
      lines = { "if ok then", "return true", "end" },
      cursor = { 2, 0 },
      mode = "n",
      buffer_options = {
        shiftwidth = 2,
        expandtab = true,
      },
    },
    target_state = {
      lines = { "if ok then", "  return true", "end" },
      mode = "n",
    },
    expected_operations = {
      { kind = "operator_motion", operator = ">", motion = ">" },
    },
    relevant_keys = {
      { mode = "n", lhs = ">" },
    },
  },
}

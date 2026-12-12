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
}

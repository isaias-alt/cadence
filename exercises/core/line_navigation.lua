return {
  {
    id = "nav-line-first-nonblank",
    title = "Jump to first non-blank character with ^",
    description = "Move to the start of 'return' using ^.",
    stage = "native",
    topic = "line-navigation",
    kind = "focused",
    difficulty = 1,
    skills = { "line_navigation" },
    evaluation_mode = "skill",
    initial_state = {
      lines = { "    return true" },
      cursor = { 1, 0 },
      mode = "n",
    },
    target_state = {
      lines = { "    return true" },
      cursor = { 1, 4 },
      mode = "n",
    },
    expected_operations = {
      { kind = "motion", key = "^" },
    },
    relevant_keys = {
      { mode = "n", lhs = "^" },
    },
  },
  {
    id = "nav-line-end",
    title = "Jump to end of line with $",
    description = "Move the cursor to the last character of the line using $.",
    stage = "native",
    topic = "line-navigation",
    kind = "focused",
    difficulty = 1,
    skills = { "line_navigation" },
    evaluation_mode = "skill",
    initial_state = {
      lines = { "alpha beta" },
      cursor = { 1, 0 },
      mode = "n",
    },
    target_state = {
      lines = { "alpha beta" },
      cursor = { 1, 9 },
      mode = "n",
    },
    expected_operations = {
      { kind = "motion", key = "$" },
    },
    relevant_keys = {
      { mode = "n", lhs = "$" },
    },
  },
}

return {
  {
    id = "nav-vertical-j",
    title = "Move down one line with j",
    description = "Move the cursor down to the second line using j.",
    stage = "native",
    topic = "basic-navigation",
    kind = "focused",
    difficulty = 1,
    skills = { "basic_navigation" },
    evaluation_mode = "skill",
    initial_state = {
      lines = { "first line", "second line", "third line" },
      cursor = { 1, 0 },
      mode = "n",
    },
    target_state = {
      lines = { "first line", "second line", "third line" },
      cursor = { 2, 0 },
      mode = "n",
    },
    expected_operations = {
      { kind = "motion", key = "j" },
    },
    relevant_keys = {
      { mode = "n", lhs = "j" },
    },
  },
  {
    id = "nav-count-3j",
    title = "Jump down three lines with 3j",
    description = "Move directly to line 4 using a single counted motion 3j.",
    stage = "native",
    topic = "basic-navigation",
    kind = "focused",
    difficulty = 1,
    skills = { "basic_navigation" },
    evaluation_mode = "skill",
    initial_state = {
      lines = { "line 1", "line 2", "line 3", "line 4", "line 5" },
      cursor = { 1, 0 },
      mode = "n",
    },
    target_state = {
      lines = { "line 1", "line 2", "line 3", "line 4", "line 5" },
      cursor = { 4, 0 },
      mode = "n",
    },
    expected_operations = {
      { kind = "motion", key = "j", count = 3 },
    },
    relevant_keys = {
      { mode = "n", lhs = "j" },
    },
  },
}

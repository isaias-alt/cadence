return {
  {
    id = "char-find-f",
    title = "Find character forward with f",
    description = "Jump directly to ':' on the current line using f:.",
    stage = "native",
    topic = "character-navigation",
    kind = "focused",
    difficulty = 1,
    skills = { "character_navigation" },
    evaluation_mode = "skill",
    initial_state = {
      lines = { "key: value" },
      cursor = { 1, 0 },
      mode = "n",
    },
    target_state = {
      lines = { "key: value" },
      cursor = { 1, 3 },
      mode = "n",
    },
    expected_operations = {
      { kind = "motion", key = "f:" },
    },
    relevant_keys = {
      { mode = "n", lhs = "f" },
    },
  },
  {
    id = "char-till-delete-dt",
    title = "Delete till character with dt)",
    description = "Delete 'remove_me' up to ')' using dt).",
    stage = "native",
    topic = "character-navigation",
    kind = "applied",
    difficulty = 2,
    skills = { "character_navigation", "operators" },
    evaluation_mode = "skill",
    initial_state = {
      lines = { "fn(remove_me)" },
      cursor = { 1, 3 },
      mode = "n",
    },
    target_state = {
      lines = { "fn()" },
      mode = "n",
    },
    expected_operations = {
      { kind = "operator_motion", operator = "d", motion = "t)" },
    },
    relevant_keys = {
      { mode = "n", lhs = "d" },
      { mode = "n", lhs = "t" },
    },
  },
  {
    id = "char-repeat-semicolon",
    title = "Repeat character find with ;",
    description = "Find the first comma with f, then repeat with ; to reach the second comma.",
    stage = "native",
    topic = "character-navigation",
    kind = "focused",
    difficulty = 2,
    skills = { "character_navigation" },
    evaluation_mode = "workflow",
    initial_state = {
      lines = { "a, b, c" },
      cursor = { 1, 0 },
      mode = "n",
    },
    target_state = {
      lines = { "a, b, c" },
      cursor = { 1, 4 },
      mode = "n",
    },
    expected_operations = {
      { kind = "motion", key = "f," },
      { kind = "motion", key = ";" },
    },
    relevant_keys = {
      { mode = "n", lhs = "f" },
      { mode = "n", lhs = ";" },
    },
  },
}

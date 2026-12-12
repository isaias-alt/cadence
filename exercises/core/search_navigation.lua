return {
  {
    id = "search-forward-slash",
    title = "Search forward with /",
    description = "Jump directly to 'target' using /target and Enter.",
    stage = "native",
    topic = "search",
    kind = "focused",
    difficulty = 1,
    skills = { "search" },
    evaluation_mode = "skill",
    initial_state = {
      lines = { "one two", "three target four" },
      cursor = { 1, 0 },
      mode = "n",
    },
    target_state = {
      lines = { "one two", "three target four" },
      cursor = { 2, 6 },
      mode = "n",
    },
    expected_operations = {
      { kind = "search", direction = "/", pattern = "target" },
    },
    relevant_keys = {
      { mode = "n", lhs = "/" },
    },
  },
  {
    id = "search-word-star",
    title = "Search word under cursor with *",
    description = "Jump to the next occurrence of 'token' using *.",
    stage = "native",
    topic = "search",
    kind = "focused",
    difficulty = 1,
    skills = { "search" },
    evaluation_mode = "skill",
    initial_state = {
      lines = { "token one", "two token three" },
      cursor = { 1, 0 },
      mode = "n",
    },
    target_state = {
      lines = { "token one", "two token three" },
      cursor = { 2, 4 },
      mode = "n",
    },
    expected_operations = {
      { kind = "motion", key = "*" },
    },
    relevant_keys = {
      { mode = "n", lhs = "*" },
    },
  },
}

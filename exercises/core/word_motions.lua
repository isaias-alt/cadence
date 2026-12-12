return {
  {
    id = "nav-word-forward",
    title = "Move forward by word",
    description = "Move the cursor to the start of 'beta' using w.",
    stage = "native",
    topic = "word-motions",
    kind = "focused",
    difficulty = 1,
    skills = { "word_motions" },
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
    id = "nav-word-end-e",
    title = "Move to end of word with e",
    description = "Move the cursor to the last character of 'alpha' using e.",
    stage = "native",
    topic = "word-motions",
    kind = "focused",
    difficulty = 1,
    skills = { "word_motions" },
    evaluation_mode = "skill",
    initial_state = {
      lines = { "alpha beta gamma" },
      cursor = { 1, 0 },
      mode = "n",
    },
    target_state = {
      lines = { "alpha beta gamma" },
      cursor = { 1, 4 },
      mode = "n",
    },
    expected_operations = {
      { kind = "motion", key = "e" },
    },
    relevant_keys = {
      { mode = "n", lhs = "e" },
    },
  },
  {
    id = "nav-word-backward-b",
    title = "Move backward by word with b",
    description = "Move the cursor back to the start of 'beta' using b.",
    stage = "native",
    topic = "word-motions",
    kind = "focused",
    difficulty = 1,
    skills = { "word_motions" },
    evaluation_mode = "skill",
    initial_state = {
      lines = { "alpha beta gamma" },
      cursor = { 1, 11 },
      mode = "n",
    },
    target_state = {
      lines = { "alpha beta gamma" },
      cursor = { 1, 6 },
      mode = "n",
    },
    expected_operations = {
      { kind = "motion", key = "b" },
    },
    relevant_keys = {
      { mode = "n", lhs = "b" },
    },
  },
}

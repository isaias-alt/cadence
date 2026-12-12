return {
  {
    id = "replace-char-r",
    title = "Replace single character with r",
    description = "Change 'bat' into 'cat' using rc without entering Insert mode.",
    stage = "native",
    topic = "replacement",
    kind = "focused",
    difficulty = 1,
    skills = { "replacement" },
    evaluation_mode = "skill",
    initial_state = {
      lines = { "bat" },
      cursor = { 1, 0 },
      mode = "n",
    },
    target_state = {
      lines = { "cat" },
      mode = "n",
    },
    expected_operations = {
      { kind = "replace_char", char = "c" },
    },
    relevant_keys = {
      { mode = "n", lhs = "r" },
    },
  },
  {
    id = "substitute-line-s",
    title = "Substitute text with :s",
    description = "Replace 'beta' with 'BETA' on the current line using :s/beta/BETA/.",
    stage = "native",
    topic = "replacement",
    kind = "focused",
    difficulty = 2,
    skills = { "replacement", "ex_commands" },
    evaluation_mode = "skill",
    initial_state = {
      lines = { "alpha beta gamma" },
      cursor = { 1, 0 },
      mode = "n",
    },
    target_state = {
      lines = { "alpha BETA gamma" },
      mode = "n",
    },
    expected_operations = {
      { kind = "ex_command", pattern = "^s/beta/BETA" },
    },
  },
}

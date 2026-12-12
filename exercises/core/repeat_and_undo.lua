return {
  {
    id = "repeat-delete-dot",
    title = "Repeat deletion with dot command",
    description = "Delete 'one ' using dw, then repeat with . to delete 'two '.",
    stage = "native",
    topic = "repeat-and-undo",
    kind = "focused",
    difficulty = 2,
    skills = { "repeat_and_undo", "operators" },
    evaluation_mode = "workflow",
    initial_state = {
      lines = { "one two three" },
      cursor = { 1, 0 },
      mode = "n",
    },
    target_state = {
      lines = { "three" },
      mode = "n",
    },
    expected_operations = {
      { kind = "operator_motion", operator = "d", motion = "w" },
      { kind = "dot_repeat" },
    },
    relevant_keys = {
      { mode = "n", lhs = "d" },
      { mode = "n", lhs = "." },
    },
  },
  {
    id = "repeat-delete-line-dot",
    title = "Repeat line deletion with dd and .",
    description = "Delete the first line with dd, then repeat with . to delete the second line.",
    stage = "native",
    topic = "repeat-and-undo",
    kind = "focused",
    difficulty = 2,
    skills = { "repeat_and_undo", "operators" },
    evaluation_mode = "workflow",
    initial_state = {
      lines = { "drop 1", "drop 2", "keep 3" },
      cursor = { 1, 0 },
      mode = "n",
    },
    target_state = {
      lines = { "keep 3" },
      mode = "n",
    },
    expected_operations = {
      { kind = "operator_motion", operator = "d", motion = "d" },
      { kind = "dot_repeat" },
    },
    relevant_keys = {
      { mode = "n", lhs = "d" },
      { mode = "n", lhs = "." },
    },
  },
}

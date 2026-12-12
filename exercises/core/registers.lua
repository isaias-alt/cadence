return {
  {
    id = "yank-and-paste-line",
    title = "Duplicate line with yy and p",
    description = "Yank the current line with yy and paste it below with p.",
    stage = "native",
    topic = "registers",
    kind = "focused",
    difficulty = 1,
    skills = { "registers", "operators" },
    evaluation_mode = "skill",
    initial_state = {
      lines = { "repeat me" },
      cursor = { 1, 0 },
      mode = "n",
    },
    target_state = {
      lines = { "repeat me", "repeat me" },
      mode = "n",
    },
    expected_operations = {
      { kind = "operator_motion", operator = "y", motion = "y" },
      { kind = "register_op", operator = "p" },
    },
    relevant_keys = {
      { mode = "n", lhs = "y" },
      { mode = "n", lhs = "p" },
    },
  },
  {
    id = "named-register-yank-paste",
    title = "Yank and paste using register a",
    description = 'Yank "alpha" into register a with "ayiw, move down with j, and paste with "ap.',
    stage = "native",
    topic = "registers",
    kind = "applied",
    difficulty = 2,
    skills = { "registers", "text_objects" },
    evaluation_mode = "skill",
    scoring = {
      expected_operation_count = 3,
    },
    initial_state = {
      lines = { "alpha beta", "" },
      cursor = { 1, 0 },
      mode = "n",
    },
    target_state = {
      lines = { "alpha beta", "alpha" },
      mode = "n",
    },
    expected_operations = {
      { kind = "register_op", operator = "y", register = "a" },
      { kind = "register_op", operator = "p", register = "a" },
    },
    relevant_keys = {
      { mode = "n", lhs = "y" },
      { mode = "n", lhs = "p" },
    },
  },
}

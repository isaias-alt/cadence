return {
  {
    id = "macro-delete-first-word",
    title = "Record and replay a deletion macro",
    description = "Record a macro to delete the first word and move down (e.g. qadwjq), then replay it on the remaining lines.",
    stage = "automation",
    topic = "macros",
    kind = "applied",
    difficulty = 3,
    skills = { "macros", "operators" },
    hints = {
      "Start recording into register a with qa.",
      "Run dwj, stop with q, then replay twice with 2@a.",
    },
    evaluation_mode = "workflow",
    scoring = {
      expected_operation_count = 8,
    },
    initial_state = {
      lines = { "tmp alpha", "tmp beta", "tmp gamma" },
      cursor = { 1, 0 },
      mode = "n",
    },
    target_state = {
      lines = { "alpha", "beta", "gamma" },
      mode = "n",
    },
    expected_operations = {
      { kind = "macro_record" },
      { kind = "macro_exec" },
    },
    relevant_keys = {
      { mode = "n", lhs = "q" },
      { mode = "n", lhs = "@" },
    },
  },
  {
    id = "macro-record-and-replay",
    title = "Prefix list items with a macro",
    description = "Record a macro that prepends '- ' to a line and moves down, then replay it across all items.",
    stage = "automation",
    topic = "macros",
    kind = "applied",
    difficulty = 3,
    skills = { "macros", "insert_modes" },
    hints = {
      "Record into register a: qaI- <Esc>jq.",
      "Replay on the remaining two lines with 2@a.",
    },
    evaluation_mode = "workflow",
    scoring = {
      expected_operation_count = 8,
    },
    initial_state = {
      lines = { "item 1", "item 2", "item 3" },
      cursor = { 1, 0 },
      mode = "n",
    },
    target_state = {
      lines = { "- item 1", "- item 2", "- item 3" },
      mode = "n",
    },
    expected_operations = {
      { kind = "macro_record" },
      { kind = "macro_exec" },
    },
    relevant_keys = {
      { mode = "n", lhs = "q" },
      { mode = "n", lhs = "@" },
    },
  },
}

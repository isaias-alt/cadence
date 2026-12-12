return {
  {
    id = "mark-set-and-jump",
    title = "Set a mark and jump back",
    description = "Set mark a with ma, jump to the last line with G, and return with 'a.",
    stage = "native",
    topic = "marks-and-jumps",
    kind = "focused",
    difficulty = 2,
    skills = { "marks_and_jumps" },
    evaluation_mode = "workflow",
    initial_state = {
      lines = { "anchor line", "middle line", "bottom line" },
      cursor = { 1, 0 },
      mode = "n",
    },
    target_state = {
      lines = { "anchor line", "middle line", "bottom line" },
      cursor = { 1, 0 },
      mode = "n",
    },
    expected_operations = {
      { kind = "mark_set", mark = "a" },
      { kind = "motion", key = "G" },
      { kind = "mark_jump", style = "'", mark = "a" },
    },
    relevant_keys = {
      { mode = "n", lhs = "m" },
      { mode = "n", lhs = "'" },
    },
  },
  {
    id = "jump-back-ctrl-o",
    title = "Return via jump list with Ctrl-o",
    description = "Jump to the bottom with G, then return to line 1 with <C-o>.",
    stage = "native",
    topic = "marks-and-jumps",
    kind = "focused",
    difficulty = 2,
    skills = { "marks_and_jumps" },
    evaluation_mode = "workflow",
    initial_state = {
      lines = { "start line", "middle line", "end line" },
      cursor = { 1, 0 },
      mode = "n",
    },
    target_state = {
      lines = { "start line", "middle line", "end line" },
      cursor = { 1, 0 },
      mode = "n",
    },
    expected_operations = {
      { kind = "motion", key = "G" },
      { kind = "motion", key = "<C-o>" },
    },
    relevant_keys = {
      { mode = "n", lhs = "G" },
      { mode = "n", lhs = "<C-o>" },
    },
  },
}

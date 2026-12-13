return {
  {
    id = "challenge-refactor-args",
    title = "Remove unused function parameter",
    description = "Remove 'unused, ' from the parameter list using any efficient Vim motions.",
    stage = "native",
    topic = "challenges",
    kind = "challenge",
    difficulty = 3,
    skills = { "character_navigation", "operators", "word_motions" },
    hints = {
      "Jump directly to 'u' or '(' with f( or fu.",
      "Delete 'unused, ' with df, then x, or df<Space>.",
    },
    evaluation_mode = "outcome",
    scoring = {
      expected_operation_count = 3,
    },
    initial_state = {
      lines = {
        "local function sum(unused, a, b)",
        "  return a + b",
        "end",
      },
      cursor = { 1, 0 },
      mode = "n",
    },
    target_state = {
      lines = {
        "local function sum(a, b)",
        "  return a + b",
        "end",
      },
      mode = "n",
    },
  },
  {
    id = "challenge-swap-lines",
    title = "Swap two lines",
    description = "Reorder the two variable declarations so 'first' comes before 'second'.",
    stage = "native",
    topic = "challenges",
    kind = "challenge",
    difficulty = 2,
    skills = { "operators", "registers" },
    hints = {
      "Cut line 1 and paste it below line 2.",
      "Press ddp in Normal mode.",
    },
    evaluation_mode = "outcome",
    scoring = {
      expected_operation_count = 2,
    },
    initial_state = {
      lines = {
        "local second = 2",
        "local first = 1",
      },
      cursor = { 1, 0 },
      mode = "n",
    },
    target_state = {
      lines = {
        "local first = 1",
        "local second = 2",
      },
      mode = "n",
    },
  },
  {
    id = "challenge-clean-logs",
    title = "Strip debug print lines",
    description = "Remove both debug print lines from the function.",
    stage = "native",
    topic = "challenges",
    kind = "challenge",
    difficulty = 3,
    skills = { "ex_commands", "search" },
    hints = {
      "Use :global to delete matching lines in one command.",
      "Run :g/print/d.",
    },
    evaluation_mode = "outcome",
    scoring = {
      expected_operation_count = 1,
    },
    initial_state = {
      lines = {
        "local function run()",
        "  print('start')",
        "  local v = 42",
        "  print(v)",
        "  return v",
        "end",
      },
      cursor = { 1, 0 },
      mode = "n",
    },
    target_state = {
      lines = {
        "local function run()",
        "  local v = 42",
        "  return v",
        "end",
      },
      mode = "n",
    },
  },
  {
    id = "challenge-update-status",
    title = "Jump to quotes and update status",
    description = 'Jump to the quote with f" and change "draft" to "published" using ci".',
    stage = "native",
    topic = "challenges",
    kind = "challenge",
    difficulty = 3,
    skills = { "character_navigation", "text_objects", "operators" },
    hints = {
      'Jump straight to the double quote with f".',
      'Replace inside the quotes with ci"published<Esc>.',
    },
    evaluation_mode = "workflow",
    initial_state = {
      lines = { 'local post = { id = 1, status = "draft" }' },
      cursor = { 1, 0 },
      mode = "n",
    },
    target_state = {
      lines = { 'local post = { id = 1, status = "published" }' },
      mode = "n",
    },
    expected_operations = {
      { kind = "motion", key = 'f"' },
      { kind = "operator_text_object", operator = "c", text_object = 'i"' },
    },
    relevant_keys = {
      { mode = "n", lhs = "f" },
      { mode = "n", lhs = "c" },
    },
  },
  {
    id = "challenge-batch-comment",
    title = "Comment a block of lines",
    description = "Prefix all three lines with '-- ' using Visual Block, substitution, or a macro.",
    stage = "native",
    topic = "challenges",
    kind = "challenge",
    difficulty = 4,
    skills = { "visual_editing", "ex_commands", "macros" },
    hints = {
      "Try Visual Block mode: <C-v>2jI-- <Esc>.",
      "Or use Ex substitution: :1,3s/^/-- /.",
    },
    evaluation_mode = "outcome",
    scoring = {
      expected_operation_count = 3,
    },
    initial_state = {
      lines = {
        "local a = 1",
        "local b = 2",
        "local c = 3",
      },
      cursor = { 1, 0 },
      mode = "n",
    },
    target_state = {
      lines = {
        "-- local a = 1",
        "-- local b = 2",
        "-- local c = 3",
      },
      mode = "n",
    },
  },
}

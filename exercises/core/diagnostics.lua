return {
  {
    id = "diag-next-jump",
    title = "Jump to next diagnostic with ]d",
    description = "Jump from line 1 to the diagnostic error on line 3 using ]d.",
    stage = "native",
    topic = "diagnostics",
    kind = "focused",
    difficulty = 1,
    skills = { "diagnostics" },
    hints = {
      "Use Neovim's built-in diagnostic jump motion.",
      "Press ]d in Normal mode.",
    },
    evaluation_mode = "skill",
    initial_state = {
      lines = {
        "local x = 1",
        "local y = 2",
        "local z = unknown_var",
      },
      cursor = { 1, 0 },
      mode = "n",
      diagnostics = {
        { lnum = 1, col = 0, severity = "info", message = "first note" },
        { lnum = 3, col = 10, severity = "error", message = "undefined variable 'unknown_var'" },
      },
    },
    target_state = {
      lines = {
        "local x = 1",
        "local y = 2",
        "local z = unknown_var",
      },
      cursor = { 3, 10 },
      mode = "n",
    },
    expected_operations = {
      { kind = "diagnostic_jump", direction = "next" },
    },
    relevant_keys = {
      { mode = "n", lhs = "]d" },
    },
  },
  {
    id = "diag-prev-jump",
    title = "Jump to previous diagnostic with [d",
    description = "Jump back to the earlier diagnostic on line 1 using [d.",
    stage = "native",
    topic = "diagnostics",
    kind = "focused",
    difficulty = 1,
    skills = { "diagnostics" },
    hints = {
      "Press [d to jump to the previous diagnostic.",
    },
    evaluation_mode = "skill",
    initial_state = {
      lines = {
        "local bad = nil",
        "local ok = true",
        "return ok",
      },
      cursor = { 3, 0 },
      mode = "n",
      diagnostics = {
        { lnum = 1, col = 6, severity = "warn", message = "unused variable 'bad'" },
        { lnum = 3, col = 0, severity = "info", message = "return statement" },
      },
    },
    target_state = {
      lines = {
        "local bad = nil",
        "local ok = true",
        "return ok",
      },
      cursor = { 1, 6 },
      mode = "n",
    },
    expected_operations = {
      { kind = "diagnostic_jump", direction = "prev" },
    },
    relevant_keys = {
      { mode = "n", lhs = "[d" },
    },
  },
  {
    id = "diag-jump-and-fix",
    title = "Jump to diagnostic and fix typo",
    description = "Jump to the error on line 3 with ]d, then replace 'retrun' with 'return' using ciw.",
    stage = "native",
    topic = "diagnostics",
    kind = "combined",
    difficulty = 2,
    skills = { "diagnostics", "operators", "text_objects" },
    hints = {
      "Press ]d to jump straight to 'retrun'.",
      "Replace it with ciwreturn<Esc>.",
    },
    evaluation_mode = "workflow",
    initial_state = {
      lines = {
        "local function double(n)",
        "  local out = n * 2",
        "  retrun out",
        "end",
      },
      cursor = { 1, 0 },
      mode = "n",
      diagnostics = {
        { lnum = 3, col = 2, severity = "error", message = "syntax error near 'retrun'" },
      },
    },
    target_state = {
      lines = {
        "local function double(n)",
        "  local out = n * 2",
        "  return out",
        "end",
      },
      mode = "n",
    },
    expected_operations = {
      { kind = "diagnostic_jump", direction = "next" },
      { kind = "operator_text_object", operator = "c", text_object = "iw" },
    },
    relevant_keys = {
      { mode = "n", lhs = "]d" },
      { mode = "n", lhs = "c" },
    },
  },
}

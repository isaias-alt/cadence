return {
  {
    id = "tab-open-new",
    title = "Open a new tab page with :tabnew",
    description = "Create a second scratch tab page using :tabnew.",
    stage = "native",
    topic = "tabs",
    kind = "focused",
    difficulty = 1,
    skills = { "tabs", "ex_commands" },
    hints = {
      "Run :tabnew in Command-line mode.",
    },
    evaluation_mode = "skill",
    initial_state = {
      lines = { "tab one" },
      cursor = { 1, 0 },
      mode = "n",
      isolated_tab = true,
    },
    target_state = {
      lines = { "tab one" },
      tab_count = 2,
      mode = "n",
    },
    expected_operations = {
      { kind = "ex_command", pattern = "^tabnew" },
    },
  },
  {
    id = "tab-navigate-gt",
    title = "Switch to next tab page with gt",
    description = "Move from the first tab to the second tab using gt.",
    stage = "native",
    topic = "tabs",
    kind = "focused",
    difficulty = 1,
    skills = { "tabs" },
    hints = {
      "Press gt in Normal mode to switch to the next tab page.",
    },
    evaluation_mode = "skill",
    initial_state = {
      lines = { "first tab" },
      cursor = { 1, 0 },
      mode = "n",
      isolated_tab = true,
      tabs = {
        { lines = { "second tab" } },
      },
    },
    target_state = {
      lines = { "first tab" },
      tab_count = 2,
      active_tab_lines = { "second tab" },
      mode = "n",
    },
    expected_operations = {
      { kind = "motion", key = "gt" },
    },
    relevant_keys = {
      { mode = "n", lhs = "gt" },
    },
  },
  {
    id = "tab-roundtrip-gt-gT",
    title = "Cycle forward and back across tabs with gt and gT",
    description = "Move to the next tab with gt, then return to the first tab with gT.",
    stage = "native",
    topic = "tabs",
    kind = "focused",
    difficulty = 2,
    skills = { "tabs" },
    hints = {
      "Press gt to move forward to the second tab.",
      "Press gT to return to the first tab.",
    },
    evaluation_mode = "workflow",
    initial_state = {
      lines = { "first tab" },
      cursor = { 1, 0 },
      mode = "n",
      isolated_tab = true,
      tabs = {
        { lines = { "second tab" } },
      },
    },
    target_state = {
      lines = { "first tab" },
      tab_count = 2,
      active_tab_lines = { "first tab" },
      mode = "n",
    },
    expected_operations = {
      { kind = "motion", key = "gt" },
      { kind = "motion", key = "gT" },
    },
    relevant_keys = {
      { mode = "n", lhs = "gt" },
      { mode = "n", lhs = "gT" },
    },
  },
  {
    id = "tab-close-tabc",
    title = "Close current tab page with :tabclose",
    description = "Close the current tab using :tabclose (or :tabc) so only the remaining tab stays open.",
    stage = "native",
    topic = "tabs",
    kind = "focused",
    difficulty = 2,
    skills = { "tabs", "ex_commands" },
    hints = {
      "Run :tabclose (or :tabc).",
    },
    evaluation_mode = "skill",
    initial_state = {
      lines = { "close this tab" },
      cursor = { 1, 0 },
      mode = "n",
      isolated_tab = true,
      tabs = {
        { lines = { "remaining tab" } },
      },
    },
    target_state = {
      lines = { "remaining tab" },
      tab_count = 1,
      active_tab_lines = { "remaining tab" },
      mode = "n",
    },
    expected_operations = {
      { kind = "ex_command", pattern = "^tabc" },
    },
  },
}

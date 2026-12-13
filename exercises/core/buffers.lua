return {
  {
    id = "buf-alternate-ctrl-caret",
    title = "Switch to alternate buffer with Ctrl-^",
    description = "Switch from the primary buffer to the alternate buffer using <C-^> (or <C-6>).",
    stage = "native",
    topic = "buffers",
    kind = "focused",
    difficulty = 1,
    skills = { "buffers" },
    hints = {
      "Press <C-^> (same as <C-6>) in Normal mode to toggle to the alternate buffer.",
    },
    evaluation_mode = "skill",
    initial_state = {
      lines = { "primary buffer" },
      cursor = { 1, 0 },
      mode = "n",
      alternate_buffer = {
        lines = { "alternate buffer" },
      },
    },
    target_state = {
      lines = { "primary buffer" },
      active_buffer_lines = { "alternate buffer" },
      mode = "n",
    },
    expected_operations = {
      { kind = "motion", key = "<C-^>" },
    },
    relevant_keys = {
      { mode = "n", lhs = "<C-^>" },
    },
  },
  {
    id = "buf-alternate-ex-bhash",
    title = "Switch to alternate buffer with :b#",
    description = "Switch to the alternate buffer using the Ex command :b#.",
    stage = "native",
    topic = "buffers",
    kind = "focused",
    difficulty = 2,
    skills = { "buffers", "ex_commands" },
    hints = {
      "Use '#' as the alternate buffer specifier with :b.",
      "Run :b#.",
    },
    evaluation_mode = "skill",
    initial_state = {
      lines = { "module A" },
      cursor = { 1, 0 },
      mode = "n",
      alternate_buffer = {
        lines = { "module B" },
      },
    },
    target_state = {
      lines = { "module A" },
      active_buffer_lines = { "module B" },
      mode = "n",
    },
    expected_operations = {
      { kind = "ex_command", pattern = "^b#" },
    },
  },
  {
    id = "buf-switch-and-edit",
    title = "Switch buffer and edit word",
    description = "Jump to the alternate buffer with <C-^>, then change 'draft' to 'final' using ciw.",
    stage = "native",
    topic = "buffers",
    kind = "applied",
    difficulty = 2,
    skills = { "buffers", "operators", "text_objects" },
    hints = {
      "Press <C-^> to switch into the alternate buffer.",
      "Press ciwfinal<Esc> to update 'draft'.",
    },
    evaluation_mode = "workflow",
    initial_state = {
      lines = { "index buffer" },
      cursor = { 1, 0 },
      mode = "n",
      alternate_buffer = {
        lines = { "draft status" },
      },
    },
    target_state = {
      lines = { "index buffer" },
      active_buffer_lines = { "final status" },
      mode = "n",
    },
    expected_operations = {
      { kind = "motion", key = "<C-^>" },
      { kind = "operator_text_object", operator = "c", text_object = "iw" },
    },
    relevant_keys = {
      { mode = "n", lhs = "<C-^>" },
      { mode = "n", lhs = "c" },
    },
  },
}

return {
  {
    id = "insert-append-eol-A",
    title = "Append at end of line with A",
    description = "Add a semicolon at the end of the line using A and return to Normal mode.",
    stage = "native",
    topic = "insert-modes",
    kind = "focused",
    difficulty = 1,
    skills = { "insert_modes" },
    hints = {
      "Enter Insert mode directly at the end of the line.",
      "Press A, type ';', then press <Esc>.",
    },
    evaluation_mode = "skill",
    initial_state = {
      lines = { "local x = 1" },
      cursor = { 1, 0 },
      mode = "n",
    },
    target_state = {
      lines = { "local x = 1;" },
      mode = "n",
    },
    expected_operations = {
      { kind = "insert_entry", key = "A" },
    },
    relevant_keys = {
      { mode = "n", lhs = "A" },
    },
  },
  {
    id = "insert-first-nonblank-I",
    title = "Insert at first non-blank character with I",
    description = "Prepend 'local ' before 'count = 1' using I and return to Normal mode.",
    stage = "native",
    topic = "insert-modes",
    kind = "focused",
    difficulty = 1,
    skills = { "insert_modes" },
    hints = {
      "Uppercase I enters Insert mode at the first non-blank character.",
      "Press I, type 'local ', then press <Esc>.",
    },
    evaluation_mode = "skill",
    initial_state = {
      lines = { "  count = 1" },
      cursor = { 1, 8 },
      mode = "n",
    },
    target_state = {
      lines = { "  local count = 1" },
      mode = "n",
    },
    expected_operations = {
      { kind = "insert_entry", key = "I" },
    },
    relevant_keys = {
      { mode = "n", lhs = "I" },
    },
  },
  {
    id = "insert-open-below-o",
    title = "Open new line below with o",
    description = "Insert a line containing 'second' below 'first' using o.",
    stage = "native",
    topic = "insert-modes",
    kind = "focused",
    difficulty = 1,
    skills = { "insert_modes" },
    hints = {
      "Press o to open a line below the cursor in Insert mode.",
      "Type 'second' and return to Normal mode with <Esc>.",
    },
    evaluation_mode = "skill",
    initial_state = {
      lines = { "first", "third" },
      cursor = { 1, 0 },
      mode = "n",
    },
    target_state = {
      lines = { "first", "second", "third" },
      mode = "n",
    },
    expected_operations = {
      { kind = "insert_entry", key = "o" },
    },
    relevant_keys = {
      { mode = "n", lhs = "o" },
    },
  },
}

return {
  {
    id = "doc-top-gg",
    title = "Jump to top of buffer with gg",
    description = "Jump directly to line 1 using gg.",
    stage = "native",
    topic = "document-navigation",
    kind = "focused",
    difficulty = 1,
    skills = { "document_navigation" },
    hints = {
      "Use the g-prefix top-of-document motion.",
      "Press gg in Normal mode.",
    },
    evaluation_mode = "skill",
    initial_state = {
      lines = { "line 1", "line 2", "line 3", "line 4" },
      cursor = { 4, 0 },
      mode = "n",
    },
    target_state = {
      lines = { "line 1", "line 2", "line 3", "line 4" },
      cursor = { 1, 0 },
      mode = "n",
    },
    expected_operations = {
      { kind = "motion", key = "gg" },
    },
    relevant_keys = {
      { mode = "n", lhs = "g" },
    },
  },
  {
    id = "doc-bottom-G",
    title = "Jump to bottom of buffer with G",
    description = "Jump directly to the last line using G.",
    stage = "native",
    topic = "document-navigation",
    kind = "focused",
    difficulty = 1,
    skills = { "document_navigation" },
    hints = {
      "Use uppercase G to jump to the final line.",
    },
    evaluation_mode = "skill",
    initial_state = {
      lines = { "line 1", "line 2", "line 3", "line 4" },
      cursor = { 1, 0 },
      mode = "n",
    },
    target_state = {
      lines = { "line 1", "line 2", "line 3", "line 4" },
      cursor = { 4, 0 },
      mode = "n",
    },
    expected_operations = {
      { kind = "motion", key = "G" },
    },
    relevant_keys = {
      { mode = "n", lhs = "G" },
    },
  },
  {
    id = "doc-next-paragraph",
    title = "Jump to next paragraph boundary with }",
    description = "Move down to the blank line between paragraphs using }.",
    stage = "native",
    topic = "document-navigation",
    kind = "focused",
    difficulty = 1,
    skills = { "document_navigation" },
    hints = {
      "Use curly braces to move by paragraph.",
      "Press } to move forward to the next blank line.",
    },
    evaluation_mode = "skill",
    initial_state = {
      lines = { "para 1 a", "para 1 b", "", "para 2 a" },
      cursor = { 1, 0 },
      mode = "n",
    },
    target_state = {
      lines = { "para 1 a", "para 1 b", "", "para 2 a" },
      cursor = { 3, 0 },
      mode = "n",
    },
    expected_operations = {
      { kind = "motion", key = "}" },
    },
    relevant_keys = {
      { mode = "n", lhs = "}" },
    },
  },
}

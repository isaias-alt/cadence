return {
  {
    id = "combined-move-and-change",
    title = "Move down and replace word",
    description = "Move down with j and replace 'target' with 'fixed' using ciw.",
    stage = "native",
    topic = "combined",
    kind = "combined",
    difficulty = 2,
    skills = { "basic_navigation", "operators", "text_objects" },
    evaluation_mode = "skill",
    initial_state = {
      lines = { "alpha beta gamma", "alpha target gamma" },
      cursor = { 1, 6 },
      mode = "n",
    },
    target_state = {
      lines = { "alpha beta gamma", "alpha fixed gamma" },
      mode = "n",
    },
    expected_operations = {
      { kind = "motion", key = "j" },
      { kind = "operator_text_object", operator = "c", text_object = "iw" },
    },
    relevant_keys = {
      { mode = "n", lhs = "j" },
      { mode = "n", lhs = "c" },
    },
  },
  {
    id = "workflow-search-and-change",
    title = "Search for word and replace it",
    description = "Search for 'old' with /old and replace it with 'new' using ciw.",
    stage = "native",
    topic = "combined",
    kind = "combined",
    difficulty = 3,
    skills = { "search", "operators", "text_objects" },
    evaluation_mode = "workflow",
    initial_state = {
      lines = { "keep this", "replace old value" },
      cursor = { 1, 0 },
      mode = "n",
    },
    target_state = {
      lines = { "keep this", "replace new value" },
      mode = "n",
    },
    expected_operations = {
      { kind = "search", direction = "/", pattern = "old" },
      { kind = "operator_text_object", operator = "c", text_object = "iw" },
    },
    relevant_keys = {
      { mode = "n", lhs = "/" },
      { mode = "n", lhs = "c" },
    },
  },
}

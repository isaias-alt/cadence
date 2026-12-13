# Cadence

**Interactive Vim and Neovim learning platform.**

Cadence trains editing fluency through isolated interactive exercises, multi-signal evaluation, and adaptation to your real Neovim configuration. It requires **Neovim >= 0.12**, uses native Neovim APIs only, has zero third-party plugin dependencies, and never overwrites or imposes keymaps.

## Quick start

1. Add the repository to Neovim's `runtimepath` (with your plugin manager or directly):

```bash
nvim --cmd "set rtp+=."
```

2. Pick or start an exercise inside Neovim:

```vim
:CadencePick
:CadenceStart delete-word-dw
```

3. Perform the task in the isolated scratch buffer, then submit or exit:

```vim
:CadenceCheck
:CadenceCancel
```

## Commands

| Command | Action |
| --- | --- |
| `:CadencePick [topic]` | Open native selector (`vim.ui.select`) with completion badges |
| `:CadenceStart [id]` | Start a specific exercise (defaults to the first curriculum item) |
| `:CadenceCheck` | Submit the active exercise for evaluation and restore editor state |
| `:CadenceRetry` | Restart the active or most recent exercise |
| `:CadenceHint` | Reveal the next progressive hint for the active exercise |
| `:CadenceCancel` | Cancel the active exercise and restore buffer, cursor, and local options |
| `:CadenceNext` | Start the next exercise in curriculum order |
| `:CadenceReview` | Start a recommended review exercise based on attempt history |
| `:CadenceList [topic]` | List available exercises, optionally filtered by topic |
| `:CadenceCurriculum` | Show curriculum topics, prerequisites, completion, and skippable topics |
| `:CadenceProgress` | Show attempt summary, skill proficiency, and weak areas |
| `:CadenceInspect` | Inspect Neovim options, shadowed core keys, and semantic declarations |
| `:CadenceDismiss` | Close the floating evaluation result window |

## Configuration

`plugin/cadence.lua` initializes Cadence with defaults on Neovim `>= 0.12`. Call `setup()` to customize options, load custom exercise files, or declare custom Lua callback mappings:

```lua
require("cadence").setup({
  notify = true,
  ui = true,
  persist = true,
  storage_path = nil,
  exercise_files = { "/path/to/custom_exercises.lua" },
  exercises = {},
  semantic_mappings = {
    {
      mode = "n",
      lhs = "<leader>d",
      operation = { kind = "operator_motion", operator = "d", motion = "w" },
      desc = "custom delete word callback",
    },
  },
})
```

- Cadence restores your window, buffer, cursor, and modified window-local options after every exercise, without modifying global registers.
- Undeclared Lua callback mappings cannot be inferred reliably by Neovim and are graded with `low` confidence (`inconclusive` for operation correctness) rather than false failure. Declaring them in `semantic_mappings` enables adapted evaluation.

## Custom exercises

Return a single exercise table or a list of tables from a Lua file and pass its path in `exercise_files` (or pass tables via `exercises` / `require("cadence").register_exercise(def)`):

```lua
return {
  id = "custom-search-replace",
  title = "Search and replace word",
  description = "Search for 'old' with /old and replace it with 'new' using ciw.",
  topic = "custom",
  evaluation_mode = "workflow",
  skills = { "search", "text_objects" },
  initial_state = {
    lines = { "keep line", "replace old text" },
    cursor = { 1, 0 },
  },
  target_state = {
    lines = { "keep line", "replace new text" },
    mode = "n",
  },
  expected_operations = {
    { kind = "search", direction = "/", pattern = "old" },
    { kind = "operator_text_object", operator = "c", text_object = "iw" },
  },
}
```

Supported `evaluation_mode` values: `outcome` (state only), `skill` (state + required operations in any order), and `workflow` (state + required operations in sequential order).

## Testing

```bash
nvim -l tests/run_unit.lua
nvim --headless --clean -u NONE -l tests/run_integration.lua
```

- `tests/run_unit.lua` runs core and evaluation tests with `_G.vim = nil` to enforce Neovim independence.
- `tests/run_integration.lua` verifies Neovim 0.12 observation APIs, buffer/state restoration, keymap compatibility, storage, and end-to-end flows.

## Documentation

- [Product Specification](docs/PRODUCT.md)
- [Curriculum](docs/CURRICULUM.md)
- [Architecture](docs/ARCHITECTURE.md)
- [Evaluation](docs/EVALUATION.md)
- [Development Guidelines](AGENTS.md)

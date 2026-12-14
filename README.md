# Cadence

**Interactive Vim and Neovim learning platform.**

Cadence trains editing fluency through isolated interactive exercises, multi-signal evaluation, and adaptation to your real Neovim configuration. It requires **Neovim >= 0.12**, uses native Neovim APIs only, has zero third-party plugin dependencies, and never overwrites or imposes global keymaps.

## Installation

### `lazy.nvim` / LazyVim

```lua
return {
  "isaias-alt/cadence",
  opts = {},
}
```

For LazyVim, place this snippet in `lua/plugins/cadence.lua`. To lazy-load on specific commands, add `cmd = { "Cadence", "CadenceStart", "CadencePick", "CadenceReview" }` (note that `:checkhealth cadence` requires the plugin to be loaded).

### Native `vim.pack` (Neovim >= 0.12)

```lua
vim.pack.add({ "https://github.com/isaias-alt/cadence" })

-- Optional: customize defaults
require("cadence").setup({
  -- layout = "float",
  -- auto_check = true,
})
```

### Standalone CLI

```bash
git clone https://github.com/isaias-alt/cadence.git
ln -s "$(pwd)/cadence/bin/cadence" /usr/local/bin/cadence
```

After installing in Neovim, run `:checkhealth cadence` to verify your setup and `:help cadence` for full in-editor documentation.

## Quick start

### Standalone CLI

Run Cadence directly from any terminal (requires **Neovim >= 0.12**; optionally symlink `bin/cadence` onto your `PATH`):

```bash
./bin/cadence                  # Open interactive workspace (isolated clean Neovim)
./bin/cadence --user-config    # Open with your own Neovim configuration
./bin/cadence start delete-word-dw
./bin/cadence progress
```

### Inside Neovim

1. Open the interactive dual-pane workspace from any Neovim session:

```vim
:Cadence
```

2. Navigate exercises with `j`/`k`, inspect live previews on the right pane, and press `<CR>` to start. When you reach the target state in Normal mode, hybrid auto-check evaluates automatically after a short debounce (~200ms), or submit anytime with `:CadenceCheck`.

Built-in curriculum includes **77 interactive exercises across 23 topics**: basic/word/line/document/character navigation, operators (`d`/`c`/`y`/`gU`/`>>`), text objects (`iw`/`i"`/`a(`/`i{`/`it`/`ip`), insert entries, visual editing (character, line, and Visual Block `<C-v>`), search, replacement, registers, repeat/undo/redo (`u`, `<C-r>`, `.`), marks/jumps/change list (`'a`, `<C-o>`, `<C-i>`, `g;`), Ex commands (`:sort`, `:g`, `:join`, `:normal`, `:move`, `:copy`), Neovim native folds/quickfix/location list/diagnostics/alternate buffers/splits/tabs (window and tab exercises run inside isolated scratch tabs), multi-concept challenges, and optional macros.

## Key notation

Exercises and workspace hints use standard Vim key notation:

| Notation | Meaning | Example |
| --- | --- | --- |
| `<C-key>` | `Ctrl` + key | `<C-w>` = `Ctrl + w`, `<C-o>` = `Ctrl + o`, `<C-v>` = `Ctrl + v` |
| `<S-key>` | `Shift` + key | `<S-Tab>` = `Shift + Tab` |
| `<A-key>` / `<M-key>` | `Alt` / `Meta` + key | `<A-j>` = `Alt + j` |
| `<CR>` | `Enter` / `Return` | Start exercise or confirm Ex command |
| `<Esc>` | `Escape` | Return to Normal mode |
| `<Tab>` | `Tab` | Cycle workspace tabs |
| `<BS>` | `Backspace` | Return to menu from Result view |
| `<Space>` | `Space` | Spacebar |

> Note: In most terminals and Neovim configs, `<C-i>` and `<Tab>` share the same keycode (`0x09`). If `<C-i>` does not jump forward during exercises, check `:verbose nmap <Tab>` or `:CadenceInspect`.

## Standalone CLI

`bin/cadence` shares the same core engine, built-in exercises, and `progress.json` store as the Neovim plugin. Non-interactive subcommands run fast via `nvim --clean -l`, while interactive sessions launch an isolated Neovim workspace and exit cleanly when you press `q`:

| Command | Mode | Action |
| --- | --- | --- |
| `cadence [open [tab]]` | Interactive | Open the dual-pane workspace (`exercises`, `curriculum`, `progress`, `environment`) |
| `cadence start [id]` | Interactive | Start a specific exercise (or next recommended exercise) |
| `cadence review` | Interactive | Start a recommended review exercise based on attempt history |
| `cadence list [topic]` | CLI | List exercises with completion badges (supports `--json`) |
| `cadence packs` | CLI | List loaded external exercise packs (supports `--json`) |
| `cadence curriculum` | CLI | Show topics, prerequisites, and completion (supports `--json`) |
| `cadence progress` | CLI | Show attempt counts, skill proficiency, and weak areas (supports `--json`) |
| `cadence validate <path...>` | CLI | Validate custom exercise files or pack directories (supports `--json`) |
| `cadence reset-progress --yes` | CLI | Delete stored progress history |

Flags: `--storage <path>`, `--exercises <path>` (repeatable), `--pack <path>` (repeatable), `--user-config`, `--no-auto-check`, `--json`, `-y`/`--yes`, `-h`/`--help`, `-v`/`--version`.

To install globally on `PATH`:

```bash
ln -s "$(pwd)/bin/cadence" /usr/local/bin/cadence
```

## Workspace shortcuts

Local one-key actions apply only inside Cadence's read-only Menu and Result panes (never inside your files or globally):

| View | Keys | Action |
| --- | --- | --- |
| Menu | `j`/`k`, `<CR>` | Move selection and start/repeat exercise or topic |
| Menu | `1` `2` `3` `4` / `<Tab>` | Switch tabs (`Exercises`, `Curriculum`, `Progress`, `Environment`) |
| Menu | `R` | Start a recommended review exercise |
| Menu | `X` | Reset all progress (with confirmation) |
| Menu | `q` / `<Esc>` | Close Cadence and restore your window |
| Result | `n` / `<CR>` | Start next exercise (or retry on failure) |
| Result | `r` | Retry the same exercise |
| Result | `m` / `<BS>` | Return to the Exercises menu |
| Result | `q` / `<Esc>` | Close Cadence |

## Commands

| Command | Action |
| --- | --- |
| `:Cadence [tab]` | Open the dual-pane interactive workspace (`exercises`, `curriculum`, `progress`, `environment`) |
| `:CadencePick [topic]` | Open native selector (`vim.ui.select`) with completion badges |
| `:CadenceStart [id]` | Start a specific exercise (defaults to the first curriculum item) |
| `:CadenceCheck` | Submit the active exercise for evaluation immediately |
| `:CadenceRetry` | Restart the active or most recent exercise |
| `:CadenceHint` | Reveal the next progressive hint for the active exercise |
| `:CadenceCancel` | Cancel the active exercise and restore editor state |
| `:CadenceNext` | Start the next exercise in curriculum order |
| `:CadenceReview` | Start a recommended review exercise based on attempt history |
| `:CadenceList [topic]` | List available exercises, optionally filtered by topic |
| `:CadencePacks` | List loaded external exercise packs |
| `:CadenceLoadPack <path>` | Load an exercise pack directory or `pack.lua` manifest at runtime |
| `:CadenceCurriculum` | Show curriculum topics, prerequisites, completion, and skippable topics |
| `:CadenceProgress` | Show attempt summary, skill proficiency, and weak areas |
| `:CadenceResetProgress[!]` | Delete all recorded progress history (add `!` to skip confirmation) |
| `:CadenceInspect` | Inspect Neovim options, shadowed core keys, and semantic declarations |
| `:CadenceDismiss` | Close the standalone evaluation result float |

## Configuration

`plugin/cadence.lua` initializes Cadence with defaults on Neovim `>= 0.12`. Call `setup()` to customize options, configure opt-in buffer-local practice keymaps, load custom exercises, or declare custom Lua callback mappings:

```lua
require("cadence").setup({
  notify = true,
  ui = true,
  layout = "current_window",
  auto_check = true,
  auto_check_debounce_ms = 200,
  persist = true,
  storage_path = nil,
  keymaps = {
    check = nil,
    retry = nil,
    hint = nil,
    cancel = nil,
  },
  exercise_packs = { "/path/to/my-pack" },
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

- Set `layout = "float"` if you also want direct `:CadenceStart` calls to open inside the dual-pane floating workspace.
- Set `auto_check = false` if you prefer strictly manual submission (`:CadenceCheck` or an opt-in `keymaps.check`).
- Cadence restores your window, buffer, cursor, quickfix list (when used), and modified window-local options after every exercise, without modifying global registers.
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
  hints = {
    "Search forward with /old.",
    "Replace the word with ciwnew<Esc>.",
  },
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

## Exercise packs

Share or import collections of exercises as a directory (either plain `*.lua` files or with a `pack.lua` manifest):

```lua
return {
  id = "refactoring-drills",
  name = "Refactoring Drills",
  version = "1.0.0",
  description = "Real-world text refactoring exercises",
  author = "your-name",
  exercises = {
    "exercises/args.lua",
    "exercises/blocks.lua",
  },
}
```

- Load in Neovim via `setup({ exercise_packs = { "/path/to/pack" } })` or at runtime with `:CadenceLoadPack /path/to/pack`.
- Load or validate from the CLI via `cadence --pack /path/to/pack`, `cadence packs --pack /path/to/pack`, and `cadence validate /path/to/pack`.
- Relative paths inside `pack.lua` are restricted to the pack directory (`..` and absolute paths are rejected).

## Testing

```bash
nvim -l tests/run_unit.lua
nvim --headless --clean -u NONE -l tests/run_integration.lua
```

To try a local checkout inside Neovim without installing:

```bash
nvim -c "set rtp+=. | runtime plugin/cadence.lua"
```

- `tests/run_unit.lua` runs core and evaluation tests with `_G.vim = nil` to enforce Neovim independence.
- `tests/run_integration.lua` verifies Neovim 0.12 observation APIs, dual-pane floating workspace, hybrid auto-check, buffer/state restoration, keymap compatibility, storage, and end-to-end flows.

## Documentation

- Vimdoc manual: `:help cadence` ([doc/cadence.txt](doc/cadence.txt))
- Healthcheck: `:checkhealth cadence`
- [Product Specification](docs/PRODUCT.md)
- [Curriculum](docs/CURRICULUM.md)
- [Architecture](docs/ARCHITECTURE.md)
- [Evaluation](docs/EVALUATION.md)
- [Development Guidelines](AGENTS.md)

## Contributing

Contributions (bug fixes, new exercises, packs, and docs) are welcome. Read [CONTRIBUTING.md](CONTRIBUTING.md) for local setup, architecture constraints, validation commands, and pull request guidelines.

## License

MIT ([LICENSE](LICENSE))

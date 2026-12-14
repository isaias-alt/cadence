# Contributing to Cadence

Thank you for helping improve Cadence. This guide covers local setup, architectural rules, adding exercises, and the checks required before opening a pull request.

## Quick path

1. Clone the repository and launch Neovim (`>= 0.12`) with the checkout on `runtimepath`:

```bash
git clone https://github.com/isaias-alt/cadence.git
cd cadence
nvim -c "set rtp+=. | runtime plugin/cadence.lua"
```

2. Run the full verification suite:

```bash
nvim -l tests/run_unit.lua
nvim --headless --clean -u NONE -l tests/run_integration.lua
sh -n bin/cadence
./bin/cadence validate exercises/core/*.lua
```

3. Make focused changes, add tests, and open a pull request.

## Non-negotiable project rules

| Area | Rule |
| --- | --- |
| Neovim target | Neovim `>= 0.12`, native APIs only, zero third-party plugin dependencies. |
| Core isolation | `lua/cadence/core/`, `lua/cadence/evaluation/`, `lua/cadence/exercises/`, and `lua/cadence/interface/cli/{args,runner}.lua` must stay pure Lua (`_G.vim == nil`). |
| Keymap safety | Never overwrite user keymaps, impose global mappings, or mutate global registers. |
| Lua comments | Do not write comments in Lua source files. Only `TODO:`, `FIXME:`, and `NOTE:` are allowed (enforced in CI; see [AGENTS.md](AGENTS.md)). |
| State safety | Exercises must run in isolated scratch buffers/tabs and restore user editor state on exit. |

## Adding or editing exercises

1. Add or update an exercise table under `exercises/core/` (or create a standalone pack directory with `pack.lua`).
2. Verify all documented Ex command abbreviations against real Neovim (`vim.fn.fullcommand()`).
3. Include `relevant_keys` for any Normal-mode key that user configs may shadow (for example `<C-i>` / `<Tab>`).
4. Validate your exercise file or pack with the CLI:

```bash
./bin/cadence validate exercises/core/<topic>.lua
./bin/cadence validate /path/to/my-pack
```

5. Add an integration test in `tests/integration/` exercising the real keys end to end.

## Commit messages

Use short `domain: message` commits:

- `feat: add visual block change exercise`
- `fix: accept :lne abbreviation for :lnext`
- `docs: clarify key notation in README`
- `test: cover isolated tab banner visibility`

## Pull request checklist

- [ ] `nvim -l tests/run_unit.lua` passes (`_G.vim == nil`)
- [ ] `nvim --headless --clean -u NONE -l tests/run_integration.lua` passes
- [ ] `./bin/cadence validate exercises/core/*.lua` passes
- [ ] `sh -n bin/cadence` passes (if `bin/cadence` changed)
- [ ] No disallowed comments in `.lua` files (`AGENTS.md` §6)
- [ ] `README.md` and `doc/cadence.txt` updated for user-facing changes

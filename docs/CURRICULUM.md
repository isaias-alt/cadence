# Cadence Curriculum

## 1. Purpose

The Cadence curriculum defines the knowledge and skills users can develop through continuous practice with Vim and Neovim.

It is not a finite course. The default curriculum provides a structured learning path, but users can repeat exercises indefinitely, revisit completed topics, and add custom exercises.

Completing the default curriculum does not mean completing Cadence.

## 2. Curriculum principles

- Teach native Vim and Neovim behavior before user-specific configuration.
- Progress from individual skills to complex editing workflows.
- Combine previously learned concepts throughout the curriculum.
- Provide enough exercises to reinforce each topic.
- Allow exercises to be repeated indefinitely.
- Support custom exercises without requiring changes to Cadence's core.
- Evaluate practical proficiency, not only task completion.
- Allow users to skip topics when they demonstrate existing proficiency.
- Keep macros optional.
- Do not depend on third-party plugins.
- Do not include Vimscript.

## 3. Learning stages

The curriculum has two mandatory stages and one optional stage.

### Stage 1: Native behavior

Users learn the original behavior and functionality of Vim and Neovim.

### Stage 2: User configuration

Users apply their knowledge using their actual Neovim configuration, mappings, options, and declared custom behavior.

### Optional stage: Automation

Users can learn macros and reusable editing workflows.

---

# Stage 1: Native behavior

## Block A: Editing fundamentals

### 1. Editor fundamentals

- Modal editing.
- Normal mode.
- Insert mode.
- Visual mode.
- Visual Line mode.
- Visual Block mode.
- Command-line mode.
- Switching between modes.
- Understanding editor state.
- Basic command composition.

### 2. Basic navigation

- `h`, `j`, `k`, `l`.
- Repeated movements using counts.
- Movement composition.
- Cursor positioning.
- Understanding character and line boundaries.

### 3. Word motions

- `w`, `W`.
- `b`, `B`.
- `e`, `E`.
- `ge`, `gE`.
- Word versus WORD.
- Punctuation and whitespace behavior.
- Movement counts.

### 4. Line navigation

- `0`.
- `^`.
- `$`.
- `g_`.
- First non-blank character.
- End of line.
- Line-relative movement.

### 5. Document navigation

- `gg`, `G`.
- Line-number navigation.
- `{`, `}`.
- `Ctrl-d`, `Ctrl-u`.
- `Ctrl-f`, `Ctrl-b`.
- `H`, `M`, `L`.
- Screen-relative navigation.
- Jumping to document positions.

### 6. Character navigation

- `f`, `F`.
- `t`, `T`.
- `;`, `,`.
- Repeated character searches.
- Combining character navigation with operators.

## Block B: Modal editing

### 7. Operators

- Delete: `d`.
- Change: `c`.
- Yank: `y`.
- Indentation: `>`, `<`.
- Formatting: `=`.
- Case transformations: `gu`, `gU`, `g~`.
- Combining operators with motions.
- Operator-pending mode.
- Counts and operator combinations.

### 8. Text objects

- Words: `iw`, `aw`.
- Sentences: `is`, `as`.
- Paragraphs: `ip`, `ap`.
- Quotes: `i"`, `a"`, `i'`, `a'`.
- Parentheses: `i(`, `a(`.
- Brackets: `i[`, `a[`.
- Braces: `i{`, `a{`.
- Tags: `it`, `at`.
- Nested text objects.
- Combining text objects with operators.

### 9. Insert and replace modes

- `i`, `I`.
- `a`, `A`.
- `o`, `O`.
- `s`, `S`.
- `C`.
- `R`.
- `r`.
- `gi`.
- `Ctrl-a`, `Ctrl-o` where applicable.
- Inserting text through different entry points.
- Repeating insertions.
- Returning to Normal mode efficiently.

### 10. Visual editing

- Character-wise selection.
- Line-wise selection.
- Block-wise selection.
- `v`, `V`, `Ctrl-v`.
- Changing selection boundaries.
- Editing selected text.
- Operators on selections.
- Block insertion and deletion.
- Repeating visual operations.

### 11. Search and navigation

- `/`, `?`.
- `n`, `N`.
- `*`, `#`.
- Search direction.
- Search history.
- Search offsets.
- Search patterns and basic regular expressions.
- Combining search with operators.
- Search-related options.

### 12. Replacement

- `r`, `R`.
- `:s`.
- Range-based substitutions.
- Global substitutions.
- Confirmation during substitution.
- Replacing selected text.
- Substitution flags.
- Combining search and replacement.

## Block C: Editing proficiency

### 13. Registers

- Unnamed register.
- Named registers.
- Numbered registers.
- Small-delete register.
- Black-hole register.
- Yank and delete behavior.
- Register selection.
- Pasting with `p`, `P`.
- Register inspection.
- System clipboard integration.
- Register-aware editing workflows.

### 14. Undo, redo, and repeat

- `u`.
- `Ctrl-r`.
- `.`.
- Undo boundaries.
- Insert-mode undo behavior.
- Undo history.
- Repeating operations.
- Understanding repeatable commands.

### 15. Marks and jumps

- Local marks.
- Global marks.
- Setting and navigating marks.
- Jump list.
- Change list.
- `Ctrl-o`, `Ctrl-i`.
- `''`, ````.
- Navigating between editing locations.
- Combining marks with editing operations.

### 16. Advanced motions

- `g` command family.
- `g;`, `g,`.
- `g0`, `g^`, `g$`.
- `gj`, `gk`.
- `g*`, `g#`.
- Additional native motions.
- Motion counts and combinations.
- Advanced cursor positioning.

### 17. Ex commands

- Command-line editing.
- Command history.
- Command completion.
- Line ranges.
- Relative and absolute ranges.
- `:normal`.
- `:global`.
- `:sort`.
- `:join`.
- `:move`.
- `:copy`.
- `:delete`.
- `:put`.
- Executing commands over ranges.
- Combining Ex commands with editing workflows.

### 18. Advanced editing patterns

- Complex operator-motion combinations.
- Nested text transformations.
- Multiline editing.
- Repeated structural changes.
- Efficient refactoring of text.
- Combining search, registers, marks, and operators.
- Solving editing tasks with multiple possible approaches.

## Block D: Neovim native functionality

### 19. Buffers

- Buffer concepts.
- Creating buffers.
- Listing buffers.
- Switching buffers.
- Buffer navigation.
- Buffer lifecycle.
- Hidden buffers.
- Modified buffers.
- Buffer-specific commands and options.

### 20. Windows

- Window concepts.
- Horizontal splits.
- Vertical splits.
- Creating and closing windows.
- Navigating between windows.
- Resizing windows.
- Moving windows.
- Window layouts.
- Window-specific options.
- Native window navigation shortcuts.

### 21. Tab pages

- Tab page concepts.
- Creating and closing tab pages.
- Switching tab pages.
- Reordering tab pages.
- Tab page navigation.
- Understanding the relationship between tabs, windows, and buffers.

### 22. File and directory navigation

- Native file and directory commands.
- Exploring the current working directory.
- Changing working directories.
- Opening files.
- Navigating between files.
- File-related Ex commands.
- Working with paths and locations.

### 23. Command-line workflow

- Command-line mode.
- Command history.
- Command completion.
- Command-line window.
- Command ranges.
- Command composition.
- Native editor shortcuts.
- Efficient command execution.

### 24. Quickfix and location lists

- Quickfix concepts.
- Opening and closing quickfix lists.
- Navigating entries.
- Filtering and managing entries.
- Location lists.
- Differences between quickfix and location lists.
- Applying operations to lists of locations.

### 25. Folds

- Fold concepts.
- Manual folds.
- Indentation-based folds.
- Expression-based folds.
- Opening and closing folds.
- Fold navigation.
- Fold levels.
- Fold-related options.

### 26. Integrated terminal

- Opening terminal buffers.
- Terminal mode.
- Switching between terminal and Normal mode.
- Terminal navigation.
- Terminal buffer management.
- Sending input to terminal processes.
- Working with terminal windows.

### 27. Built-in LSP

- LSP concepts.
- Starting and attaching language servers.
- Go to definition.
- Go to declaration.
- Go to implementation.
- Find references.
- Document symbols.
- Workspace symbols.
- Rename.
- Code actions.
- Hover information.
- Signature help.
- Native LSP navigation shortcuts.

### 28. Diagnostics

- Diagnostic concepts.
- Reading diagnostics.
- Navigating diagnostics.
- Diagnostic severity.
- Diagnostic lists.
- Diagnostic display options.
- Integration with quickfix and location lists.

## Block E: Native configuration

### 29. Options

- Global options.
- Buffer-local options.
- Window-local options.
- Reading and changing options.
- Option scopes.
- Common editing options.
- Search options.
- Display options.
- Behavior customization.

### 30. Key mappings

- Native mapping concepts.
- Mapping modes.
- `map`, `nmap`, `imap`, `vmap`, and related commands.
- Non-recursive mappings.
- `vim.keymap.set`.
- Mapping descriptions.
- Mapping inspection.
- Mapping scopes.
- Mapping conflicts.
- Native mapping behavior.

### 31. Autocommands

- Autocommand concepts.
- Events.
- Patterns.
- Autocommand groups.
- Creating and deleting autocommands.
- Event-driven editor behavior.

### 32. Lua configuration

- Neovim Lua environment.
- Configuration structure.
- Lua modules.
- Loading configuration.
- `vim` API basics.
- Accessing editor state.
- Interacting with buffers and windows.
- Executing commands through Lua.

### 33. Editor customization

- User commands.
- Lua functions.
- Custom command behavior.
- Native API usage.
- Configuration organization.
- Understanding the relationship between options, mappings, commands, and autocommands.

---

# Stage 2: User configuration

This stage applies native knowledge to the user's actual environment.

It is not a separate replacement curriculum. It adapts existing learning objectives to the user's configuration.

### 34. Configuration discovery

- Inspecting existing mappings.
- Inspecting mapping modes and scopes.
- Inspecting options.
- Inspecting available commands.
- Identifying conflicts.
- Detecting configuration that cannot be interpreted automatically.
- Identifying behavior that requires explicit user declarations.

### 35. Mapping adaptation

- Performing native learning objectives through custom mappings.
- Understanding differences between native and mapped behavior.
- Adapting exercise instructions.
- Handling mappings that shadow native keys.
- Handling mappings that depend on mode or context.

### 36. Custom behavior

- Declaring custom mapping semantics.
- Describing custom commands.
- Defining custom behavior for evaluation.
- Handling Lua callbacks that cannot be inferred.
- Distinguishing known behavior from unknown behavior.

### 37. Environment adaptation

- Adapting exercises to editor options.
- Respecting buffer and window settings.
- Respecting keyboard and input configuration.
- Handling different editor states.
- Avoiding assumptions about physical keyboard layouts.

### 38. Personalized workflows

- Combining native functionality with user mappings.
- Practicing actual user workflows.
- Solving tasks with the user's configuration.
- Applying custom commands and declared behavior.
- Identifying inefficient or conflicting workflows.

### 39. Continuous mastery

- Repeating previously completed exercises.
- Revisiting weak skills.
- Generating adapted exercises.
- Practicing mixed concepts.
- Increasing difficulty based on performance.
- Maintaining long-term skill retention.

---

# Optional stage: Automation

Macros and automation are not prerequisites for completing the main curriculum.

### O1. Macros

- Recording macros.
- Executing macros.
- Repeating macros.
- Register-based macro storage.
- Understanding macro execution.

### O2. Macro composition

- Combining macros with registers.
- Reusing existing macros.
- Applying macros to repeated structures.
- Handling different starting states.

### O3. Reusable workflows

- Building repeatable editing sequences.
- Combining motions and macros.
- Designing workflows for repetitive transformations.
- Evaluating the reliability of repeated operations.

### O4. Advanced automation

- Applying macros across multiple lines.
- Combining macros with Ex commands.
- Handling variable text structures.
- Understanding limitations of recorded sequences.

---

# Exercise model

Every curriculum phase should contain multiple exercise types.

## Focused exercises

Train one specific concept or skill.

## Applied exercises

Use a skill in a realistic editing task.

## Combined exercises

Require multiple previously learned concepts. These exercises must appear throughout the curriculum, not only at the end.

## Challenge exercises

Present a goal with fewer instructions, allowing different valid approaches.

## Review exercises

Revisit previously learned concepts to reinforce retention.

## Exercise progression

Exercises should progressively increase in:

- Text complexity.
- Number of required operations.
- Number of concepts involved.
- Ambiguity of the task.
- Independence required from the learner.

There is no fixed maximum number of exercises.

---

# Curriculum completion

The default curriculum provides a recommended learning path, not a permanent restriction.

Users must be able to:

- Repeat completed exercises.
- Practice any available topic.
- Skip topics after demonstrating proficiency.
- Revisit previously completed phases.
- Add custom exercises.
- Import and share exercises.
- Continue practicing after completing the default curriculum.

The curriculum should remain extensible without requiring modifications to Cadence's core learning model.

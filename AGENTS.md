# AGENTS.md

## 1. Project Context

This repository contains an interactive Vim motions training platform.

The initial implementation targets Neovim using Lua and native Neovim APIs.

The project must prioritize editor integration, user configuration compatibility, maintainability, and a well-defined learning model.

Refer to `docs/PRODUCT.md` for the product specification.

## 2. General Development Principles

- Prefer simple, maintainable solutions.
- Avoid unnecessary abstractions.
- Avoid premature optimization.
- Follow existing architectural decisions.
- Keep responsibilities clearly separated.
- Do not introduce dependencies without a concrete justification.
- Prefer native Neovim APIs over third-party dependencies.
- Do not implement functionality that already exists in Neovim without a valid reason.

## 3. Plugin Independence

The application must not depend on other Neovim plugins.

Never assume the user has Telescope, Oil, LazyGit, a file explorer, or any other third-party plugin installed.

All core functionality must work with a standard Neovim installation.

Third-party integrations, if introduced later, must remain optional.

## 4. Keymap Compatibility

Respect the user's existing Neovim configuration.

- Never overwrite existing user mappings.
- Never impose mandatory keymaps.
- Inspect mappings using native Neovim APIs.
- Support explicit configuration for custom mappings.
- Do not assume that default Vim keybindings are unchanged.
- Avoid modifying global editor behavior.
- Do not interfere with existing plugins or user configuration.

When a mapping cannot be interpreted reliably, request explicit semantic configuration rather than making assumptions.

## 5. Code Quality

- Write readable and maintainable Lua.
- Use descriptive names.
- Keep functions focused on a single responsibility.
- Avoid unnecessary state.
- Handle errors explicitly.
- Avoid hidden side effects.
- Keep interfaces between components clear.
- Write tests for important behavior.

## 6. Code Comments Policy

**Do not write comments in source code.**

The only permitted comment annotations are:

- `TODO`: Work that remains to be implemented.
- `FIXME`: Known issues requiring correction.
- `NOTE`: Important technical considerations that must remain visible.

Do not add explanatory comments, function descriptions, inline explanations, or redundant documentation.

Improve naming, structure, and code organization instead of explaining unclear code through comments.

This restriction applies to source code, not Markdown documentation.

## 7. Architecture

Keep the learning model independent of the user interface.

Separate responsibilities such as:

- Lesson definitions.
- Exercise definitions.
- Exercise execution.
- Validation.
- Evaluation.
- Progression.
- Persistence.
- User interface.

Do not couple curriculum definitions directly to Neovim UI implementation.

Prefer reusable components that can eventually support a standalone CLI.

## 8. Neovim Compatibility

- Use native Neovim APIs.
- Avoid deprecated APIs.
- Respect the user's current editor state.
- Avoid modifying buffers outside the active exercise.
- Restore editor state when leaving an exercise.
- Ensure that exercises cannot accidentally modify unrelated user files.

## 9. Testing

- Test core logic independently of the UI.
- Test exercise validation.
- Test keymap compatibility.
- Test error conditions.
- Test buffer state restoration.
- Avoid tests that depend on third-party plugins.

## 10. Documentation

Maintain documentation in Markdown.

Update relevant documentation when architectural decisions or product behavior change.

Do not leave documentation inconsistent with the implementation.

## 11. Development Workflow

Before implementing a feature:

1. Understand its purpose.
2. Review the existing architecture.
3. Identify affected components.
4. Consider edge cases.
5. Implement the smallest complete solution.
6. Add or update tests.
7. Update documentation when necessary.

Do not introduce features outside the agreed product scope without first evaluating their impact.

# Product Specification

## 1. Vision

Build an interactive Vim motions training platform that helps users develop speed, precision, and fluency when navigating and editing text.

The platform should teach users to think in Vim operations rather than individual keystrokes.

It should provide structured lessons, practical exercises, measurable progress, and adaptive training.

The initial implementation will target Neovim, with a future standalone CLI interface.

## 2. Core Principles

### 2.1 Editor independence

The training engine must not depend on third-party Neovim plugins.

Users must be free to use any combination of plugins, including Telescope, Oil, Neo-tree, nvim-tree, and others.

The platform must not require, replace, or interfere with these plugins.

### 2.2 User keymap awareness

The platform must respect the user's existing Neovim keymaps.

It must not assume that default Vim motions are necessarily mapped to their original keys.

Requirements:

- Inspect existing user mappings through Neovim APIs.
- Never overwrite existing user mappings.
- Never impose mandatory mappings.
- Support user-defined mappings through explicit configuration.
- Allow users to practice using their own configured keymaps.
- Identify mapping conflicts when they affect an exercise.

The platform must distinguish between default Vim motions and user-defined mappings.

Mappings whose behavior cannot be inferred automatically must be configurable explicitly.

### 2.3 Learning through practice

Learning must happen through interactive exercises rather than passive documentation.

Each lesson should introduce a concept, demonstrate its usage, and provide exercises that progressively increase in difficulty.

### 2.4 Measurable improvement

The platform should track:

- Accuracy.
- Execution efficiency.
- Exercise completion.
- Time spent.
- Repeated mistakes.
- Mastery of individual motions and concepts.

The objective is to measure actual proficiency, not simply memorization.

## 3. Target Users

- Developers migrating to Vim or Neovim.
- Existing Vim users seeking better editing efficiency.
- Users who understand basic motions but lack fluency.
- Experienced users wanting to improve advanced editing techniques.

## 4. Initial Platform

Neovim will be the first supported platform.

The initial implementation should use native Neovim APIs and Lua.

A standalone CLI is planned for a subsequent development phase.

The underlying learning model should remain independent of the user interface.

## 5. Core Features

### 5.1 Interactive lessons

Organized learning modules covering:

- Basic navigation.
- Word and WORD navigation.
- Line and document navigation.
- Operators.
- Text objects.
- Insert mode.
- Normal mode.
- Visual modes.
- Search and character navigation.
- Registers.
- Macros.
- Repetition and substitution.
- Advanced editing combinations.

### 5.2 Exercise engine

Exercises must support:

- Text navigation.
- Cursor positioning.
- Text selection.
- Text replacement.
- Text deletion.
- Text insertion.
- Multi-line editing.
- Search operations.
- Complex editing sequences.

Exercises should have explicit starting states and expected outcomes.

### 5.3 Evaluation

The platform should evaluate:

- Whether the intended result was achieved.
- Whether the appropriate Vim operations were used.
- Number of operations performed.
- Execution time.
- Accuracy and consistency.

Efficiency must not be measured exclusively by raw keystroke count.

The evaluation system should distinguish between a valid solution and an efficient solution.

### 5.4 Progression

Users should progress through lessons based on demonstrated proficiency.

The platform should support:

- Exercise history.
- Lesson completion.
- Skill-specific proficiency.
- Weakness identification.
- Repeated practice.
- Adaptive difficulty.

### 5.5 Keyboard awareness

The platform should support different keyboard layouts and user configurations.

The learning experience should not assume a particular physical keyboard.

Keyboard configuration must be independent of Vim motion semantics.

## 6. Development Roadmap

### Phase 1: Neovim MVP

- Plugin initialization.
- Lesson management.
- Exercise execution.
- Exercise validation.
- Basic progress tracking.
- Initial curriculum.

### Phase 2: Complete Curriculum

- All major Vim modes.
- Advanced navigation.
- Operators and text objects.
- Search and substitution.
- Registers and macros.
- Complex editing exercises.

### Phase 3: Evaluation and Progression

- Efficiency scoring.
- Accuracy metrics.
- Skill proficiency.
- Exercise history.
- Adaptive difficulty.
- Repetition scheduling.

### Phase 4: Standalone CLI

- Terminal interface.
- Independent training sessions.
- Shared curriculum and exercise definitions.
- Shared progress model.

## 7. Non-Goals

The project is not intended to:

- Replace Neovim.
- Replace existing Neovim plugins.
- Provide a complete Neovim configuration.
- Enforce a particular keymap.
- Teach Lua or Neovim plugin development as its primary purpose.
- Optimize a user's keyboard layout automatically.

## 8. Success Criteria

The project is successful when users can:

1. Learn Vim motions through structured practice.
2. Practice using their existing keymaps.
3. Measure their editing efficiency.
4. Identify weaknesses in their editing workflow.
5. Demonstrate measurable improvement over time.
6. Use the same learning system through different interfaces.

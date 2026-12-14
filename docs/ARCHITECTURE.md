# Cadence Architecture

## 1. Purpose

This document defines the architectural principles, components, and responsibilities of Cadence.

Cadence is an extensible learning and practice platform for Vim and Neovim. Its architecture must support interactive exercises, continuous evaluation, custom content, and adaptation to different user configurations.

The initial implementation targets Neovim (`>= 0.12`) using Lua and native Neovim APIs.

The learning model must remain independent of the editor interface so that additional interfaces, including a standalone CLI, can be implemented later.

## 2. Architectural principles

- Separate learning logic from editor integration.
- Use native Neovim APIs for the initial implementation.
- Keep the learning model independent of Neovim.
- Do not require third-party plugins.
- Never overwrite user mappings.
- Never impose mandatory mappings.
- Treat user configuration as an input to the learning environment.
- Support custom exercises without modifying core modules.
- Keep exercise definitions declarative where practical.
- Make evaluation deterministic whenever the available signals allow it.
- Explicitly represent uncertainty when an action cannot be reliably attributed.
- Keep modules independently testable.

## 3. High-level architecture

Cadence should be divided into four primary layers.

### Interface layer

Responsible for interaction with the user.

Implemented interface:

- Neovim plugin (`lua/cadence/interface/neovim/`).

Validation helper for CI and contributors:

- `scripts/validate.lua` (run with `nvim --clean -l scripts/validate.lua`).

Future interfaces (including a standalone CLI) can attach to the same editor-independent core layer without modifying learning or evaluation logic.

The interface must not own curriculum rules, exercise definitions, or scoring logic.

### Integration layer

Connects Cadence with the host environment.

Initial responsibilities:

- Neovim API access.
- Buffer and window interaction.
- Input and command observation.
- Mapping discovery.
- Option discovery.
- Editor state inspection.
- Session lifecycle.

Future implementations may provide equivalent capabilities for other interfaces.

### Core learning layer

Contains editor-independent learning concepts.

Responsibilities:

- Curriculum management.
- Exercise loading.
- Exercise execution lifecycle.
- Exercise state.
- Learning objectives.
- Progression.
- User configuration model.
- Exercise validation.

### Evaluation layer

Responsible for determining how well the user completed an exercise.

Responsibilities:

- Input evidence processing.
- State comparison.
- Operation attribution.
- Result validation.
- Scoring.
- Skill measurements.
- Progress history.

## 4. Conceptual module structure

The following is a logical architecture, not a requirement to create every directory immediately.

```text
cadence/
├── lua/
│   └── cadence/
│       ├── init.lua
│       ├── interface/
│       │   └── neovim/
│       ├── integration/
│       │   └── neovim/
│       ├── core/
│       │   ├── curriculum/
│       │   ├── exercises/
│       │   ├── sessions/
│       │   ├── configuration/
│       │   └── progress/
│       ├── evaluation/
│       │   ├── capture/
│       │   ├── evidence/
│       │   ├── validation/
│       │   └── scoring/
│       └── infrastructure/
│           ├── storage/
│           └── logging/
├── exercises/
│   └── core/
├── tests/
├── docs/
└── README.md
```

The actual implementation may evolve as technical constraints become clearer.

## 5. Core components

### 5.1 Interface

The interface presents exercises and receives user interactions.

It must:

- Display exercise instructions.
- Display relevant editor context.
- Start, pause, resume, and finish sessions.
- Present evaluation results.
- Display progression and skill information.
- Allow users to access available exercises.

The interface must not implement scoring rules.

### 5.2 Editor adapter

The editor adapter provides a consistent interface between the learning core and the host editor.

For the initial implementation, it uses Neovim APIs.

Responsibilities:

- Read buffer contents.
- Read cursor positions.
- Inspect selections.
- Inspect editor modes.
- Inspect windows and buffers.
- Apply controlled exercise setup in an isolated scratch buffer (inside the current window or a dedicated floating workspace pane).
- Observe supported editor events.
- Restore the user's window, buffer, cursor, quickfix list (when used), and modified local options after an exercise without mutating global registers.

The core must not directly depend on Neovim API objects.

### 5.3 Input observer

The input observer collects evidence about how an exercise was performed.

Potential evidence includes:

- Input sequences.
- Editor modes.
- Commands.
- Mapping activations.
- Observable operations.
- Relevant timestamps.
- Session transitions.

Input capture must not interfere with normal editor behavior.

Neovim does not expose every user action as a perfectly attributable sequence. The observer must not claim certainty when the available evidence is incomplete.

### 5.4 State observer

The state observer captures relevant editor state.

Potential state includes:

- Buffer contents.
- Cursor position.
- Selection boundaries.
- Current mode.
- Active buffer.
- Active window.
- Relevant editor options.
- Exercise-specific state.

State observation is separate from input observation.

### 5.5 Curriculum manager

Responsible for:

- Organizing learning stages and phases.
- Resolving prerequisites.
- Finding available exercises.
- Tracking curriculum completion.
- Supporting optional content.
- Supporting custom curriculum extensions.

The curriculum manager must not assume that completing every phase is mandatory before accessing other exercises.

### 5.6 Exercise manager

Responsible for:

- Loading exercise definitions.
- Validating exercise metadata.
- Creating exercise sessions.
- Preparing initial state.
- Managing exercise lifecycle.
- Applying exercise constraints.
- Invoking evaluation after completion.

Exercise content must be independent of the interface.

### 5.7 Configuration resolver

Responsible for understanding the user's environment.

It should discover:

- Existing mappings.
- Mapping modes.
- Mapping scopes.
- Relevant editor options.
- Available commands.
- Supported native behavior.

It must distinguish:

- Native behavior.
- User-defined mappings.
- Declared custom semantics.
- Unknown or ambiguous behavior.

Mappings implemented through arbitrary Lua callbacks cannot always be understood automatically.

Cadence must support explicit semantic declarations for behavior that cannot be inferred.

### 5.8 Adaptation engine

Responsible for adapting learning objectives to the user's configuration.

The same exercise objective may have different instructions or valid input sequences depending on the user's environment.

The adaptation engine must preserve the original learning objective.

It must not silently redefine the behavior being taught.

### 5.9 Evaluation engine

Combines evidence from the input observer and state observer.

It evaluates:

- Whether the target state was achieved.
- Whether the expected operation was performed.
- Whether the operation was consistent with the learning objective.
- How efficiently the task was completed.
- How reliable the evidence is.

Detailed scoring rules belong in `EVALUATION.md`.

### 5.10 Progress manager

Responsible for long-term learning information.

It should track:

- Completed exercises.
- Repeated attempts.
- Skill proficiency.
- Historical results.
- Weak areas.
- Review recommendations.
- Curriculum progression.

Progress must remain available after completing the default curriculum.

### 5.11 Exercise registry

Provides an extensible way to discover and load exercise content.

It should support:

- Built-in exercises.
- User-created exercises.
- Imported exercise collections.
- Future community collections.

Custom content must not require modifying the core implementation.

## 6. Exercise definition model

Exercise definitions should be declarative where practical.

A conceptual exercise definition may contain:

- Unique identifier.
- Title.
- Description.
- Curriculum references.
- Difficulty.
- Required concepts.
- Initial editor state.
- Target state.
- Constraints.
- Accepted behavior.
- Evaluation criteria.
- Hints.
- Tags.

The exercise format must distinguish between the desired outcome and the acceptable ways to achieve it.

An exercise may accept multiple valid solutions, while another may explicitly train a particular operation.

Custom exercise definitions must be validated before execution.

## 7. Native behavior and user configuration

Cadence has a strict learning order.

### First: native behavior

Exercises teach original Vim and Neovim behavior.

The native behavior model must not depend on the user's mappings.

### Second: user configuration

Cadence discovers and interprets the user's configuration where possible.

Exercises are then adapted to the user's actual environment.

The configuration resolver must never overwrite or silently change existing user configuration.

Cadence must not require the user to disable plugins or modify their configuration.

Third-party plugins are outside the default curriculum and are not dependencies of the core system.

## 8. Exercise session lifecycle

A typical exercise session follows this sequence:

1. Load the exercise definition.
2. Validate the exercise.
3. Inspect the current environment.
4. Resolve relevant native or user-specific behavior.
5. Prepare the initial exercise state.
6. Start input and state observation.
7. Allow the user to perform the task.
8. Detect completion via hybrid auto-check (debounced passive state match in Normal mode, configurable) or explicit submission (`:CadenceCheck` / opt-in buffer-local check keymap, excluded from attempt evidence), or user cancellation (`:CadenceCancel` / `cancel()`).
9. Collect final state and available evidence.
10. Evaluate the result.
11. Store the attempt.
12. Present feedback and progression information.

The lifecycle must support repeated attempts without requiring the user to restart Cadence.

## 9. Persistence

Persistence must support:

- Exercise attempts.
- Evaluation results.
- Skill proficiency.
- Curriculum progression.
- User preferences.
- Custom exercise metadata.

The initial persistence implementation should favor simplicity and reliability.

The architecture should not require a remote account or backend for local practice.

Storage details can evolve independently from the learning model.

## 10. Extensibility

Cadence must support growth in three directions:

### Exercise extensibility

Users can create and import new exercises.

### Curriculum extensibility

New topics, phases, and optional modules can be added without changing the learning core.

### Interface extensibility

A future CLI can reuse the learning model and evaluation system.

The initial Neovim implementation must not make the core learning model dependent on Neovim-specific UI concepts.

## 11. Testing strategy

Testing should cover:

- Core learning logic.
- Exercise definition validation.
- Exercise lifecycle.
- Configuration discovery.
- Mapping interpretation.
- State observation.
- Input evidence collection.
- Evaluation rules.
- Progress persistence.
- Neovim integration.
- Custom exercise loading.

Core modules should be testable without launching Neovim whenever practical.

Integration tests must verify behavior inside supported Neovim versions.

## 12. Architectural constraints

- Do not implement a separate Vim motion parser when Neovim already provides the relevant behavior.
- Do not assume every mapping can be semantically inferred.
- Do not claim perfect input attribution when the editor does not provide sufficient evidence.
- Do not modify user configuration without explicit authorization.
- Do not depend on third-party plugins.
- Do not put curriculum-specific scoring logic inside the interface.
- Do not make the core learning model depend on Neovim API types.
- Do not make completion of the default curriculum a terminal state.

# Cadence Evaluation

## 1. Purpose

This document defines how Cadence evaluates exercise attempts and measures user proficiency.

Cadence must evaluate both the result of an editing task and the process used to achieve it.

A correct final buffer does not necessarily demonstrate proficiency in the concept being trained.

For example, deleting a word character by character and using `ciw` may produce the same final text, but they demonstrate different levels of Vim fluency.

Evaluation must therefore combine state validation and input evidence.

## 2. Evaluation principles

- Evaluate outcomes and editing behavior.
- Evaluate the skill targeted by the exercise.
- Support multiple valid solutions when appropriate.
- Distinguish required operations from optional optimizations.
- Avoid rewarding unnecessary complexity.
- Account for user configuration when evaluating adapted exercises.
- Treat incomplete evidence as uncertainty, not as proof of failure.
- Preserve historical attempts.
- Support continuous evaluation after completing the default curriculum.
- Do not make speed the primary measure of proficiency.

## 3. Evaluation dimensions

Every exercise may use some or all of the following dimensions.

### 3.1 Outcome correctness

Determines whether the user achieved the intended result.

Possible signals:

- Final buffer content.
- Cursor position.
- Selection state.
- Active mode.
- Relevant editor state.
- Exercise-specific conditions.

Outcome correctness is the fundamental requirement for successful completion.

### 3.2 Operation correctness

Determines whether the user used operations consistent with the exercise's learning objective.

Examples:

- Using an operator with a motion.
- Using a text object.
- Navigating through a search result.
- Using a register.
- Using native Neovim functionality.

The evaluation engine must distinguish exercises that allow any valid solution from exercises designed to train a specific operation.

### 3.3 Efficiency

Measures how directly the user completed the task.

Potential signals:

- Number of relevant operations.
- Number of unnecessary operations.
- Repeated corrections.
- Redundant navigation.
- Use of efficient command combinations.
- Completion time, when meaningful.

Efficiency should be measured relative to the exercise's accepted solutions.

The shortest input sequence is not automatically the best solution.

### 3.4 Precision

Measures whether the user performed the intended transformation without unintended changes.

Potential signals:

- Correct target selection.
- Correct range of modification.
- Unintended buffer changes.
- Incorrect cursor positioning.
- Unnecessary modifications outside the target.

### 3.5 Fluency

Measures how consistently the user can apply a skill.

Potential signals:

- Success across different exercises.
- Success across repeated attempts.
- Reduced unnecessary operations.
- Correct use of a skill in combined exercises.
- Retention over time.

Fluency cannot be established by a single successful attempt.

## 4. Input evidence and state evidence

The evaluation engine uses two complementary evidence sources.

### Input evidence

Captures how the user interacted with the editor.

Possible information:

- Input sequences.
- Mode transitions.
- Commands.
- Mapping activations.
- Observable editing operations.
- Relevant timestamps.

Input evidence helps determine which skills were used.

### State evidence

Captures the editor state before, during, and after an exercise.

Possible information:

- Buffer contents.
- Cursor position.
- Selection.
- Current mode.
- Active buffer and window.
- Exercise-specific state.

State evidence verifies whether the task was completed correctly.

### Evidence combination

Neither source is sufficient on its own.

Input evidence can reveal the approach, but does not guarantee that the intended result was achieved.

State evidence can verify the result, but does not necessarily reveal how it was achieved.

The evaluation engine combines both sources and records the reliability of its conclusions.

## 5. Exercise evaluation modes

Exercises must declare their evaluation requirements.

### Outcome-based

The user may use any valid method.

The final state is the primary evaluation criterion.

### Skill-based

The exercise explicitly trains a particular concept or operation.

The evaluation must verify that the relevant behavior was used when sufficient evidence is available.

### Workflow-based

The exercise evaluates a sequence of related operations.

The evaluator considers both the final result and the sequence of observable actions.

### Adapted

The exercise uses the user's configuration.

Evaluation accepts behavior declared as equivalent to the relevant native operation.

The original learning objective must remain unchanged.

## 6. Exercise result

An exercise result should contain:

- Exercise identifier.
- Attempt identifier.
- Completion status.
- Outcome correctness.
- Operation correctness.
- Precision.
- Efficiency.
- Evidence confidence.
- Feedback.
- Timestamp.
- Relevant skill measurements.

Not every dimension must produce a numeric score.

The system should distinguish between:

- Successful.
- Partially successful.
- Unsuccessful.
- Inconclusive.

An inconclusive result is appropriate when the available evidence cannot reliably establish how the task was performed.

## 7. Scoring

Scoring should be configurable per exercise.

The evaluation engine must not impose a single universal scoring formula on every exercise.

Each exercise declares:

- Required conditions.
- Accepted operations.
- Optional preferred operations.
- State validation rules.
- Relevant scoring dimensions.

A possible conceptual scoring model is:

- Outcome correctness: 40%.
- Operation correctness: 25%.
- Precision: 15%.
- Efficiency: 15%.
- Fluency: 5%.

These weights are initial design references, not fixed global rules.

An exercise that teaches a specific motion may prioritize operation correctness. An open-ended challenge may prioritize outcome correctness and precision.

### Scoring restrictions

- A failed outcome must not receive full credit merely because the user used the expected command.
- A correct outcome must not automatically imply mastery of the targeted skill.
- Time must not dominate the score.
- Repeated attempts must remain individually visible.
- Inconclusive evidence must not be treated as a confirmed incorrect operation.

## 8. Evidence confidence

The evaluator must track how reliable its observations are.

### High confidence

The relevant input and state transitions are observable and consistent.

### Medium confidence

The final state is clear, but some input attribution is incomplete.

### Low confidence

The evaluator cannot reliably determine how the result was achieved.

Confidence must affect feedback and operation scoring.

Cadence must never claim that it observed an exact command sequence if it only inferred the operation from the resulting state.

## 9. Skill proficiency

Cadence tracks proficiency by concept, not only by exercise.

Examples:

- Basic navigation.
- Word motions.
- Operators.
- Text objects.
- Search.
- Registers.
- Buffer navigation.
- Window management.
- LSP navigation.

Each skill can have a proficiency state:

1. Not introduced.
2. Introduced.
3. Practicing.
4. Developing.
5. Proficient.
6. Consistent.

Proficiency must be based on multiple attempts and different exercise contexts.

A single successful exercise must not establish mastery.

## 10. Continuous evaluation

Completing the default curriculum does not end evaluation.

Cadence must continue to:

- Accept new exercises.
- Evaluate repeated exercises.
- Reassess previously learned skills.
- Identify skills that need reinforcement.
- Measure progress over time.
- Support custom exercise collections.

The system should maintain a history of attempts rather than replacing previous results with the latest score.

## 11. Review and reinforcement

Cadence should use historical performance to recommend review exercises.

Relevant factors may include:

- Repeated failures.
- Low operation correctness.
- Low precision.
- Inconsistent performance.
- Long periods without practice.
- Weakness in combined exercises.

Review recommendations should not be based exclusively on the latest attempt.

Skills should be tested in different contexts to avoid confusing memorization of an exercise with actual proficiency.

## 12. Combined exercise evaluation

Combined exercises evaluate the user's ability to apply multiple concepts together.

They should:

- Identify the concepts involved.
- Validate the final result.
- Evaluate relevant operations.
- Avoid requiring one exact sequence unless explicitly intended.
- Update proficiency for each relevant skill.

A combined exercise should not automatically assign equal proficiency improvement to every concept involved.

The evaluator should consider which concepts were actually demonstrated.

## 13. Personalized evaluation

When the user has custom mappings or commands, evaluation must account for them.

The configuration resolver provides known semantic information to the evaluation engine.

A custom mapping may be considered equivalent to a native operation only when its behavior is sufficiently understood or explicitly declared.

If the behavior cannot be inferred or declared, Cadence must avoid assigning operation correctness based on assumptions.

The evaluator should still validate the final state when possible.

## 14. Custom exercise evaluation

Custom exercises must define their own evaluation requirements.

They may specify:

- Target state.
- Accepted operations.
- Required concepts.
- Optional preferred approaches.
- Constraints.
- Evaluation dimensions.

Custom exercises that only define an expected final state should use outcome-based evaluation.

More advanced definitions may include operation and workflow requirements.

Invalid or ambiguous evaluation definitions must be rejected or clearly reported before execution.

## 15. Progress reporting

Progress reports should help users understand their actual development.

They should include:

- Exercises attempted.
- Exercises completed.
- Success consistency.
- Skill proficiency.
- Historical performance.
- Areas requiring practice.
- Performance on combined exercises.

Reports must distinguish curriculum completion from skill mastery.

## 16. Evaluation limitations

Neovim (`>= 0.12`) does not expose every possible input and internal state transition as perfectly attributable evidence.

Empirical observation boundaries on native Neovim APIs:

- Direct (`high` confidence): unmapped native keys via `vim.on_key(key, typed)`, `ModeChanged` transitions, `TextYankPost` on non-black-hole registers, `CmdlineLeave` command text, `nvim_buf_attach` `on_bytes` deltas, RHS and `expr` mapping expansions, and macro playback (`reg_executing()`).
- Inferred (`medium` confidence): black-hole register operations (`"_d`, `"_c`, which skip `TextYankPost`), dot-repeat (`.`) replays, grouped Insert-mode buffer flushes, and undo/redo transitions tracked via `undotree().seq_cur`.
- Opaque (`low` confidence): Lua callback mappings (`rhs = nil`, internal `<t_<fd>...>` keycodes), direct API or asynchronous plugin mutations (`on_bytes` without attributed input), OS/hardware keyboard remaps, and aborted operator intent.
- `vim.v.operator` retains stale values outside operator-pending modes and must not be read as a general operator indicator.

Cadence must account for:

- User-defined Lua mappings.
- Commands executed through different interfaces.
- External changes to buffers.
- Asynchronous editor operations.
- Unobservable internal behavior.
- Different valid ways of reaching the same result.

The evaluation engine must prefer honest uncertainty over false precision.

The architecture should allow improved evidence collection mechanisms without changing the fundamental evaluation model.

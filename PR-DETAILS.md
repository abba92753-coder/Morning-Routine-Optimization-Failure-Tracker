# Pull Request Details

## Summary

Introduce two self-contained Clarity contracts that honestly track morning-routine behavior:

- A wake-up contract that reconciles ambitious targets with real snooze and lateness patterns.
- A meditation contract that turns skipped sessions and dismissed reminders into a transparent guilt score.

## Contracts

### miracle-morning-reality-adjustment-protocol

- Stores a per-user target wake-up time in minutes after midnight.
- Records each wake attempt with:
  - Planned wake time
  - Actual wake time
  - Whether snooze was used
- Aggregates simple stats per user:
  - Total attempts
  - Total minutes late
  - Total snoozes
- Derives an adjusted, "reality-based" target that shifts later when the user is consistently late.
- Exposes read-only views for:
  - Configured target
  - Aggregate stats
  - Computed adjusted target.

### meditation-app-guilt-accumulator

- Tracks per-user meditation behavior:
  - Planned sessions
  - Completed sessions
  - Skipped sessions
  - Dismissed reminders
  - Current guilt score
- Increases guilt for explicit skips and dismissed reminders.
- Decreases guilt gradually when sessions are completed or decay is applied.
- Provides read-only views for full stats and the current guilt score, including a convenience view for the caller.

## Design Notes

- Both contracts avoid cross-contract calls and traits; they are fully independent.
- State is kept per principal, with simple integer counters for easy reasoning.
- Error handling uses explicit `err` codes for invalid input or missing records.
- Arithmetic is intentionally conservative to keep calculations predictable and auditable.

## Testing and Validation

- `clarinet check` passes for both contracts, confirming syntax and basic analysis.
- The project includes the default Clarinet testing harness (`package.json`, `vitest` config, and `tests/` scaffolding) ready for additional unit tests.

## Migration and Usage

- Existing deployments can initialize user records lazily on first interaction.
- External dashboards or apps can:
  - Read wake stats to propose more realistic alarm times.
  - Read guilt scores to drive gentle nudges, streaks, or rewards.
- No breaking changes are introduced to the Clarinet project structure beyond adding these two contracts.

# Morning-Routine-Optimization-Failure-Tracker

This Clarinet project explores a more honest take on productivity tooling: instead of assuming a perfect "5 AM CEO" lifestyle, it embraces the reality of snoozed alarms and skipped meditation sessions.

The system is composed of two smart contracts, each focused on a different slice of morning-routine reality:

- `miracle-morning-reality-adjustment-protocol` – calibrates ambitious wake-up targets against your historical snooze behavior.
- `meditation-app-guilt-accumulator` – tracks how often you ignore or dismiss mindfulness reminders and turns that into a structured "guilt" signal.

## Concept

Most self-improvement tools start from an idealized version of you. This project assumes the opposite:

- You set bold wake-up goals that slowly drift later.
- You install meditation apps and then swipe away half the notifications.

The goal of these contracts is not to punish you, but to:

- Record what actually happens in the morning.
- Derive more realistic targets based on your track record.
- Surface a transparent, on-chain record of "aspiration vs. reality" that external apps or dashboards can read.

## Contracts Overview

### 1. miracle-morning-reality-adjustment-protocol

This contract focuses on wake-up behavior:

- Stores a target wake-up time (in minutes after midnight) for each user.
- Records actual wake-up attempts, including whether you hit snooze and how late you were.
- Derives an adjusted "reality-based" target time based on your recent history.
- Exposes read-only views so external tools can build dashboards or nudging mechanisms.

Key design ideas:

- Keep all logic simple and auditable – just arithmetic over counters and averages.
- Never assume perfection – recent results always weigh more than old heroic weeks.
- Per-user state is isolated; there is no cross-user aggregation or ranking.

### 2. meditation-app-guilt-accumulator

This contract focuses on meditation and mindfulness reminders:

- Tracks how many sessions you planned versus how many you actually completed.
- Records dismissed or ignored reminders as "guilt events".
- Computes a rolling "guilt score" that increases when you skip and decays slowly when you show up.
- Exposes read-only views so that apps can:
  - Visualize guilt over time.
  - Unlock features or rewards when guilt drops below certain thresholds.

Key design ideas:

- Encode guilt as a simple integer score updated by public functions.
- Allow users to self-report sessions in a transparent, on-chain way.
- Avoid shaming; the data is neutral and can be used however a client UI prefers.

## Technical Constraints

This project is intentionally minimalist:

- **No cross-contract calls or traits** – each contract is self-contained and can be reasoned about in isolation.
- **Pure Clarity** – contracts are written in Clarity (`.clar` files) with explicit types and straightforward control flow.
- **Clarinet-based local development** – the project is scaffolded and checked using Clarinet, with `Clarinet.toml` and `package.json` configured by the Clarinet CLI.

## Development Workflow

1. Project initialized with `clarinet new` to generate the basic Clarinet structure.
2. The `main` branch contains only initialization and documentation (including this README).
3. A `development` branch is used to:
   - Scaffold the two contracts.
   - Implement the core logic for tracking wake-up behavior and meditation guilt.
   - Run `clarinet check` to ensure the contracts are syntactically and semantically valid.
4. Changes from `development` are proposed back to `main` via a pull request, with additional details captured in a separate `PR-DETAILS.md` file.

## Files and Structure

- `Clarinet.toml` – Clarinet project configuration and contract registration.
- `contracts/` – will contain the `.clar` contract files on the development branch.
- `tests/` – Clarinet test harness for writing TypeScript-based tests (if needed).
- `package.json`, `tsconfig.json`, `vitest.config.js` – supporting files for the Clarinet/TypeScript testing setup.

## Intended Usage

This project is intended as a playful yet technically accurate example for:

- Learning Clarity by modeling realistic, slightly humorous human behavior.
- Demonstrating a clean branching strategy (`main` vs. `development`) for smart contract work.
- Serving as a template for other "honest self-tracking" contract ideas that value realistic data over aspirational dashboards.

# Economy rules centralization and transaction invariants

Date: 2026-12-02  
Branch: `main`  
Source: `e89f679ff5ab9a7a9bdfe8f08aa32eb22be5ccdb`

## Scope

This is an implementation package for §5 Economy. It centralizes the current pricing/reward rules and adds deterministic transaction-invariant tests. It does not close the §5 parent group.

## Implemented

- Added `src/economy_rules.gd` as the single source for starting credits, economy/location research prices, shop prices, service-station prices and refill amounts, reroll scaling, Fortune costs/odds/duration/rewards, and economic-card modifiers.
- Centralized the GDD target reward values: ordinary kill 6 CR, elite kill 25 CR, normal-room clear 15 CR, boss-room clear 100 CR, boss auxiliary kill 10 CR.
- Wired shared constants into `shop.gd`, `service_station.gd`, `effects.gd`, `fortune.gd`, `progression.gd` and `card_choice.gd`. Shop/service descriptions now use the same values as their transaction results.
- Kept the existing price calculation unchanged while expressing it through named contract/inflation constants and a 30% minimum price factor.
- Added `tests/economy_balance_test.gd` to the CI domain suite.

## Validation

[GitHub Actions 46837054324](https://github.com/tolate1/FAULT-BELOW/actions/runs/46837054324) — **PASS** on source SHA `e89f679ff5ab9a7a9bdfe8f08aa32eb22be5ccdb`.

- 672 combinations of base price, contract discount and inflation.
- 250 deterministic shop/reroll seeds, including stale-stock rejection.
- 250 Fortune seeds, checking all five spins, pending-spin lock, one debit and one settlement per spin.
- 100 service-station seeds, checking one-use transactions and no debit on rejected operations.
- Purifier rewards checked against actual curse removals; no repeat payout without a remaining curse.
- Existing localization, domain/combat, 10,000-layout, 90-configuration physics and OpenGL smoke checks also passed.

## Remaining

The new GDD reward constants are not yet wired into the live kill/room-clear call sites: `main.gd` still pays 15 CR on its kill path and 30 CR for a normal room. This is intentionally deferred because open draft PR #2 overlaps `main.gd` and is not mergeable yet. Reconcile that work first, then apply the 6/25/15/100 values to actual gameplay and run per-seed/class/difficulty cashflow and refill-exploit tests.

Overall Roadmap remains **28/107 (26.2%)**. No AAA benchmark was run.

# Economy CR: containers, trials and three-sector cashflow

Date: 2026-12-02

## Baseline and integration

- Main baseline: `0426d34` (the live reward integration from `0426d34` is the parent of this work).
- Work branch: `codex/economy-containers-trials`.
- Implementation head: `8451d4b83b486b907213e7548b39c9ff594c1984`.
- Draft PR: [#4 — cache economy and three-sector cashflow](https://github.com/tolate1/FAULT-BELOW/pull/4).
- Earlier live scene matrix PR: [#3](https://github.com/tolate1/FAULT-BELOW/pull/3), CI run [46855738597](https://github.com/tolate1/FAULT-BELOW/actions/runs/46855738597) PASS.
- Full CI for the package: [46861965179](https://github.com/tolate1/FAULT-BELOW/actions/runs/46861965179) PASS, three-sector scene smoke [46863209898](https://github.com/tolate1/FAULT-BELOW/actions/runs/46863209898) PASS, full-stock budget stress [46864061279](https://github.com/tolate1/FAULT-BELOW/actions/runs/46864061279) PASS, and full-stock + reroll + Fortune stress [46864895678](https://github.com/tolate1/FAULT-BELOW/actions/runs/46864895678) PASS: import/parse, domain/combat, OpenGL scene smoke.

PR #2 remains open and unmerged. It overlaps `src/main.gd`, `src/world_event.gd` and `tests/smoke_test.gd`; this package stays isolated until those changes can be reconciled. No branch was force-pushed and PR #2 was not rewritten.

## Live CR sources routed through economy_rules.gd

- Regular / elite / boss-helper kills: 6 / 25 / 10 CR.
- Ordinary / boss room clear: 15 / 100 CR.
- Regular / boss cache currency: 40 / 80 CR; card / blueprint fallbacks: 25 / 40 CR.
- Cache supply and trap payloads, loot weights, boss blueprint weighting and hidden-cache probability.
- One-use sector supply: 30 HP + 36 ammo.
- Optional event rewards: reactor 80, power 70, treasury 65, hazard 100, defense 100, hunt 110, anomaly path 90, time trial 80, unknown cache 75 CR.
- Event supply choices, salvage debit (25 CR), damage outcomes and all UI labels use the same constants.
- Exploration vault / secret reserve: 70 CR + 24 ammo / 45 CR + 18 ammo.
- Recycler decline: 20 CR per copy; station recycle refund: 50% of card base price; Purifier: 15 CR per removed curse; Leaky Pocket: 2 CR per missed shot.
- Investor, Contract, Inflation, Purifier, Recycler, Leaky Pocket and Fortune labels are derived from the same rules as their actual effects.

No XP rewards, shop prices, save format or GDD reward targets were changed.

## Tests added

- Cache loot sampled across 2,000 deterministic seeds; all five reward kinds, boss trap exclusion, hidden cache, luck effects and Magnifier behavior.
- Cache claims and declines: every reward branch, card/blueprint fallback, one-time settlement and reload-safe state.
- All optional trial event outcomes: exact CR, supplies, damage, failure, decline and repeat rejection.
- Challenge claims remain permanent XP / unlock progression and do not mint temporary run CR.
- Exploration vault and secret reserve one-time state.
- Recycler decline and recycle refund, Leaky Pocket penalty, Fortune and economic UI label parity.
- Refill, reroll, Fortune, service, stale stock and one-time transaction checks.
- OpenGL scene smoke checks defense and anomaly-route payouts through actual scene interactions, route repeat rejection, and centralized free/exploration reserves.
- Three-sector controlled budgets: 8 seeds × 6 classes × 3 difficulties × 2 economy profiles, each paired with Investor and without Investor (288 paired rows / 576 simulated runs).

## Three-sector budget results

Purchase policy attempts one weapon blueprint, one card, ammo, grenades, armor where available and medical each sector. The expanded profile also attempts the supply bundle and both weapon/card offers (two blueprints and two cards per sector), one shop reroll and one Fortune spin per sector. An unaffordable purchase is rejected without debit and counted as skipped; no test assumes the player can buy every optional item.

Baseline profile: Location level 0, no Hoarder and no guaranteed trial payout.

| Difficulty | Mean CR income | Mean spend | Mean closing CR without Investor | With Investor |
|---|---:|---:|---:|---:|
| Standard | 671 | 715 | 56 | 88 |
| High | 728 | 715 | 113 | 157 |
| Anomaly | 804 | 758 | 146 | 196 |

Expanded profile: Location level 3, Hoarder acquired after sector one, one successful defense trial per sector, plus the Location bonus caches.

| Difficulty | Mean CR income | Mean spend | Mean closing CR without Investor | With Investor |
|---|---:|---:|---:|---:|
| Standard | 1,326 | 1,414 | 12 | 19 |
| High | 1,383 | 1,458 | 26 | 51 |
| Anomaly | 1,459 | 1,508 | 52 | 90 |

Investor adds exactly 32 / 44 / 60 CR to kill income over three sectors for Standard / High / Anomaly. It does not modify fixed room or event payouts. Investor can also unlock additional purchases, so the final balance delta is reconciled against both extra income and extra spending.

All 288 paired rows completed with no negative CR balance. Baseline Anomaly without Investor skipped one or two optional purchases in some rows (0.3 average skipped purchases). The expanded full-stock + reroll + Fortune stress profile skipped 2.3 / 1.0 / 1.8 purchases per run on average in Standard / High / Anomaly (max 5 / 3 / 6). The lowest observed closing balance was 1 CR (baseline Standard, no Investor), 1 CR (expanded Standard, no Investor), 2 CR (expanded High, with Investor) and 4 CR (expanded Anomaly, no Investor). This is a deliberately active shopping policy, not a prediction of every player's behavior.

## Interpretation and remaining gate

The baseline profile is tight but solvent under the tested purchase policy. Investor is a modest, bounded income increase rather than a dominant economy multiplier. The expanded profile stacks Location caches, Hoarder caches and a successful trial in every sector, but the expanded full-stock + reroll + Fortune stress (two weapon blueprints and two cards per sector plus core supplies and bundle) reduces the mean closing balance to 12–52 CR without Investor. Remaining optional station, reroll, Fortune and player-choice spending is not fully represented, so this still does not prove final balance.

No unbounded positive loop was found in the tested cache, event, Recycler, Purifier, Fortune, service, reroll or refill paths. All one-time transactions rejected repeats.

The full live-scene smoke also completed a three-sector run using the real room/kill/cache/exit path: sector 1 opening 215, income +176, closing 391; sector 2 +205, closing 596; sector 3 +185, closing 781. This is a single deterministic scene trace, not a population-wide balance claim.

**§5 remains open.** The controlled matrix is domain-driven, not a full human-input expedition. Remaining acceptance work: input-driven three-sector playthroughs with representative builds and real optional purchases; measure actual time-to-spend and end-of-sector liquidity; decide whether the expanded-build surplus is intentional progression or requires a design change. Do not mark the economy group complete from CI alone.

No AAA benchmark was run.

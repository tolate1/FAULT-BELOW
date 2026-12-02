# Manual CR economy acceptance run

Date: 2026-12-02
Implementation branch: `codex/economy-containers-trials`
PR: [#4](https://github.com/tolate1/FAULT-BELOW/pull/4)

## Why this playtest is still required

The automated suite now covers deterministic rewards, one-time claims, no-refill loops, 288 paired three-sector budgets and a real three-sector scene smoke. It cannot judge whether the shop choices feel too restrictive, whether the run gives too much downtime for shopping, or whether the expanded economy feels meaningfully richer rather than trivial.

Do not change CR rewards or shop prices based only on the automated averages below.

## Run A — baseline economy

- Class: Operator
- Difficulty: Standard
- Seed: 42
- Investor / Hoarder / Location upgrades: not selected
- Play normally through all three sectors.
- Each sector, prioritize one weapon blueprint, one card, ammo, grenades, armor when needed and medical when injured.
- Do not force a purchase if you cannot afford it; note which item you skipped and why.
- Record opening CR and CR after the boss/exit for each sector.

## Run B — developed economy stress

- Class: Operator
- Difficulty: Standard, then Anomaly if time allows
- Seed: 314159
- Location level: III
- Hoarder acquired after sector one
- Investor enabled
- In each sector, try two weapon blueprints, two cards, core supplies, bundle, one reroll and one Fortune spin. Skip purchases naturally when funds are insufficient.
- Record opening/closing CR and skipped purchases per sector.

## Record these observations

1. Did you ever lack enough CR for ammo or healing when you genuinely needed them?
2. Did you regularly finish a sector with so much CR that shop choices stopped mattering?
3. Which purchases did you skip first: second weapon/card, armor, grenades, bundle, reroll or Fortune?
4. Did Investor noticeably change your decisions, or only the final number?
5. Did any cache, trial, Recycler, Fortune or service interaction award CR more than once?

## Automated reference

- Baseline profile, after the active purchase policy: mean closing CR 56 / 113 / 146 (Standard / High / Anomaly) without Investor.
- Expanded full-stock + reroll + Fortune profile: mean closing CR 12 / 26 / 52 without Investor, 19 / 51 / 90 with Investor.
- No negative balance in 288 paired domain scenarios.
- Full live-scene smoke trace for seed 42: opening 215 CR; sector incomes +176, +205, +185; closing 781 CR. This trace has no forced purchases during the sector loop.

## Acceptance gate

Keep §5 open until the playtest confirms:
- no forced softlock due to missing essential supplies;
- optional purchases create real trade-offs;
- baseline does not feel starved and expanded builds do not trivialize shopping;
- Investor is useful without becoming mandatory;
- no repeated CR award or refill exploit is observed.

If the playtest contradicts the automated model, reproduce the seed and transaction sequence first, then adjust one economy rule at a time with a regression test.

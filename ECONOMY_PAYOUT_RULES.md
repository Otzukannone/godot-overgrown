# FarmingRush economy and payout rules

## How scoring and money work

- Delivered crops add their sale value to the in-level **score** only.
- The score is compared with stage thresholds to award 0–3 stars.
- A failed stage pays **0 coins**.
- The **first successful clear** of a stage pays its full completion payout: the 3-star amount in the payout table, even if the player earns only 1 or 2 stars.
- Every successful replay pays the 1-star base amount.
- On a replay, a newly achieved 2-star or 3-star tier also pays its incremental difference, but each higher-tier increment is paid only once per save slot.
- Completing the suggested objective pays a separate fixed stage bonus on any successful run where it is completed. It does not add to score.

## Score targets

The LEVELS `target` is the one-star score threshold. The existing 1x / 1.25x / 1.5x star formula gives these integer thresholds:

| Level | 1 star | 2 stars | 3 stars |
|---|---:|---:|---:|
| 1 | 240 | 300 | 360 |
| 2 | 320 | 400 | 480 |
| 3 | 427 | 534 | 641 |
| 4 | 853 | 1,067 | 1,280 |
| 5 | 1,707 | 2,134 | 2,561 |
| 6 | 2,133 | 2,667 | 3,200 |

## Fixed completion and replay payouts

| Level | First successful clear | Replay base | 2-star increment | 3-star increment |
|---|---:|---:|---:|---:|
| 1 | 200 | 100 | 50 | 50 |
| 2 | 300 | 150 | 75 | 75 |
| 3 | 400 | 200 | 100 | 100 |
| 4 | 500 | 250 | 125 | 125 |
| 5 | 600 | 300 | 150 | 150 |
| 6 | 800 | 400 | 200 | 200 |

Example for Level 1: first clear pays 200. A replay at the same or a lower star tier pays 100. If the player later achieves a star tier not previously recorded in the payout ledger, the replay also pays that tier's 50-coin increment.

## Objective bonuses

| Level | Fixed objective bonus |
|---|---:|
| 1 | 50 |
| 2 | 55 |
| 3 | 60 |
| 4 | 65 |
| 5 | 70 |
| 6 | 75 |

Objectives begin at Level 3 in the current design, so the first objective players can actually receive is 60 coins. Objective bonuses are separate from score and are paid only on successful clears where the objective is complete. The objective bonus is earned again on qualifying replays.

## Existing saves

For old saves without a `payout_stars` field, previously earned best stars are migrated into the payout ledger. This prevents retroactive higher-star payments for tiers already achieved before this economy change.

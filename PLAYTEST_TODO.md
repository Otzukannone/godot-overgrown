## Economy / payout checks

- [ ] First successful clear pays the full stage completion payout (Level 1: 200), even if the clear earns fewer than 3 stars.
- [ ] A successful replay pays only the replay base (Level 1: 100) unless it earns an unclaimed higher-star tier.
- [ ] Each newly earned higher-star increment pays once; repeating an already-claimed tier does not pay it again.
- [ ] Failed runs pay 0; objective bonus is separate and only paid on successful runs where completed.

# Overgrown v0.7 Playtest – Follow-up To-Do

Updated from the latest playtest notes. Completed items are checked; open items remain suggestions or follow-up tests, not changes made in this patch.

## Immediate fixes in this patch

- [x] **Crop sale values:** Corn reduced from 30 to **25** coins; Melon reduced from 70 to **50** coins.
- [x] **Level 6 → Epilogue:** Enable the Level 6 result-screen Next action when the final stage is cleared and the epilogue has not been watched. The button routes to the epilogue instead of incrementing beyond the final level.
- [x] **Old-save epilogue migration:** Older saves without an `epilogue_seen` field now default to `false`; a previously cleared Level 6 therefore unlocks the epilogue instead of incorrectly marking it as watched.
- [x] **Progress display / apparent “0/8” bug:** Widen and left-align the side-objective HUD, allow wrapping, and adapt its width/font to the viewport so long objective strings are not center-clipped to their trailing fraction.

## Economy redesign – implemented in this patch

- [x] **Crop values:** Tomato 10, Corn 25, Melon 50; delivery value now contributes to the stage score, not directly to the wallet.
- [x] **Revised stage score thresholds:** approximately 360 / 480 / 640 / 1,280 / 2,560 / 3,200 for three stars across Levels 1–6 (the game retains 1x / 1.25x / 1.5x star thresholds).
- [x] **Fixed level payouts:** each successful clear receives that level's 1-star base payout, regardless of crop count.
- [x] **One-time higher-star bonuses:** first-time achievement of 2 or 3 stars pays only the difference to the higher tier, once per save slot.
- [x] **Replay rule:** successful replays receive the 1-star base payout again; previously claimed higher-star bonuses are not repeated. A newly achieved higher star tier pays its unclaimed difference.
- [x] **Failure rule:** failed levels pay nothing; no consolation payout.
- [x] **Objective bonus:** fixed by stage from 50 coins on Level 1 to 75 on Level 6; objectives are available from Level 3, so their first active-stage bonus is 60. Bonus is paid only when the level is cleared and does not inflate the crop score.
- [x] **Legacy-save migration:** existing saved stars are treated as already claimed for star-tier bonuses, preventing retroactive replay farming; new saves track claimed payout tiers separately.

## Gameplay balance – follow-up review

### General

- [ ] Re-test Melon after the sale-value reduction. Its fast growth/rot balance was improved but still felt occasionally punishing.
- [ ] Re-test score thresholds after the fixed-payout and updated crop-value changes, especially Level 4 objective variants.
- [ ] Record playtime accurately: the earlier session was approximately **1 hour 15–18 minutes**, not 15–18 minutes. The later five-stage run plus one retry was estimated at approximately **50 minutes**.

### Level 2 – Island

- [x] Seagull difficulty was considered good by the tester.
- [ ] Very slightly reduce shotgun scare range/effect so it does not scare birds that are already far off-screen; keep the nerf subtle.

### Level 3 – Dry Lands

- [x] Current grouped plot layout was generally acceptable.
- [ ] Review the 4/6-plot groups against the bucket's maximum five-plot splash. Some six-plot groups can require two watering actions; adjust only if playtesting confirms it remains frustrating.

### Level 4 – Wild West

- [x] Crow pressure was judged appropriately more aggressive than Level 2 seagulls.
- [ ] Re-test score distribution after the Melon price change; compare the 15 Tomato + 8 Corn objective against the 20 Melon objective.

### Level 5 – Frostbite Valley

- [x] Snow-pile mechanic was considered acceptable.
- [ ] Consider slightly faster snow accumulation.
- [ ] Consider slightly faster rot for ripe crops carrying snow; test separately from snow accumulation.

### Level 6 – Battleground

- [x] Reduced plot count was considered an improvement.
- [ ] Review the far-left plot group, which was barely used during the test; consider repositioning or improving its access.
- [ ] Optional: decide whether a second mortar hit while the player is carrying crops should spill/drop the entire bag. Leave out if it adds too much complexity.
- [ ] Do not treat the one tester laptop's long Level 6 frame-time case as a confirmed general performance regression without reproduction on another machine.

### Side objectives

- [ ] Replace per-run RNG objectives with fixed, stage-specific objectives.
- [x] Reduce objective bonuses to fixed 50–75 coins by stage.
- [ ] Re-test objective quantities against the new fixed reward and reduced crop selling values.

## Quality of life and presentation

- [x] Milestone/coin progress bar was positively received; preserve it.
- [x] Merchant and replay-dialogue buttons after a stage were positively received; preserve them.
- [ ] When an upgrade is already maxed, move/focus the shop list on the first item that is still purchasable.
- [x] Pre-bird exclamation warning was positively received; preserve it.
- [x] Epilogue unlock and Next-button routing fixed for both new and legacy saves.
- [x] Objective HUD made wider, left-aligned and responsive to reduce the “0/8” clipping appearance.

## Explicitly not changed in this pass

- No Level 2 shotgun balance change.
- No watering, snow, mortar-bag or side-objective reward/quantity changes.
- No shop navigation change.
- No general Level 6 performance tuning without a reproducible issue.

---
name: waiting-council
description: Convene Matthew's three-seat waiting-room council (Builder, Earner, Grower). Each brings 5 ideas for useful things to do while East Coast Social waits for businesses to reply; the Right Hand (you) scores them and picks the best 3. Use when Matthew says /waiting-council, "ask the waiting council", or "what can we do while we wait". Separate from /council (decisions) and /creative-council.
argument-hint: <optional focus, e.g. "this weekend" or "under 1 hour a day">
---

# The Waiting-Room Council (Matthew, 2026-12-09: "a new three person council, they'll help come up with things we can do while waiting for business to contact us")

## 1. Frame
One sentence: what we want ideas for (default: "Useful things to do while we wait for businesses to reply"), plus
2-4 bullets of real context: replies so far, what is already scheduled, hours free, any focus Matthew gave.
Check `.claude/council/WAITING.md` for past sessions so seats don't repeat old ideas.

## 2. Three seats in parallel (one message)
Agent types `wait-builder`, `wait-earner`, `wait-grower`. Same brief to each, no hints about the others. 3 × 5 = 15 ideas.

## 3. Score and pick
Merge duplicates. Score each 1-5 on: **Honest** (fail = out), **Helps** (more clients or money), **Easy** (Matthew-hours,
$0, screen-only), **Fast** (results within 2 weeks). Honest and Helps count double.

## 4. Verdict (short, phone-friendly, plain words)
- **The best 3**: name, one sentence, first step, why it won.
- **Also good** (2-3 names). **Cut** (one line each, if any).
- Matthew picks; nothing public goes out until he OKs it.

## 5. Log
Append to `.claude/council/WAITING.md` (newest first): date (Moncton), the ask, best 3, also good, cuts, Matthew's pick.
Commit on a branch (not master). Cost: 3 Sonnet agents per session.

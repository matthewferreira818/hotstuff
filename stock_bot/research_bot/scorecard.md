# Research bot scorecard (PRACTICE MONEY ONLY)

_Made by plain code (scorer.py), not the AI. 2026-12-04T03:25:21Z._

Lower Brier is better: 0 is perfect, 0.25 is a coin flip.

## Stock

Ideas tried 16 · forecasts 84 · graded 72 · still open 12 · LATE (not counted) 0 · no-trade days 1 · span 23 days

| Who | Brier |
|---|---|
| Forecaster | 0.250 |
| Coin flip / no change | 0.250 |
| Base rate | 0.260 |
| Tomorrow = today | 0.243 |

Hit rate 0.50 (36 of 72); chance a coin does at least this well: 0.55.

**Note: 84 of these forecasts (and any paper trades from them) come from ideas that FAILED the replay. They are data only, not a signal.**

Paper trades 14 at $100 each, after fees + slippage: **$-30.24** · cash $+0.00 · SPY with the whole $1000: $-19.22 · median trade -2.39 · worst -7.19 · without the best -37.35

**Fast-track bar for the ~Dec 1 council re-vote: NOT MET** (judged per idea; a line says yes if any idea meets it)

- NO  - (a) walk-forward on past prices passes the six-condition gate
- NO  - (b) 100+ graded FORWARD forecasts
- NO  - (b) Brier beats all three baselines
- NO  - (b) paper P&L after costs beats cash
- NO  - (b) paper P&L after costs beats buy-and-hold
- NO  - one idea meets ALL of the above

Info, not gates: span 23 days, a down market during it: yes, chance a coin does this well: 0.55.

| Idea | Graded | Brier | Coin | Base rate | Tomorrow=today | Paper P&L | Replay |
|---|---|---|---|---|---|---|---|
| momentum h=1 {"lookback": 20, "prob": 0.52} | 72 | 0.250 | 0.250 | 0.260 | 0.243 | $-30.24 | **FAILED** (data only, not a signal) |

## Crypto

Ideas tried 19 · forecasts 25 · graded 21 · still open 4 · LATE (not counted) 0 · no-trade days 201 · span 23 days

| Who | Brier |
|---|---|
| Forecaster | 0.256 |
| Coin flip / no change | 0.250 |
| Base rate | 0.284 |
| Tomorrow = today | 0.255 |

Hit rate 0.48 (10 of 21); chance a coin does at least this well: 0.67.

**Note: 25 of these forecasts (and any paper trades from them) come from ideas that FAILED the replay. They are data only, not a signal.**

Paper trades 16 at $100 each, after fees + slippage: **$-30.62** · cash $+0.00 · BTC-USD with the whole $1000: $-211.24 · median trade -1.90 · worst -9.04 · without the best -36.60

**Fast-track bar for the ~Dec 1 council re-vote: NOT MET** (judged per idea; a line says yes if any idea meets it)

- NO  - (a) walk-forward on past prices passes the six-condition gate
- NO  - (b) 100+ graded FORWARD forecasts
- NO  - (b) Brier beats all three baselines
- NO  - (b) paper P&L after costs beats cash
- yes - (b) paper P&L after costs beats buy-and-hold
- NO  - one idea meets ALL of the above

Info, not gates: span 23 days, a down market during it: not yet, chance a coin does this well: 0.67.

| Idea | Graded | Brier | Coin | Base rate | Tomorrow=today | Paper P&L | Replay |
|---|---|---|---|---|---|---|---|
| reversal h=24 {"drop_pct": 8, "lookback": 5, "pr | 7 | 0.262 | 0.250 | 0.261 | 0.246 | $-7.16 | **FAILED** (data only, not a signal) |
| reversal h=4 {"drop_pct": 8, "lookback": 5, "pro | 14 | 0.254 | 0.250 | 0.211 | 0.260 | $-23.47 | **FAILED** (data only, not a signal) |

Later, before any real money (not part of the re-vote; real money is not in phase 1): six-condition #6: the practice desk is not behind SPY (forward); client #1 has paid; Service Canada / EI answer on trading; a Canadian tax check; Matthew picks a tiny cap and flips any switch himself.

Stocks and crypto are judged separately: if only one passes, only that one goes on.
"No trade" and "no edge found" are normal, honest results.

# Research bot scorecard (PRACTICE MONEY ONLY)

_Made by plain code (scorer.py), not the AI. 2026-11-30T21:32:25Z._

Lower Brier is better: 0 is perfect, 0.25 is a coin flip.

## Stock

Ideas tried 16 · forecasts 72 · graded 60 · still open 12 · LATE (not counted) 0 · no-trade days 1 · span 20 days

| Who | Brier |
|---|---|
| Forecaster | 0.252 |
| Coin flip / no change | 0.250 |
| Base rate | 0.259 |
| Tomorrow = today | 0.240 |

Hit rate 0.47 (28 of 60); chance a coin does at least this well: 0.74.

**Note: 72 of these forecasts (and any paper trades from them) come from ideas that FAILED the replay. They are data only, not a signal.**

Paper trades 12 at $100 each, after fees + slippage: **$-25.58** · cash $+0.00 · SPY with the whole $1000: $-27.38 · median trade -2.39 · worst -7.19 · without the best -32.68

**Fast-track bar for the ~Dec 1 council re-vote: NOT MET** (judged per idea; a line says yes if any idea meets it)

- NO  - (a) walk-forward on past prices passes the six-condition gate
- NO  - (b) 100+ graded FORWARD forecasts
- NO  - (b) Brier beats all three baselines
- NO  - (b) paper P&L after costs beats cash
- yes - (b) paper P&L after costs beats buy-and-hold
- NO  - one idea meets ALL of the above

Info, not gates: span 20 days, a down market during it: yes, chance a coin does this well: 0.74.

| Idea | Graded | Brier | Coin | Base rate | Tomorrow=today | Paper P&L | Replay |
|---|---|---|---|---|---|---|---|
| momentum h=1 {"lookback": 20, "prob": 0.52} | 60 | 0.252 | 0.250 | 0.259 | 0.240 | $-25.58 | **FAILED** (data only, not a signal) |

## Crypto

Ideas tried 19 · forecasts 13 · graded 13 · still open 0 · LATE (not counted) 0 · no-trade days 171 · span 20 days

| Who | Brier |
|---|---|
| Forecaster | 0.267 |
| Coin flip / no change | 0.250 |
| Base rate | 0.336 |
| Tomorrow = today | 0.237 |

Hit rate 0.38 (5 of 13); chance a coin does at least this well: 0.87.

**Note: 13 of these forecasts (and any paper trades from them) come from ideas that FAILED the replay. They are data only, not a signal.**

Paper trades 13 at $100 each, after fees + slippage: **$-30.14** · cash $+0.00 · BTC-USD with the whole $1000: $-106.38 · median trade -1.93 · worst -9.04 · without the best -36.12

**Fast-track bar for the ~Dec 1 council re-vote: NOT MET** (judged per idea; a line says yes if any idea meets it)

- NO  - (a) walk-forward on past prices passes the six-condition gate
- NO  - (b) 100+ graded FORWARD forecasts
- NO  - (b) Brier beats all three baselines
- NO  - (b) paper P&L after costs beats cash
- yes - (b) paper P&L after costs beats buy-and-hold
- NO  - one idea meets ALL of the above

Info, not gates: span 20 days, a down market during it: not yet, chance a coin does this well: 0.87.

| Idea | Graded | Brier | Coin | Base rate | Tomorrow=today | Paper P&L | Replay |
|---|---|---|---|---|---|---|---|
| reversal h=24 {"drop_pct": 8, "lookback": 5, "pr | 6 | 0.254 | 0.250 | 0.263 | 0.260 | $-7.16 | **FAILED** (data only, not a signal) |
| reversal h=4 {"drop_pct": 8, "lookback": 5, "pro | 7 | 0.279 | 0.250 | 0.270 | 0.217 | $-22.98 | **FAILED** (data only, not a signal) |

Later, before any real money (not part of the re-vote; real money is not in phase 1): six-condition #6: the practice desk is not behind SPY (forward); client #1 has paid; Service Canada / EI answer on trading; a Canadian tax check; Matthew picks a tiny cap and flips any switch himself.

Stocks and crypto are judged separately: if only one passes, only that one goes on.
"No trade" and "no edge found" are normal, honest results.

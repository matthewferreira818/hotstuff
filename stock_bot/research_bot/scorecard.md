# Research bot scorecard (PRACTICE MONEY ONLY)

_Made by plain code (scorer.py), not the AI. 2026-12-11T21:25:23Z._

Lower Brier is better: 0 is perfect, 0.25 is a coin flip.

## Stock

Ideas tried 16 · forecasts 120 · graded 108 · still open 12 · LATE (not counted) 0 · no-trade days 1 · span 31 days

| Who | Brier |
|---|---|
| Forecaster | 0.251 |
| Coin flip / no change | 0.250 |
| Base rate | 0.259 |
| Tomorrow = today | 0.256 |

Hit rate 0.48 (52 of 108); chance a coin does at least this well: 0.68.

**Note: 120 of these forecasts (and any paper trades from them) come from ideas that FAILED the replay. They are data only, not a signal.**

Paper trades 21 at $100 each, after fees + slippage: **$-63.28** · cash $+0.00 · SPY with the whole $1000: $-43.29 · median trade -2.51 · worst -11.59 · without the best -70.39

**Fast-track bar for the ~Dec 1 council re-vote: NOT MET** (judged per idea; a line says yes if any idea meets it)

- NO  - (a) walk-forward on past prices passes the six-condition gate
- yes - (b) 100+ graded FORWARD forecasts
- NO  - (b) Brier beats all three baselines
- NO  - (b) paper P&L after costs beats cash
- NO  - (b) paper P&L after costs beats buy-and-hold
- NO  - one idea meets ALL of the above

Info, not gates: span 31 days, a down market during it: yes, chance a coin does this well: 0.68.

| Idea | Graded | Brier | Coin | Base rate | Tomorrow=today | Paper P&L | Replay |
|---|---|---|---|---|---|---|---|
| momentum h=1 {"lookback": 20, "prob": 0.52} | 108 | 0.251 | 0.250 | 0.259 | 0.256 | $-63.28 | **FAILED** (data only, not a signal) |

## Crypto

Ideas tried 19 · forecasts 76 · graded 39 · still open 2 · LATE (not counted) 35 · no-trade days 299 · span 31 days

| Who | Brier |
|---|---|
| Forecaster | 0.252 |
| Coin flip / no change | 0.250 |
| Base rate | 0.289 |
| Tomorrow = today | 0.252 |

Hit rate 0.51 (20 of 39); chance a coin does at least this well: 0.50.

**Note: 76 of these forecasts (and any paper trades from them) come from ideas that FAILED the replay. They are data only, not a signal.**

Paper trades 25 at $100 each, after fees + slippage: **$-69.73** · cash $+0.00 · BTC-USD with the whole $1000: $-299.22 · median trade -1.86 · worst -25.35 · without the best -75.70

**Fast-track bar for the ~Dec 1 council re-vote: NOT MET** (judged per idea; a line says yes if any idea meets it)

- NO  - (a) walk-forward on past prices passes the six-condition gate
- NO  - (b) 100+ graded FORWARD forecasts
- yes - (b) Brier beats all three baselines
- NO  - (b) paper P&L after costs beats cash
- yes - (b) paper P&L after costs beats buy-and-hold
- NO  - one idea meets ALL of the above

Info, not gates: span 31 days, a down market during it: yes, chance a coin does this well: 0.50.

| Idea | Graded | Brier | Coin | Base rate | Tomorrow=today | Paper P&L | Replay |
|---|---|---|---|---|---|---|---|
| reversal h=24 {"drop_pct": 8, "lookback": 5, "pr | 13 | 0.267 | 0.250 | 0.279 | 0.222 | $-40.96 | **FAILED** (data only, not a signal) |
| reversal h=4 {"drop_pct": 8, "lookback": 5, "pro | 26 | 0.244 | 0.250 | 0.289 | 0.268 | $-28.76 | **FAILED** (data only, not a signal) |

Later, before any real money (not part of the re-vote; real money is not in phase 1): six-condition #6: the practice desk is not behind SPY (forward); client #1 has paid; Service Canada / EI answer on trading; a Canadian tax check; Matthew picks a tiny cap and flips any switch himself.

Stocks and crypto are judged separately: if only one passes, only that one goes on.
"No trade" and "no edge found" are normal, honest results.

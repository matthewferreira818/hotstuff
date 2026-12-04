# Research bot scorecard (PRACTICE MONEY ONLY)

_Made by plain code (scorer.py), not the AI. 2026-12-04T17:25:23Z._

Lower Brier is better: 0 is perfect, 0.25 is a coin flip.

## Stock

Ideas tried 16 · forecasts 96 · graded 84 · still open 12 · LATE (not counted) 0 · no-trade days 1 · span 24 days

| Who | Brier |
|---|---|
| Forecaster | 0.250 |
| Coin flip / no change | 0.250 |
| Base rate | 0.263 |
| Tomorrow = today | 0.250 |

Hit rate 0.51 (43 of 84); chance a coin does at least this well: 0.46.

**Note: 96 of these forecasts (and any paper trades from them) come from ideas that FAILED the replay. They are data only, not a signal.**

Paper trades 16 at $100 each, after fees + slippage: **$-40.66** · cash $+0.00 · SPY with the whole $1000: $-24.34 · median trade -2.49 · worst -7.19 · without the best -47.77

**Fast-track bar for the ~Dec 1 council re-vote: NOT MET** (judged per idea; a line says yes if any idea meets it)

- NO  - (a) walk-forward on past prices passes the six-condition gate
- NO  - (b) 100+ graded FORWARD forecasts
- yes - (b) Brier beats all three baselines
- NO  - (b) paper P&L after costs beats cash
- NO  - (b) paper P&L after costs beats buy-and-hold
- NO  - one idea meets ALL of the above

Info, not gates: span 24 days, a down market during it: yes, chance a coin does this well: 0.46.

| Idea | Graded | Brier | Coin | Base rate | Tomorrow=today | Paper P&L | Replay |
|---|---|---|---|---|---|---|---|
| momentum h=1 {"lookback": 20, "prob": 0.52} | 84 | 0.250 | 0.250 | 0.263 | 0.250 | $-40.66 | **FAILED** (data only, not a signal) |

## Crypto

Ideas tried 19 · forecasts 25 · graded 25 · still open 0 · LATE (not counted) 0 · no-trade days 202 · span 24 days

| Who | Brier |
|---|---|
| Forecaster | 0.256 |
| Coin flip / no change | 0.250 |
| Base rate | 0.261 |
| Tomorrow = today | 0.248 |

Hit rate 0.48 (12 of 25); chance a coin does at least this well: 0.65.

**Note: 25 of these forecasts (and any paper trades from them) come from ideas that FAILED the replay. They are data only, not a signal.**

Paper trades 18 at $100 each, after fees + slippage: **$-39.08** · cash $+0.00 · BTC-USD with the whole $1000: $-238.45 · median trade -2.01 · worst -9.04 · without the best -45.05

**Fast-track bar for the ~Dec 1 council re-vote: NOT MET** (judged per idea; a line says yes if any idea meets it)

- NO  - (a) walk-forward on past prices passes the six-condition gate
- NO  - (b) 100+ graded FORWARD forecasts
- NO  - (b) Brier beats all three baselines
- NO  - (b) paper P&L after costs beats cash
- yes - (b) paper P&L after costs beats buy-and-hold
- NO  - one idea meets ALL of the above

Info, not gates: span 24 days, a down market during it: yes, chance a coin does this well: 0.65.

| Idea | Graded | Brier | Coin | Base rate | Tomorrow=today | Paper P&L | Replay |
|---|---|---|---|---|---|---|---|
| reversal h=24 {"drop_pct": 8, "lookback": 5, "pr | 11 | 0.259 | 0.250 | 0.278 | 0.233 | $-15.61 | **FAILED** (data only, not a signal) |
| reversal h=4 {"drop_pct": 8, "lookback": 5, "pro | 14 | 0.254 | 0.250 | 0.211 | 0.260 | $-23.47 | **FAILED** (data only, not a signal) |

Later, before any real money (not part of the re-vote; real money is not in phase 1): six-condition #6: the practice desk is not behind SPY (forward); client #1 has paid; Service Canada / EI answer on trading; a Canadian tax check; Matthew picks a tiny cap and flips any switch himself.

Stocks and crypto are judged separately: if only one passes, only that one goes on.
"No trade" and "no edge found" are normal, honest results.

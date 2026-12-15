# Research bot scorecard (PRACTICE MONEY ONLY)

_Made by plain code (scorer.py), not the AI. 2026-12-15T01:32:32Z._

Lower Brier is better: 0 is perfect, 0.25 is a coin flip.

## Stock

Ideas tried 16 · forecasts 132 · graded 120 · still open 12 · LATE (not counted) 0 · no-trade days 1 · span 34 days

| Who | Brier |
|---|---|
| Forecaster | 0.251 |
| Coin flip / no change | 0.250 |
| Base rate | 0.259 |
| Tomorrow = today | 0.255 |

Hit rate 0.48 (58 of 120); chance a coin does at least this well: 0.68.

**Note: 132 of these forecasts (and any paper trades from them) come from ideas that FAILED the replay. They are data only, not a signal.**

Paper trades 25 at $100 each, after fees + slippage: **$-85.47** · cash $+0.00 · SPY with the whole $1000: $-59.71 · median trade -3.45 · worst -13.19 · without the best -92.58

**Fast-track bar for the ~Dec 1 council re-vote: NOT MET** (judged per idea; a line says yes if any idea meets it)

- NO  - (a) walk-forward on past prices passes the six-condition gate
- yes - (b) 100+ graded FORWARD forecasts
- NO  - (b) Brier beats all three baselines
- NO  - (b) paper P&L after costs beats cash
- NO  - (b) paper P&L after costs beats buy-and-hold
- NO  - one idea meets ALL of the above

Info, not gates: span 34 days, a down market during it: yes, chance a coin does this well: 0.68.

| Idea | Graded | Brier | Coin | Base rate | Tomorrow=today | Paper P&L | Replay |
|---|---|---|---|---|---|---|---|
| momentum h=1 {"lookback": 20, "prob": 0.52} | 120 | 0.251 | 0.250 | 0.259 | 0.255 | $-85.47 | **FAILED** (data only, not a signal) |

## Crypto

Ideas tried 19 · forecasts 80 · graded 44 · still open 1 · LATE (not counted) 35 · no-trade days 325 · span 34 days

| Who | Brier |
|---|---|
| Forecaster | 0.254 |
| Coin flip / no change | 0.250 |
| Base rate | 0.284 |
| Tomorrow = today | 0.255 |

Hit rate 0.50 (22 of 44); chance a coin does at least this well: 0.56.

**Note: 80 of these forecasts (and any paper trades from them) come from ideas that FAILED the replay. They are data only, not a signal.**

Paper trades 26 at $100 each, after fees + slippage: **$-75.08** · cash $+0.00 · BTC-USD with the whole $1000: $-300.97 · median trade -1.90 · worst -25.35 · without the best -81.06

**Fast-track bar for the ~Dec 1 council re-vote: NOT MET** (judged per idea; a line says yes if any idea meets it)

- NO  - (a) walk-forward on past prices passes the six-condition gate
- NO  - (b) 100+ graded FORWARD forecasts
- yes - (b) Brier beats all three baselines
- NO  - (b) paper P&L after costs beats cash
- yes - (b) paper P&L after costs beats buy-and-hold
- NO  - one idea meets ALL of the above

Info, not gates: span 34 days, a down market during it: yes, chance a coin does this well: 0.56.

| Idea | Graded | Brier | Coin | Base rate | Tomorrow=today | Paper P&L | Replay |
|---|---|---|---|---|---|---|---|
| reversal h=24 {"drop_pct": 8, "lookback": 5, "pr | 14 | 0.271 | 0.250 | 0.284 | 0.217 | $-40.96 | **FAILED** (data only, not a signal) |
| reversal h=4 {"drop_pct": 8, "lookback": 5, "pro | 30 | 0.246 | 0.250 | 0.280 | 0.273 | $-34.11 | **FAILED** (data only, not a signal) |

Later, before any real money (not part of the re-vote; real money is not in phase 1): six-condition #6: the practice desk is not behind SPY (forward); client #1 has paid; Service Canada / EI answer on trading; a Canadian tax check; Matthew picks a tiny cap and flips any switch himself.

Stocks and crypto are judged separately: if only one passes, only that one goes on.
"No trade" and "no edge found" are normal, honest results.

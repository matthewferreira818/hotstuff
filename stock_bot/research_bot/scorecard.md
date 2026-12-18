# Research bot scorecard (PRACTICE MONEY ONLY)

_Made by plain code (scorer.py), not the AI. 2026-12-18T07:44:27Z._

Lower Brier is better: 0 is perfect, 0.25 is a coin flip.

## Stock

Ideas tried 16 · forecasts 144 · graded 132 · still open 12 · LATE (not counted) 0 · no-trade days 1 · span 37 days

| Who | Brier |
|---|---|
| Forecaster | 0.251 |
| Coin flip / no change | 0.250 |
| Base rate | 0.260 |
| Tomorrow = today | 0.252 |

Hit rate 0.49 (65 of 132); chance a coin does at least this well: 0.60.

**Note: 144 of these forecasts (and any paper trades from them) come from ideas that FAILED the replay. They are data only, not a signal.**

Paper trades 27 at $100 each, after fees + slippage: **$-95.03** · cash $+0.00 · SPY with the whole $1000: $-80.55 · median trade -3.45 · worst -13.19 · without the best -102.14

**Fast-track bar for the ~Dec 1 council re-vote: NOT MET** (judged per idea; a line says yes if any idea meets it)

- NO  - (a) walk-forward on past prices passes the six-condition gate
- yes - (b) 100+ graded FORWARD forecasts
- NO  - (b) Brier beats all three baselines
- NO  - (b) paper P&L after costs beats cash
- NO  - (b) paper P&L after costs beats buy-and-hold
- NO  - one idea meets ALL of the above

Info, not gates: span 37 days, a down market during it: yes, chance a coin does this well: 0.60.

| Idea | Graded | Brier | Coin | Base rate | Tomorrow=today | Paper P&L | Replay |
|---|---|---|---|---|---|---|---|
| momentum h=1 {"lookback": 20, "prob": 0.52} | 132 | 0.251 | 0.250 | 0.260 | 0.252 | $-95.03 | **FAILED** (data only, not a signal) |

## Crypto

Ideas tried 19 · forecasts 80 · graded 45 · still open 0 · LATE (not counted) 35 · no-trade days 334 · span 37 days

| Who | Brier |
|---|---|
| Forecaster | 0.252 |
| Coin flip / no change | 0.250 |
| Base rate | 0.282 |
| Tomorrow = today | 0.258 |

Hit rate 0.51 (23 of 45); chance a coin does at least this well: 0.50.

**Note: 80 of these forecasts (and any paper trades from them) come from ideas that FAILED the replay. They are data only, not a signal.**

Paper trades 26 at $100 each, after fees + slippage: **$-75.08** · cash $+0.00 · BTC-USD with the whole $1000: $-318.35 · median trade -1.90 · worst -25.35 · without the best -81.06

**Fast-track bar for the ~Dec 1 council re-vote: NOT MET** (judged per idea; a line says yes if any idea meets it)

- NO  - (a) walk-forward on past prices passes the six-condition gate
- NO  - (b) 100+ graded FORWARD forecasts
- yes - (b) Brier beats all three baselines
- NO  - (b) paper P&L after costs beats cash
- yes - (b) paper P&L after costs beats buy-and-hold
- NO  - one idea meets ALL of the above

Info, not gates: span 37 days, a down market during it: yes, chance a coin does this well: 0.50.

| Idea | Graded | Brier | Coin | Base rate | Tomorrow=today | Paper P&L | Replay |
|---|---|---|---|---|---|---|---|
| reversal h=24 {"drop_pct": 8, "lookback": 5, "pr | 15 | 0.266 | 0.250 | 0.278 | 0.227 | $-40.96 | **FAILED** (data only, not a signal) |
| reversal h=4 {"drop_pct": 8, "lookback": 5, "pro | 30 | 0.246 | 0.250 | 0.280 | 0.273 | $-34.11 | **FAILED** (data only, not a signal) |

Later, before any real money (not part of the re-vote; real money is not in phase 1): six-condition #6: the practice desk is not behind SPY (forward); client #1 has paid; Service Canada / EI answer on trading; a Canadian tax check; Matthew picks a tiny cap and flips any switch himself.

Stocks and crypto are judged separately: if only one passes, only that one goes on.
"No trade" and "no edge found" are normal, honest results.

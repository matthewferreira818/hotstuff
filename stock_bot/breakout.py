#!/usr/bin/env python3
"""Robot 8, "Breakout": a slow rule, practice money only.

Matthew's ask (2026-12-11): after the fast rules showed no edge even with
free trading, run the quiet coin rule live on practice money so he can
watch it.

The rule (decided once a day, on FINISHED days only):
  - Not holding a coin: buy it when yesterday's close is higher than every
    close of the `entry_days` days before it (a new 20-day high).
  - Holding it: sell when yesterday's close is lower than every close of the
    `exit_days` days before it (a new 10-day low).
Each coin gets an equal slice of the account. Trades happen at the live
price on the first check after the day ends, with the fee and slippage in
the watchlist file. One run = one check; the workflow runs it every hour.

Tested on past daily prices (2026-12-11): near flat through the 2025-26
crash while holding lost 69%; behind holding in 2021-24. One test, so it
may be luck. Never real money; never Moomoo.

Usage:
  python stock_bot/breakout.py watchlist-breakout-crypto.json
  python stock_bot/breakout.py --selftest
"""

import datetime as dt
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import live_snapshot  # noqa: E402
import paper_broker  # noqa: E402
import stock_bot  # noqa: E402
from screener import fetch  # noqa: E402


def signal(closes, held, entry_days, exit_days):
    """Pure. closes = finished daily closes, oldest first. Returns True to
    hold, False to be out, given whether we hold now."""
    if not held:
        if len(closes) < entry_days + 1:
            return False
        return closes[-1] > max(closes[-entry_days - 1:-1])
    if len(closes) < exit_days + 1:
        return True
    return not closes[-1] < min(closes[-exit_days - 1:-1])


def levels(closes, entry_days, exit_days):
    """Pure. (buy-above, sell-below) for the NEXT finished close."""
    hi = max(closes[-entry_days:]) if len(closes) >= entry_days else None
    lo = min(closes[-exit_days:]) if len(closes) >= exit_days else None
    return hi, lo


def slice_dollars(value, cash, n, min_bet):
    """Pure. An equal slice of the whole account, never more than the cash."""
    each = min(value / n, cash)
    return round(each, 2) if each >= min_bet else 0.0


def run(cfg_name):
    with open(os.path.join(HERE, cfg_name)) as f:
        cfg = json.load(f)
    acct_path = os.path.join(HERE, "paper", cfg["account_file"])
    r, syms = cfg["rules"], cfg["symbols"]
    bench, label = cfg["benchmark"], cfg["label"]
    paused = bool(cfg.get("paused")) or os.path.exists(stock_bot.PAUSE_FILE)
    new = not os.path.exists(acct_path)
    if new:
        start = float(cfg.get("start_cash", paper_broker.START_CASH))
        os.makedirs(os.path.dirname(acct_path), exist_ok=True)
        with open(acct_path, "w") as f:
            json.dump({"started": paper_broker._now(), "start_cash": start,
                       "cash": start, "spy_at_start": None, "positions": {},
                       "orders": [], "deposited": start, "spy_units": 0.0,
                       "deposits": []}, f, indent=1)
    broker = paper_broker.PaperBroker(cfg.get("paper_costs"), acct_path)
    acct = broker.acct
    events = acct.setdefault("events", [])

    def event(text, kind="info"):
        events.append({"time": paper_broker._now(), "kind": kind, "text": text})
        del events[:-40]
        print(text)

    prices = broker.latest_prices(
        list(dict.fromkeys(syms + list(acct["positions"]) + [bench])))
    if "bench_units" not in acct and prices.get(bench):
        acct["bench_units"] = acct["deposited"] / prices[bench]
        event(f"{label} robot started with {acct['deposited']:,.0f} "
              "practice dollars.", "start")
    today = dt.datetime.now(dt.timezone.utc).date().isoformat()
    closes_by = {}
    for s in dict.fromkeys(syms + list(acct["positions"])):
        try:
            # Today's bar is still forming: decide on finished days only.
            closes_by[s] = [b["close"] for b in fetch(s, "3mo")
                            if b["date"] < today]
        except Exception:
            closes_by[s] = []
    done = []
    if not paused:
        # Sells first, so their cash is there for today's buys.
        for s in list(acct["positions"]):
            c = closes_by.get(s) or []
            if c and prices.get(s) and not signal(c, True, r["entry_days"],
                                                  r["exit_days"]):
                try:
                    pos = acct["positions"][s]
                    entry = pos.get("fill", pos["avg_entry_price"])
                    broker.sell_all(s)
                    o = acct["orders"][-1]
                    gain = (o["price"] / entry - 1) * 100
                    event(f"Sold {s} at {o['price']:.4g} ({gain:+.1f}%): "
                          f"closed at a {r['exit_days']}-day low", "sell")
                    done.append(f"SELL {s} {gain:+.1f}%")
                except RuntimeError as e:
                    event(f"Sell {s} didn't go through: {e}", "error")
        for s in syms:
            c = closes_by.get(s) or []
            if s in acct["positions"] or not prices.get(s):
                continue
            if signal(c, False, r["entry_days"], r["exit_days"]):
                held_value = sum(x["market_value"]
                                 for x in broker.positions().values())
                dollars = slice_dollars(broker.cash() + held_value,
                                        broker.cash(), len(syms),
                                        cfg["sizing"]["min_bet"])
                if not dollars:
                    continue
                try:
                    broker.buy(s, dollars)
                    o = acct["orders"][-1]
                    acct["positions"][s].update(
                        fill=o["price"], peak=o["price"],
                        bought=paper_broker._now())
                    event(f"Bought {s} ${dollars:,.2f} at {o['price']:.4g}: "
                          f"closed at a {r['entry_days']}-day high", "buy")
                    done.append(f"BUY {s} ${dollars:,.2f}")
                except RuntimeError as e:
                    event(f"Buy {s} didn't go through: {e}", "error")
        if done:
            stock_bot.notify(f"{label} robot (practice): {len(done)} trade(s)",
                             "\n".join(done))
    for s, p in acct["positions"].items():
        if prices.get(s) and prices[s] > p.get("peak", 0):
            p["peak"] = prices[s]
    positions = broker.positions()
    held_value = sum(x["market_value"] for x in positions.values())
    pos_rows, lead = [], []
    for s, x in positions.items():
        raw = acct["positions"][s]
        price = prices.get(s) or raw["avg_entry_price"]
        fill = raw.get("fill", raw["avg_entry_price"])
        _, lo = levels(closes_by.get(s) or [], r["entry_days"], r["exit_days"])
        pos_rows.append({"symbol": s, "price": price, "entry": fill,
                         "value": x["market_value"],
                         "peak": raw.get("peak", fill),
                         "change_pct": round((price / fill - 1) * 100, 2),
                         "stop": lo})
    for s in syms:
        hi, _ = levels(closes_by.get(s) or [], r["entry_days"], r["exit_days"])
        if hi and prices.get(s) and s not in positions:
            lead.append({"symbol": s, "price": prices[s],
                         "rise_pct": round((prices[s] / hi - 1) * 100, 1)})
    lead.sort(key=lambda x: -x["rise_pct"])
    # For the live page: each coin's buy and sell lines for the next close.
    watch = []
    for s in syms:
        c = closes_by.get(s) or []
        hi, lo = levels(c, r["entry_days"], r["exit_days"])
        watch.append({"symbol": s, "buy_above": hi, "sell_below": lo,
                      "held": s in positions,
                      "last_close": c[-1] if c else None})
    bu = acct.get("bench_units")
    snap = {
        "robot": cfg["robot_id"], "label": label,
        "updated": paper_broker._now(), "market_open": True,
        "benchmark": cfg["benchmark_name"],
        "account": {"started": acct["started"],
                    "start_cash": acct["deposited"],
                    "cash": round(acct["cash"], 2),
                    "held": round(held_value, 2),
                    "value": round(acct["cash"] + held_value, 2),
                    "bench_value": round(bu * prices[bench], 2)
                    if bu and prices.get(bench) else None,
                    "trades": len(acct["orders"]),
                    "fees": round(sum(o.get("fee", 0)
                                      for o in acct["orders"]), 2)},
        "positions": pos_rows, "leaders": lead, "watch": watch,
        "symbols": syms, "costs": cfg.get("paper_costs"),
        "bench_price": prices.get(bench),
        "lead_col": f"vs its {r['entry_days']}-day high",
        "empty_pos": "Holding nothing: waiting for a coin to close at a "
                     f"{r['entry_days']}-day high.",
        "orders": list(reversed(acct["orders"]))[:30],
        "bot": {"events": events[-25:], "paused": paused}, "rules": r,
    }
    try:
        live_snapshot.publish(snap, cfg["live_branch"])
    except Exception as e:
        print(f"Live page update skipped ({type(e).__name__}).")
    if new or done:
        broker._save(f"{label}: " + ("trades" if done else "start"))
    print(f"Done: {len(done)} trade(s); practice value "
          f"{snap['account']['value']}." + (" Paused." if paused else ""))
    return 0


def selftest():
    up = [10.0] * 20 + [11.0]
    assert signal(up, False, 20, 10)                    # new 20-day high: buy
    assert not signal([10.0] * 21, False, 20, 10)       # equal is not higher
    assert not signal(up[:15], False, 20, 10)           # too little history
    down = [10.0] * 10 + [9.0]
    assert not signal(down, True, 20, 10)               # new 10-day low: sell
    assert signal([10.0] * 11, True, 20, 10)            # equal is not lower
    assert signal([10.0, 9.5], True, 20, 10)            # short history: keep
    assert levels(list(range(1, 31)), 20, 10) == (30, 21)
    assert slice_dollars(150, 150, 6, 5) == 25.0
    assert slice_dollars(150, 10, 6, 5) == 10.0         # never more than cash
    assert slice_dollars(150, 3, 6, 5) == 0.0           # under the minimum
    pb = paper_broker.PaperBroker.__new__(paper_broker.PaperBroker)
    pb.fee, pb.fee_per_share, pb.fee_pct = 0.0, 0.0, 0.002
    assert abs(pb.order_fee(1, 25) - 0.05) < 1e-9       # 0.2% of $25
    print("selftest OK")
    return 0


if __name__ == "__main__":
    if "--selftest" in sys.argv:
        sys.exit(selftest())
    sys.exit(run(sys.argv[1] if len(sys.argv) > 1
                 else "watchlist-breakout-crypto.json"))

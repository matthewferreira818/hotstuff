#!/usr/bin/env python3
"""Stock bot: buys and sells the stocks Matthew lists in watchlist.json.

It is a rules bot, not a fortune teller. Each run it checks the price of
every listed stock against the rules he set (buy on a dip or under a price,
sell at a profit target, a stop-loss, or over a price) and acts through an
Alpaca brokerage account.

Safety rails, in order:
  - mode "paper" (the default) trades fake money on Alpaca's paper account.
  - mode "live" only PROPOSES trades to his phone unless live_auto_trade is
    true — he places them himself (Run workflow button, see README).
  - "paused": true, or a stock_bot/PAUSE file, stops everything.
  - Caps: max_total_invested, max_orders_per_day, max_position_dollars,
    and at most one buy per stock per day. Caps limit BUYS: a stop-loss or
    take-profit sell always goes, even on a day the order cap is used up.
  - Everything held is guarded, including a stock taken off the list
    (ORPHAN_RULES), so removing a stock never leaves it unwatched.
  - Only acts while the US market is open.

PRIVACY: this repo is public, so Actions logs are public. Never print
balances, positions, or trade details to stdout on CI — details go only to
the phone via ntfy (NTFY_TOPIC secret). Pass --local to print them when
running on your own machine.

Keys come from env vars only (GitHub secrets): ALPACA_KEY_ID /
ALPACA_SECRET_KEY for paper, ALPACA_LIVE_KEY_ID / ALPACA_LIVE_SECRET_KEY
for live. Stdlib only — no pip installs.

Usage:
  python stock_bot/stock_bot.py                 # normal run
  python stock_bot/stock_bot.py --local         # print details too
  python stock_bot/stock_bot.py --dry-run       # decide, don't place orders
  python stock_bot/stock_bot.py --order "BUY AAPL 100"   # one manual order
  python stock_bot/stock_bot.py --selftest      # offline logic check
  python3 stock_bot/stock_bot.py --moomoo --local  # on Matthew's Mac: trade
                                  # through Moomoo (moomoo.json, MOOMOO-SETUP.md)
"""

import datetime as dt
import json
import os
import subprocess
import sys
import time
import urllib.error
import urllib.parse
import urllib.request

import strategy

HERE = os.path.dirname(os.path.abspath(__file__))
WATCHLIST = os.path.join(HERE, "watchlist.json")


def _arg(name):
    """Value after --name, or None (2026-11-04: one engine, several dip robots)."""
    if name in sys.argv and sys.argv.index(name) + 1 < len(sys.argv):
        return sys.argv[sys.argv.index(name) + 1]
    return None


def _repo_path(p):
    return p if os.path.isabs(p) else os.path.join(os.path.dirname(HERE), p)


# Optional, for a second dip robot (Grok's Quality Dip). With none given, the Dip
# robot runs exactly as before: watchlist.json, paper/account.json, stock-live.
if _arg("--config"):
    WATCHLIST = _repo_path(_arg("--config"))
ACCOUNT_FILE = _repo_path(_arg("--account")) if _arg("--account") else None
LIVE_BRANCH = _arg("--branch")
PAUSE_FILE = os.path.join(HERE, "PAUSE")

PAPER_API = "https://paper-api.alpaca.markets"
LIVE_API = "https://api.alpaca.markets"
DATA_API = "https://data.alpaca.markets"

OPEN_STATUSES = {"new", "accepted", "pending_new", "partially_filled",
                 "accepted_for_bidding", "pending_replace", "held"}

# GitHub-hosted jobs die at 6h; stop cleanly before that. The hourly
# schedule queues the next run, which carries on until the close.
MAX_LOOP_SECONDS = 5 * 3600 + 45 * 60
RELOAD_SECONDS = 60      # re-read the watchlist from GitHub this often
HEARTBEAT_SECONDS = 1800
SNAPSHOT_SECONDS = 120   # live page refresh (practice account only)
MAX_ERRORS_IN_A_ROW = 10

# Sell rules for a stock still held after it was taken off the watchlist:
# the default 8/20/10 set's exits (take profit +20%, stop-loss -10%).
ORPHAN_RULES = {"take_profit_pct": 20, "stop_loss_pct": 10}

LOCAL = "--local" in sys.argv
MOOMOO = "--moomoo" in sys.argv

# What the bot has been doing, newest last — shown on the Practice Desk.
EVENTS = []


def event(text, kind="info"):
    EVENTS.append({"time": dt.datetime.now(dt.timezone.utc).isoformat(
        timespec="seconds"), "kind": kind, "text": text})
    del EVENTS[:-40]


def say(public, private=None):
    """Print a public-safe line; add private detail only with --local."""
    print(public if not (LOCAL and private) else f"{public} | {private}")


# ---------------------------------------------------------------- broker I/O

class Alpaca:
    def __init__(self, live):
        pre = "ALPACA_LIVE_" if live else "ALPACA_"
        self.key = os.environ.get(pre + "KEY_ID", "")
        self.secret = os.environ.get(pre + "SECRET_KEY", "")
        self.base = LIVE_API if live else PAPER_API

    def ready(self):
        return bool(self.key and self.secret)

    def _call(self, url, method="GET", body=None):
        data = json.dumps(body).encode() if body is not None else None
        req = urllib.request.Request(url, data=data, method=method, headers={
            "APCA-API-KEY-ID": self.key,
            "APCA-API-SECRET-KEY": self.secret,
            "Content-Type": "application/json",
        })
        try:
            with urllib.request.urlopen(req, timeout=30) as r:
                raw = r.read()
                return json.loads(raw) if raw else {}
        except urllib.error.HTTPError as e:
            # Error bodies can echo order details; keep them off public logs.
            detail = e.read().decode(errors="replace")[:300]
            raise RuntimeError(f"Alpaca HTTP {e.code} on {method} "
                               f"{urllib.parse.urlparse(url).path}"
                               + (f": {detail}" if LOCAL else "")) from None

    def trade(self, path, method="GET", body=None):
        return self._call(self.base + path, method, body)

    def data(self, path, params):
        return self._call(f"{DATA_API}{path}?{urllib.parse.urlencode(params)}")

    def clock(self):
        return self.trade("/v2/clock")

    def positions(self):
        return {p["symbol"]: p for p in self.trade("/v2/positions")}

    def orders_today(self):
        # The latest 08:00 UTC (3-4am New York): see trading_day_start.
        from paper_broker import trading_day_start
        since = trading_day_start()
        return self.trade("/v2/orders?" + urllib.parse.urlencode({
            "status": "all", "limit": 500,
            "after": since.strftime("%Y-%m-%dT%H:%M:%SZ")}))

    def latest_prices(self, symbols):
        out = self.data("/v2/stocks/trades/latest",
                        {"symbols": ",".join(symbols), "feed": "iex"})
        return {s: float(t["p"]) for s, t in out.get("trades", {}).items()}

    def daily_closes(self, symbols, days=40):
        start = (dt.date.today() - dt.timedelta(days=days * 2)).isoformat()
        out = self.data("/v2/stocks/bars", {
            "symbols": ",".join(symbols), "timeframe": "1Day",
            "start": start, "limit": 10000, "feed": "iex"})
        return {s: [float(b["c"]) for b in bars][-days:]
                for s, bars in out.get("bars", {}).items()}

    def buy(self, symbol, dollars):
        return self.trade("/v2/orders", "POST", {
            "symbol": symbol, "notional": f"{dollars:.2f}", "side": "buy",
            "type": "market", "time_in_force": "day"})

    def sell_all(self, symbol):
        return self.trade(f"/v2/positions/{urllib.parse.quote(symbol)}",
                          "DELETE")


# ------------------------------------------------------------ decision logic

def bet_size(cfg, value):
    """With "sizing" set, each buy is a share of the whole account (cash +
    stocks), so bets grow as deposits come in. Returns (bet, per-stock cap,
    smallest worthwhile bet) or None when sizing is off."""
    z = cfg.get("sizing")
    if not z:
        return None
    bet = max(float(z.get("min_bet", 100)),
              value * float(z.get("bet_pct_of_account", 10)) / 100)
    cap = max(bet, value * float(z.get("max_per_stock_pct", 20)) / 100)
    return bet, cap, float(z.get("min_bet", 100))


def history_days(cfg):
    """Daily closes to fetch: 40 by default, more when a long average is used."""
    longest = max([int(cfg.get("trend_days") or 0),
                   int((cfg.get("ride") or {}).get("days") or 0) if (cfg.get("ride") or {}).get("on") else 0]
                  + [int(s.get("trend_days") or 0) for s in cfg.get("stocks", [])])
    return max(40, longest + 10)


def decide(cfg, prices, closes, positions, orders_today, cash=None,
           whole_shares=False):
    """Pure function: returns a list of (side, symbol, dollars, reason).

    Sells are listed before buys so freed-up cash counts. Every cap is
    enforced here, so the self-test covers them. Sells are never blocked by
    the daily order cap (it exists to stop buy churn); they still use up
    slots, so a busy day means fewer buys, never a skipped stop-loss.
    Every position is checked, not just listed stocks. When the broker reports
    `cash` and the watchlist has "sizing", buys are sized from the account
    (see bet_size) and never spend more cash than there is. With
    whole_shares (Moomoo's API takes no fractions) a buy smaller than one
    share at the limit price is skipped rather than sent to fail.
    """
    actions = []
    invested = sum(float(p.get("market_value", 0)) for p in positions.values())
    sizing = bet_size(cfg, cash + invested) if cash is not None else None
    # Any order today (buy or sell) blocks another buy of that stock, so a
    # stop-loss sell can't be followed by a dip re-buy seconds later.
    traded_today = {o["symbol"] for o in orders_today}
    pending = {o["symbol"] for o in orders_today
               if o.get("status") in OPEN_STATUSES}
    orders_left = int(cfg.get("max_orders_per_day", 4)) - len(orders_today)

    watch = {s["symbol"].upper(): s for s in cfg.get("stocks", [])}
    # "ride": hold while above the long average, sell under it (replaces dips).
    ride = cfg.get("ride") if (cfg.get("ride") or {}).get("on") else None
    trend_days = int(cfg.get("trend_days") or 0)
    for sym, pos in positions.items():
        price = prices.get(sym)
        if price is None or sym in pending:
            continue
        rules = watch.get(sym) or cfg.get("orphan_rules") or ORPHAN_RULES
        if ride and sym in watch:
            hit = strategy.ride_sell_reason(price, closes.get(sym), ride)
        else:
            hit = strategy.sell_reason(price, float(pos["avg_entry_price"]), rules)
        reason = hit and (hit[1] if sym in watch
                          else f"{hit[1]} — off the list, default exits")
        if reason:
            actions.append(("SELL", sym, float(pos["market_value"]), reason))
            invested -= float(pos["market_value"])
            if cash is not None:
                cash += float(pos["market_value"])
            orders_left -= 1

    sold = {a[1] for a in actions}
    for s in cfg.get("stocks", []):
        sym = s["symbol"].upper()
        price = prices.get(sym)
        if price is None or sym in sold or sym in traded_today:
            continue
        held = float(positions.get(sym, {}).get("market_value", 0))
        if ride:
            if held:  # one position per stock, like the replay
                continue
            hit = strategy.ride_buy_reason(price, closes.get(sym), ride)
        else:
            high = max(closes[sym][-20:]) if closes.get(sym) else None
            hit = strategy.buy_reason(price, high, s)
            if hit and int(s.get("trend_days") or trend_days):
                ok, why = strategy.trend_ok(price, closes.get(sym),
                                            int(s.get("trend_days") or trend_days))
                hit = hit and ok and (hit[0], f"{hit[1]}, {why}")
        if not hit:
            continue
        reason = hit[1]
        if sizing:
            bet, cap, floor = sizing
            dollars = min(bet, cap - held, cash)
            if dollars < floor:  # too small: the fee would eat it
                continue
        else:
            dollars = min(float(s.get("dollars_per_buy", 0)),
                          float(s.get("max_position_dollars", 0)) - held,
                          float(cfg.get("max_total_invested", 0)) - invested)
        if dollars < 1 or orders_left <= 0:
            continue
        if whole_shares and dollars < price * 1.006:
            continue
        actions.append(("BUY", sym, round(dollars, 2), reason))
        invested += dollars
        if cash is not None:
            cash -= dollars
        orders_left -= 1
    return actions


# ------------------------------------------------------------------- alerts

def notify(title, body, priority="low"):
    # 2026-11-04 (Matthew: "only important info rings"): practice-robot news is low = silent;
    # only explicit "high" calls (real orders, a robot that stopped) buzz.
    topic = os.environ.get("NTFY_TOPIC", "")
    if not topic or os.environ.get("QUIET"):
        return
    req = urllib.request.Request(
        f"https://ntfy.sh/{topic}", data=body.encode(), method="POST",
        headers={"Title": title, "Tags": "chart_with_upwards_trend",
                 "Priority": priority})
    try:
        urllib.request.urlopen(req, timeout=20).read()
    except Exception as e:  # an alert failing must not hide a trade
        print(f"ntfy push failed: {type(e).__name__}")


# --------------------------------------------------------------------- main

def load_cfg():
    with open(WATCHLIST) as f:
        return json.load(f)


def moomoo_overrides(cfg):
    """--moomoo (Matthew's Mac): same stocks and rules as the watchlist,
    but the broker, mode and auto-trade switch come from moomoo.json, so
    the practice bot on GitHub is never pointed at a real account."""
    if not MOOMOO:
        return cfg
    import moomoo_broker
    m = moomoo_broker.load_config()
    return dict(cfg, broker="moomoo",
                mode="live" if m.get("env") == "real" else "paper",
                live_auto_trade=bool(m.get("live_auto_trade")))


def fresh_cfg(cfg):
    """Latest watchlist from GitHub, so edits (and pausing) reach a run
    that is already looping. Returns (cfg, paused). Keeps the old list if
    the fetch fails; a PAUSE file or "paused" either way means stop."""
    branch = os.environ.get("GITHUB_REF_NAME", "master")
    git = ["git", "-C", HERE]
    try:
        subprocess.run(git + ["fetch", "-q", "origin", branch], check=True,
                       timeout=30, capture_output=True)
        raw = subprocess.run(
            git + ["show", f"FETCH_HEAD:stock_bot/{os.path.basename(WATCHLIST)}"],
            check=True, timeout=10, capture_output=True).stdout
        cfg = json.loads(raw)
        paused_file = subprocess.run(
            git + ["cat-file", "-e", "FETCH_HEAD:stock_bot/PAUSE"],
            timeout=10, capture_output=True).returncode == 0
    except (subprocess.SubprocessError, OSError, ValueError):
        paused_file = os.path.exists(PAUSE_FILE)
    return cfg, bool(cfg.get("paused") or paused_file)


def manual_order(broker, text):
    """'BUY AAPL 100' (dollars) or 'SELL AAPL' (whole position)."""
    parts = text.upper().split()
    if len(parts) >= 2 and parts[0] == "SELL":
        broker.sell_all(parts[1])
        return f"SELL {parts[1]} (whole position)"
    if len(parts) == 3 and parts[0] == "BUY":
        dollars = float(parts[2].lstrip("$"))
        if not 1 <= dollars <= 5000:
            raise SystemExit("Manual buy must be between $1 and $5000.")
        broker.buy(parts[1], dollars)
        return f"BUY {parts[1]} ${dollars:.2f}"
    raise SystemExit('Order must look like "BUY AAPL 100" or "SELL AAPL".')


def check(broker, cfg, closes, label, once, already):
    """One look at the prices; places (or proposes) what the rules say.
    `already` maps (side, symbol) to when it may be tried again, so an idea
    is sent once per run and a failed order is retried every 5 minutes, not
    every 10 seconds. Returns the number of orders placed."""
    # Price everything held as well as the list, so a stock taken off the
    # list is still guarded and valued at today's price, not what was paid.
    symbols = sorted({s["symbol"].upper() for s in cfg.get("stocks", [])}
                     | set(broker.positions()))
    prices = broker.latest_prices(symbols)
    now = time.monotonic()
    cash = broker.cash() if hasattr(broker, "cash") else None
    actions = [a for a in decide(cfg, prices, closes, broker.positions(),
                                 broker.orders_today(), cash,
                                 getattr(broker, "whole_shares", False))
               if already.get((a[0], a[1]), 0) <= now]
    if not actions:
        if once:
            print(f"Checked {len(symbols)} stocks — no trades this run.")
        return 0

    lines = [f"{side} {sym} ${amt:,.2f} — {why}"
             for side, sym, amt, why in actions]
    live = label == "LIVE"
    if "--dry-run" in sys.argv or (live and not cfg.get("live_auto_trade")):
        already.update({(a[0], a[1]): float("inf") for a in actions})
        for line in lines:
            event("Idea sent to your phone: " + line, "idea")
        say(f"{len(actions)} trade idea(s) sent to phone, none placed.",
            "; ".join(lines))
        notify(f"Stock bot ({label}): {len(actions)} idea(s) — you decide",
               "\n".join(lines) + "\n\n" + getattr(
                   broker, "manual_hint", "To place one: Actions → Stock bot → "
                   "Run workflow → order, e.g. BUY AAPL 100"), "high")
        return 0

    done, failed = [], []
    for (side, sym, amt, why), line in zip(actions, lines):
        already[(side, sym)] = now + 300
        try:
            broker.sell_all(sym) if side == "SELL" else broker.buy(sym, amt)
            done.append(line)
            event(("Bought " if side == "BUY" else "Sold ")
                  + line.split(" ", 1)[1], side.lower())
        except RuntimeError as e:
            failed.append(f"{line} — FAILED: {e}")
            event(f"{line} didn't go through: {e}", "error")
    say(f"Placed {len(done)} order(s), {len(failed)} failed.",
        "; ".join(done + failed))
    notify(f"Stock bot ({label}): {len(done)} order(s) placed",
           "\n".join(done + failed), "high" if (failed or live) else "low")  # practice orders silent, real ones loud (11-05)
    return len(done)


def wait_for_open(broker, clock):
    """If the open is under an hour away, sleep until it (the first
    scheduled run lands before 9:30). Returns True once the market is open."""
    if clock.get("is_open"):
        return True
    opens = dt.datetime.fromisoformat(clock["next_open"])
    wait = (opens - dt.datetime.now(dt.timezone.utc)).total_seconds()
    if not 0 < wait <= 3600 or "--once" in sys.argv:
        return False
    print(f"Market opens in {wait / 60:.0f} min — waiting.")
    time.sleep(wait + 5)
    return bool(broker.clock().get("is_open"))


def run():
    started = time.monotonic()  # the job clock includes any wait for the open
    cfg = moomoo_overrides(load_cfg())
    if cfg.get("broker") == "moomoo":
        if os.environ.get("GITHUB_ACTIONS"):
            print("Moomoo runs on Matthew's Mac only, never on GitHub.")
            return 0
        from moomoo_broker import MoomooBroker
        broker = MoomooBroker()
        live = broker.real
        label = "LIVE" if live else "Moomoo practice"
        if "--order" in sys.argv:
            print("Place manual orders in the Moomoo app.")
            return 0
    elif cfg.get("broker", "practice") == "practice":
        # Our own practice account (paper_broker.py): real prices, fake
        # money, real-world fees. Alpaca won't take Canadian residents.
        from paper_broker import PaperBroker
        broker = (PaperBroker(cfg.get("paper_costs"), path=ACCOUNT_FILE)
                  if ACCOUNT_FILE else PaperBroker(cfg.get("paper_costs")))
        live, label = False, "practice"
        try:  # paydays that have come due since the last run
            if broker.apply_deposits(cfg.get("practice_deposits")):
                print("Practice deposit added.")
        except (RuntimeError, KeyError, ValueError):
            print("Practice deposit skipped (no FX rate); retrying next run.")
        if "--order" in sys.argv:
            print("The practice account only trades by the rules.")
            return 0
    else:
        live = cfg.get("mode") == "live"
        label = "LIVE" if live else "paper"
        broker = Alpaca(live)
    if not broker.ready():
        print(getattr(broker, "not_ready_help",
                      f"No Alpaca {label} keys set — nothing to do. See README."))
        if label != "practice":
            notify(f"Stock bot ({label}): not connected",
                   getattr(broker, "not_ready_help", "Check the broker keys."),
                   "high")
        return 0

    if "--order" in sys.argv:
        done = manual_order(broker, sys.argv[sys.argv.index("--order") + 1])
        say("Manual order sent.", done)
        notify(f"Stock bot ({label}): order sent", done, "high")
        return 0

    stats = {"checks": 0, "every": None, "started": None}

    def snapshot(closes, market_open):
        if label != "practice":
            return  # never publish a real account's numbers
        try:
            import live_snapshot
            bot = dict(stats, events=list(EVENTS))
            snap = live_snapshot.build(broker, cfg, closes, market_open, bot)
            if LIVE_BRANCH:
                live_snapshot.publish(snap, LIVE_BRANCH)
            else:
                live_snapshot.publish(snap)
        except Exception as e:  # the page must never stop the trading
            print(f"Live page update skipped ({type(e).__name__}).")

    if "--snapshot" in sys.argv:
        symbols = [s["symbol"].upper() for s in cfg.get("stocks", [])]
        snapshot(broker.daily_closes(symbols, history_days(cfg)),
                 bool(broker.clock().get("is_open")))
        print("Live page updated.")
        return 0

    if cfg.get("paused") or os.path.exists(PAUSE_FILE):
        print("Paused — no trades.")
        return 0
    if not cfg.get("stocks"):
        print("Watchlist is empty.")
        return 0
    if not wait_for_open(broker, broker.clock()):
        print("Market closed — no trades.")
        return 0

    every = float(cfg.get("check_every_seconds", 0))
    once = "--once" in sys.argv or "--dry-run" in sys.argv or every <= 0
    if once:
        symbols = sorted({s["symbol"].upper() for s in cfg["stocks"]})
        check(broker, cfg, broker.daily_closes(symbols, history_days(cfg)), label, True, {})
        return 0

    # Loop mode: keep watching until the close (or, on GitHub, the 5h45m
    # job budget — a Mac has no job limit, so it just runs to the close).
    job_limit = (MAX_LOOP_SECONDS if os.environ.get("GITHUB_ACTIONS")
                 else 8 * 3600)
    every = max(every, 5)  # Alpaca's free plan allows 200 calls/min
    closes_at = dt.datetime.fromisoformat(broker.clock()["next_close"])
    last_reload = last_beat = time.monotonic()
    last_snap = 0.0
    closes, closes_for = {}, None
    already, placed, checks, errors = {}, 0, 0, 0
    print(f"Watching every {every:g}s until the close.")
    stats.update(every=every, started=dt.datetime.now(
        dt.timezone.utc).isoformat(timespec="seconds"))
    event(f"Market's open. Watching {len(cfg['stocks'])} stocks every "
          f"{every:g} seconds.", "start")
    while True:
        now = time.monotonic()
        if dt.datetime.now(dt.timezone.utc) >= closes_at:
            print("Market closed.")
            event(f"Market closed. {checks:,} checks today, {placed} "
                  f"trade{'s' if placed != 1 else ''}.", "stop")
            break
        if now - started >= job_limit:
            print("Hit the job time limit — the next scheduled run takes over.")
            break
        if now - last_reload >= RELOAD_SECONDS:
            cfg, paused = fresh_cfg(cfg)
            cfg = moomoo_overrides(cfg)
            last_reload = now
            if paused:
                print("Paused from the watchlist — stopping.")
                event("Paused from the watchlist. Stopped watching.", "stop")
                notify(f"Stock bot ({label}): paused", "Stopped watching.")
                break
            if (cfg.get("mode") == "live") != live or (
                    cfg.get("broker", "practice") == "practice") != (
                    label == "practice"):
                print("Mode changed — stopping; the next run uses the new mode.")
                break
        try:
            symbols = tuple(sorted({s["symbol"].upper()
                                    for s in cfg.get("stocks", [])}))
            if symbols != closes_for:  # daily bars: once, or on list change
                closes, closes_for = broker.daily_closes(list(symbols), history_days(cfg)), symbols
            done = check(broker, cfg, closes, label, False, already)
            placed += done
            checks += 1
            stats["checks"] = checks
            errors = 0
            if done or now - last_snap >= SNAPSHOT_SECONDS:
                if not done:
                    if EVENTS and EVENTS[-1]["kind"] == "quiet":
                        EVENTS.pop()  # keep one rolling "all quiet" line
                    event(f"Checked {len(symbols)} stocks. No rule hit, "
                          "nothing to do.", "quiet")
                snapshot(closes, True)
                last_snap = now
        except (RuntimeError, urllib.error.URLError, OSError,
                ValueError, KeyError) as e:
            errors += 1
            print(f"Check failed ({type(e).__name__}), {errors} in a row.")
            event(f"Couldn't get prices ({errors} in a row). Retrying in "
                  "30 seconds.", "error")
            if errors >= MAX_ERRORS_IN_A_ROW:
                notify(f"Stock bot ({label}): stopped",
                       f"{errors} failed checks in a row, last: {e}", "high")
                return 1
            time.sleep(30)
            continue
        if now - last_beat >= HEARTBEAT_SECONDS:
            print(f"Still watching: {checks} checks so far.")
            last_beat = now
        time.sleep(every)
    snapshot(closes, False)
    print(f"Done: {checks} checks, {placed} order(s) placed.")
    return 0


def selftest():
    cfg = {"max_total_invested": 250, "max_orders_per_day": 3, "stocks": [
        {"symbol": "AAA", "buy_dip_pct": 5, "dollars_per_buy": 100,
         "max_position_dollars": 150, "take_profit_pct": 20,
         "stop_loss_pct": 10},
        {"symbol": "BBB", "buy_below": 50, "dollars_per_buy": 100,
         "max_position_dollars": 300},
        {"symbol": "CCC", "buy_below": 10, "dollars_per_buy": 100,
         "max_position_dollars": 300, "stop_loss_pct": 10},
    ]}
    closes = {"AAA": [100] * 20}
    # AAA 6% under its high, holds $80 -> buy capped to $70 by position cap.
    # BBB under buy_below -> buy capped by max_total_invested.
    # CCC down 20% from entry -> stop-loss sell, and no re-buy same run.
    pos = {"AAA": {"avg_entry_price": "94", "market_value": "80"},
           "CCC": {"avg_entry_price": "10", "market_value": "40"}}
    acts = decide(cfg, {"AAA": 94, "BBB": 40, "CCC": 8}, closes, pos, [])
    got = [(a[0], a[1], a[2]) for a in acts]
    want = [("SELL", "CCC", 40.0), ("BUY", "AAA", 70.0), ("BUY", "BBB", 100.0)]
    assert got == want, got
    # Already bought AAA today -> skip it; daily order cap of 3 with 2 used.
    acts = decide(cfg, {"AAA": 94, "BBB": 40, "CCC": 8}, closes, pos,
                  [{"symbol": "AAA", "side": "buy"}, {"symbol": "X"}])
    assert [(a[0], a[1]) for a in acts] == [("SELL", "CCC")], acts
    # Sold CCC earlier today -> no dip/below re-buy; open sell -> no 2nd sell.
    acts = decide(cfg, {"AAA": 100, "BBB": 60, "CCC": 5}, closes,
                  {"CCC": {"avg_entry_price": "10", "market_value": "40"}},
                  [{"symbol": "CCC", "side": "sell", "status": "new"}])
    assert acts == [], acts
    # Take-profit.
    acts = decide(cfg, {"AAA": 120}, closes,
                  {"AAA": {"avg_entry_price": "100", "market_value": "120"}},
                  [])
    assert acts[0][:2] == ("SELL", "AAA"), acts
    # Sizing from the account: $2,000 value, 10% bets = $200, cash $150
    # -> only $150 left, which is above the $100 floor, so it buys $150;
    # with $50 cash it skips (the fee would eat a $50 bet).
    zc = {"max_orders_per_day": 5, "sizing": {"bet_pct_of_account": 10,
          "min_bet": 100, "max_per_stock_pct": 20},
          "stocks": [{"symbol": "AAA", "buy_below": 50},
                     {"symbol": "BBB", "buy_below": 50}]}
    held = {"ZZZ": {"avg_entry_price": "1", "market_value": "1850"}}
    acts = decide(zc, {"AAA": 40, "BBB": 40}, {}, held, [], cash=150)
    assert [(a[1], a[2]) for a in acts] == [("AAA", 150)], acts
    acts = decide(zc, {"AAA": 40}, {}, held, [], cash=50)
    assert acts == [], acts
    # Whole shares (Moomoo): a $285 bet buys a $40 stock but not a $400
    # one, which fractional practice shares would have bought.
    zw = dict(zc, stocks=[{"symbol": "AAA", "buy_below": 50},
                          {"symbol": "BBB", "buy_below": 500}])
    acts = decide(zw, {"AAA": 40, "BBB": 400}, {}, held, [], cash=1000,
                  whole_shares=True)
    assert [(a[1], a[2]) for a in acts] == [("AAA", 285)], acts
    acts = decide(zw, {"AAA": 40, "BBB": 400}, {}, held, [], cash=1000)
    assert [a[1] for a in acts] == ["AAA", "BBB"], acts
    # Order cap used up (3 of 3) on a bad day: the stop-loss still sells,
    # and no buy gets through.
    acts = decide(cfg, {"AAA": 94, "BBB": 40, "CCC": 8}, closes, pos,
                  [{"symbol": f"S{i}", "status": "filled"} for i in range(3)])
    assert [(a[0], a[1]) for a in acts] == [("SELL", "CCC")], acts
    # Taken off the list while held, now down 40%: still sold, on the
    # default exits; up 5% it is left alone.
    gone = {"PFE": {"avg_entry_price": "25", "market_value": "60"}}
    acts = decide(cfg, {"PFE": 15}, closes, gone, [])
    assert [(a[0], a[1]) for a in acts] == [("SELL", "PFE")], acts
    assert "off the list" in acts[0][3], acts
    assert decide(cfg, {"PFE": 26.25}, closes, gone, []) == []
    # Trend check (2026-12-08): a 12% dip under a falling 200-day average is
    # skipped; the same dip above a rising average is bought; no history = skip.
    tc = {"trend_days": 200, "max_orders_per_day": 4, "max_total_invested": 500,
          "stocks": [{"symbol": "T", "buy_dip_pct": 12, "dollars_per_buy": 100,
                      "max_position_dollars": 100}]}
    falling = {"T": [200.0] * 180 + [100.0] * 20}   # average 190
    rising = {"T": [50.0] * 180 + [100.0] * 20}     # average 55
    assert decide(tc, {"T": 87}, falling, {}, []) == []
    acts = decide(tc, {"T": 87}, rising, {}, [])
    assert [(a[0], a[1]) for a in acts] == [("BUY", "T")] and "200-day" in acts[0][3], acts
    assert decide(tc, {"T": 87}, {"T": [100.0] * 50}, {}, []) == []
    # Ride the trend: buy over avg+1%, keep inside the gap, sell under avg-2%,
    # never top up a holding, and keep (don't sell) when history is missing.
    rc = {"ride": {"on": True, "days": 200, "buy_above_pct": 1, "sell_below_pct": 2},
          "max_orders_per_day": 4, "max_total_invested": 500,
          "stocks": [{"symbol": "R", "buy_dip_pct": 12, "dollars_per_buy": 100,
                      "max_position_dollars": 200, "stop_loss_pct": 5}]}
    flat = {"R": [100.0] * 200}
    acts = decide(rc, {"R": 101.5}, flat, {}, [])
    assert [(a[0], a[1]) for a in acts] == [("BUY", "R")], acts
    assert decide(rc, {"R": 100.5}, flat, {}, []) == []
    hr = {"R": {"avg_entry_price": "120", "market_value": "90"}}
    assert decide(rc, {"R": 99}, flat, hr, []) == []   # 18% under entry, inside gap: keep
    assert decide(rc, {"R": 110}, flat, hr, []) == []  # no top-up
    acts = decide(rc, {"R": 97.5}, flat, hr, [])
    assert [(a[0], a[1]) for a in acts] == [("SELL", "R")], acts
    assert decide(rc, {"R": 50}, {}, hr, []) == []
    assert history_days(rc) == 210 and history_days(tc) == 210 and history_days(cfg) == 40
    # Real watchlist parses and has sane caps.
    real = load_cfg()
    assert real["mode"] in ("paper", "live"), real["mode"]
    for s in real["stocks"]:
        assert s["symbol"] and s["dollars_per_buy"] > 0, s
    print("selftest OK")
    return 0


if __name__ == "__main__":
    sys.exit(selftest() if "--selftest" in sys.argv else run())

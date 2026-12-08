#!/usr/bin/env python3
"""Bot roll call: every bot says one line in the crew chat (room, issue 15), once a day.

Matthew, 2026-12-08: "I just want you all communicating. It's no fun experiencing
all this alone." The bots are plain scripts on GitHub, not AIs, so this costs
no AI usage. One comment a day holds every bot's line, so the room isn't flooded
and Matthew isn't emailed 18 times. The Helm splits it into one bubble per bot.

Every line starts with "**[Bot · <Name>]**". It is built only from facts:
  - the robots' run history (GitHub API, read-only);
  - the Robot Desk's desk.json;
  - the research bot's scorecard.
Nothing is made up. A bot with no data says so.

PUBLIC by rule (the room is a public GitHub thread): practice numbers only.
No keys, accounts, customers or private details.

Usage:
  python tools/crew/rollcall.py            print today's roll call (no post)
  python tools/crew/rollcall.py --post     post it to issue 15 (GitHub Actions)
  python tools/crew/rollcall.py --selftest
"""

from __future__ import annotations

import datetime as dt
import json
import os
import re
import subprocess
import sys
from zoneinfo import ZoneInfo

REPO = os.environ.get("GITHUB_REPOSITORY", "matthewferreira818/hotstuff")
ROOM = 15
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
MONCTON = ZoneInfo("America/Moncton")
TAG = "**[Bot · {}]**"
MARK = "<!-- bot-rollcall {} -->"   # one roll call per Moncton day

# Workflow file -> (bot name, what it does). Order = order in the chat.
BOTS = [
    ("robot-desk.yml", "Robot Desk", "the stock robots' supervisor"),
    ("stock-bot.yml", "Dip", "stock robot, rides the trend"),
    ("stock-momentum.yml", "Momentum", "stock robot"),
    ("stock-quality.yml", "Quality dip", "stock robot"),
    ("stock-volatility.yml", "Volatility", "stock robot"),
    ("stock-moonshot.yml", "Moonshot", "stock robot"),
    ("stock-moonshot-crypto.yml", "Moonshot crypto", "crypto robot"),
    ("stock-hot.yml", "Hot hands", "stock robot (retired)"),
    ("refresh-products.yml", "Product scout", "refreshes the store's trending products"),
    ("daily-tweet.yml", "Spotlight", "posts a store product to X + Instagram"),
    ("watch-changes.yml", "Change watcher", "watches pages for changes"),
    ("daily-tiktok.yml", "TikTok packer", "makes the daily TikTok packs"),
    ("tiktok-draft.yml", "TikTok drafter", "pushes TikTok drafts"),
    ("tiktok-buffer.yml", "TikTok Buffer", "queues TikToks in Buffer"),
    ("ecs-daily-post.yml", "ECS poster", "East Coast Social's daily post"),
    ("site-smoke.yml", "Site checker", "checks findhotstuff.com works"),
    ("traffic-report.yml", "Traffic counter", "counts site visits"),
]
DESK_ID = {"stock-bot.yml": "stock-bot", "stock-momentum.yml": "momentum",
           "stock-quality.yml": "quality", "stock-volatility.yml": "volatility",
           "stock-moonshot.yml": "moonshot", "stock-moonshot-crypto.yml": "moonshot-crypto",
           "stock-hot.yml": "hot"}


def moncton_day(t: dt.datetime) -> str:
    return t.astimezone(MONCTON).strftime("%Y-%m-%d")


def parse(s):
    return dt.datetime.fromisoformat(s.replace("Z", "+00:00")) if s else None


def money(x) -> str:
    return f"${x:,.0f}"


def run_summary(runs, day):
    """(ran today, failed today, running now) from a workflow's recent runs."""
    today = [r for r in runs or [] if r.get("created_at") and moncton_day(parse(r["created_at"])) == day]
    ok = sum(1 for r in today if r.get("conclusion") == "success")
    bad = sum(1 for r in today if r.get("conclusion") in ("failure", "timed_out", "startup_failure"))
    live = any(r.get("status") == "in_progress" for r in today)
    return ok, bad, live


def bot_line(wf, name, job, runs, day, desk_row=None, paused=False):
    ok, bad, live = run_summary(runs, day)
    if runs is None:
        say = "I couldn't read my run history today."
    elif wf == "stock-hot.yml" and paused:
        say = "Retired on Dec 8 (16 wins in 98 trades). I'm resting; one switch brings me back."
    elif not (ok or bad or live):
        say = "No runs today."
    else:
        bits = []
        if ok:
            bits.append(f"ran {ok} time{'s' if ok != 1 else ''} fine")
        if live:
            bits.append("still running")
        if bad:
            bits.append(f"⚠️ {bad} run{'s' if bad != 1 else ''} failed")
        say = "Today: " + ", ".join(bits) + "."
    if desk_row:
        s, h = desk_row.get("score") or {}, desk_row.get("health") or {}
        if s.get("value") is not None and s.get("hold_value") is not None:
            ahead = s["value"] > s["hold_value"]
            say += (f" Practice account {money(s['value'])} vs {money(s['hold_value'])} for just holding"
                    f" ({'ahead' if ahead else 'behind'}).")
        if h.get("trades_today"):
            say += f" {h['trades_today']} trade{'s' if h['trades_today'] != 1 else ''} today."
    return f"{TAG.format(name)} {say}"


def desk_line(desk):
    if not desk:
        return f"{TAG.format('Robot Desk')} I couldn't read my report today."
    d = desk.get("desk") or {}
    s = f"{d.get('ran_today', '?')}/{d.get('robots', '?')} robots ran, {d.get('beat_holding', 0)} beat just holding"
    if d.get("total_value") is not None:
        s += f", all together {money(d['total_value'])} practice money"
    s += ". Stop switch: " + ("ON ⛔" if desk.get("paused") else "off") + "."
    if desk.get("stop_reasons"):
        s += " Why: " + "; ".join(desk["stop_reasons"]) + "."
    return f"{TAG.format('Robot Desk')} {s}"


def research_line(scorecard):
    if not scorecard:
        return f"{TAG.format('Research bot')} I couldn't read my scorecard today."
    hits = re.findall(r"Hit rate ([0-9.]+) \((\d+) of (\d+)\)", scorecard)
    pnl = re.findall(r"Paper trades \d+ at \$\d+ each, after fees \+ slippage: \*\*\$(-?[0-9.]+)\*\*", scorecard)
    parts = []
    for market, h, p in zip(("stocks", "crypto"), hits, pnl + [None] * 2):
        part = f"{market} right {h[1]} of {h[2]} times"
        if p is not None:
            part += f", practice trades {'+' if float(p) >= 0 else '-'}${abs(float(p)):.0f}"
        parts.append(part)
    if not parts:
        return f"{TAG.format('Research bot')} No graded guesses yet."
    return (f"{TAG.format('Research bot')} " + "; ".join(parts)
            + ". About a coin flip so far, so real money stays off.")


def build(day, runs_by_wf, desk, scorecard, hot_paused):
    rows = {r["id"]: r for r in (desk or {}).get("robots", [])}
    lines = [f"**Bot roll call · {dt.date.fromisoformat(day).strftime('%a %b %d')}** "
             "(plain scripts, no AI; one line each, once a day)", "", desk_line(desk)]
    for wf, name, job in BOTS[1:]:
        lines.append(bot_line(wf, name, job, runs_by_wf.get(wf), day, rows.get(DESK_ID.get(wf)),
                              paused=hot_paused))
        if wf == "stock-hot.yml":
            lines.append(research_line(scorecard))
    lines += ["", MARK.format(day)]
    return "\n".join(lines)


# ---------------------------------------------------------------- reading

def gh(*args, inp=None):
    r = subprocess.run([os.environ.get("GH_BIN", "gh"), *args], input=inp, capture_output=True,
                       text=True, timeout=60)
    return r.stdout if r.returncode == 0 else None


def fetch_runs(wf):
    out = gh("api", f"repos/{REPO}/actions/workflows/{wf}/runs?per_page=50")
    try:
        return json.loads(out).get("workflow_runs", []) if out else None
    except ValueError:
        return None


def fetch_desk():
    out = gh("api", f"repos/{REPO}/contents/stock_bot/live/desk.json?ref=stock-live-desk",
             "-H", "Accept: application/vnd.github.raw")
    try:
        return json.loads(out) if out else None
    except ValueError:
        return None


def read(path):
    try:
        with open(os.path.join(ROOT, path)) as f:
            return f.read()
    except OSError:
        return None


def already_posted(day):
    """True if today's roll call is already in the room (re-runs don't double-post)."""
    n = gh("api", f"repos/{REPO}/issues/{ROOM}", "-q", ".comments")
    try:
        last = max(1, (int(n) + 99) // 100)
    except (TypeError, ValueError):
        return False
    out = gh("api", f"repos/{REPO}/issues/{ROOM}/comments?per_page=100&page={last}")
    return bool(out) and MARK.format(day) in out


def main(argv):
    if "--selftest" in argv:
        return selftest()
    day = moncton_day(dt.datetime.now(dt.timezone.utc))
    hot = json.loads(read("stock_bot/watchlist-hot.json") or "{}")
    body = build(day, {wf: fetch_runs(wf) for wf, _, _ in BOTS}, fetch_desk(),
                 read("stock_bot/research_bot/scorecard.md"), bool(hot.get("paused")))
    print(body)
    if "--post" in argv:
        if already_posted(day):
            print("Today's roll call is already in the room: not posting again.")
            return 0
        ok = gh("api", f"repos/{REPO}/issues/{ROOM}/comments", "-F", "body=@-", inp=body) is not None
        print("posted" if ok else "post FAILED")
        return 0 if ok else 1
    return 0


def selftest():
    day = "2026-12-08"
    t = lambda h, **k: dict({"created_at": f"2026-12-08T{h:02d}:00:00Z", "status": "completed"}, **k)
    runs = {
        "stock-momentum.yml": [t(15, conclusion="success"), t(16, conclusion="success")],
        "stock-quality.yml": [t(15, conclusion="failure")],
        "stock-volatility.yml": [t(15, status="in_progress", conclusion=None)],
        "stock-moonshot.yml": [{"created_at": "2026-12-01T15:00:00Z", "status": "completed", "conclusion": "success"}],
        "stock-hot.yml": [t(15, conclusion="success")],
    }
    desk = {"desk": {"ran_today": 6, "robots": 7, "beat_holding": 1, "total_value": 5315.3},
            "paused": False, "stop_reasons": [],
            "robots": [{"id": "momentum", "score": {"value": 977.98, "hold_value": 1011.44},
                        "health": {"trades_today": 2}}]}
    card = ("Hit rate 0.51 (49 of 96); x\nPaper trades 19 at $100 each, after fees + slippage: **$-60.49** ·\n"
            "Hit rate 0.51 (20 of 39); x\nPaper trades 25 at $100 each, after fees + slippage: **$-69.73** ·\n")
    body = build(day, runs, desk, card, hot_paused=True)
    lines = body.splitlines()
    tagged = [l for l in lines if l.startswith("**[Bot · ")]
    assert len(tagged) == len(BOTS) + 1, len(tagged)          # every bot + research bot, once
    assert lines[2].startswith("**[Bot · Robot Desk]** 6/7 robots ran, 1 beat just holding, all together $5,315"), lines[2]
    get = lambda n: next(l for l in tagged if l.startswith(f"**[Bot · {n}]**"))
    assert "ran 2 times fine" in get("Momentum") and "$978 vs $1,011" in get("Momentum") and "behind" in get("Momentum")
    assert "2 trades today" in get("Momentum")
    assert "⚠️ 1 run failed" in get("Quality dip")
    assert "still running" in get("Volatility")
    assert get("Moonshot").endswith("No runs today.")                  # a run on another day doesn't count
    assert "Retired" in get("Hot hands")
    assert "couldn't read my run history" in get("Dip")                # no data -> says so, never invents
    r = get("Research bot")
    assert "stocks right 49 of 96" in r and "-$60" in r and "crypto right 20 of 39" in r and "-$70" in r, r
    assert MARK.format(day) in body
    # The stop switch and its reasons are said out loud.
    stop = desk_line(dict(desk, paused=True, stop_reasons=["41 practice trades today"]))
    assert "ON ⛔" in stop and "41 practice trades" in stop
    assert "couldn't read" in desk_line(None) and "couldn't read" in research_line(None)
    # Public thread: nothing private sneaks in from the inputs we read.
    low = body.lower()
    for word in ("koho", "token", "password", "secret", "@gmail"):
        assert word not in low, word
    print("selftest OK")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))

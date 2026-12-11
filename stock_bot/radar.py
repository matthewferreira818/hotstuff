"""Radar: what is moving and what people are talking about, right now.

Looks only. It places no trades and holds no money. Every run it collects:

  * stock movers from Yahoo (biggest gainers, biggest losers, most traded,
    most searched),
  * how often each stock and coin is being mentioned on Reddit, counted by
    ApeWisdom (a free public counter that reads the big investing subreddits),
  * the coins people are searching for most on CoinGecko,

and publishes one small JSON file to the `stock-live-radar` branch. The Radar
page (stock_bot/live/radar/) reads it and adds live prices for every coin on
Kraken straight from Kraken's public feed.

Honest limits: X, TikTok, Facebook, Discord and Telegram do not let a free
program read their posts, and Reddit blocks direct reads from servers, so
Reddit comes through ApeWisdom's counts. A source that fails is skipped and
shown as "down" on the page; the others still publish.

    python stock_bot/radar.py              one run
    python stock_bot/radar.py --selftest   offline checks
    python stock_bot/radar.py --dry        fetch and print, publish nothing
"""

import datetime as dt
import html
import json
import sys
import urllib.request

import live_snapshot

BRANCH = "stock-live-radar"
UA = {"User-Agent": "Mozilla/5.0"}
APE = "https://apewisdom.io/api/v1.0/filter/{}/page/{}"
YAHOO_SCREEN = ("https://query1.finance.yahoo.com/v1/finance/screener/"
                "predefined/saved?scrIds={}&count=25")
YAHOO_TREND = "https://query1.finance.yahoo.com/v1/finance/trending/US?count=25"
GECKO_TREND = "https://api.coingecko.com/api/v3/search/trending"


def get(url):
    req = urllib.request.Request(url, headers=UA)
    with urllib.request.urlopen(req, timeout=30) as r:
        return json.load(r)


def ape_rows(pages):
    """ApeWisdom pages -> rows, most mentioned first."""
    out = []
    for d in pages:
        for x in d.get("results") or []:
            sym = str(x.get("ticker") or "").upper().replace(".X", "")
            if not sym:
                continue
            now = int(x.get("mentions") or 0)
            before = int(x.get("mentions_24h_ago") or 0)
            out.append({
                "symbol": sym, "name": html.unescape(x.get("name") or "")[:40],
                "mentions": now, "mentions_before": before,
                # How much louder than yesterday. None when there is no
                # yesterday to compare with, so the page never shows a made-up
                # "infinite" jump.
                "buzz_change_pct": (round((now / before - 1) * 100)
                                    if before >= 3 else None),
                "upvotes": int(x.get("upvotes") or 0),
            })
    out.sort(key=lambda r: -r["mentions"])
    return out


def yahoo_rows(d):
    """Yahoo screener answer -> rows."""
    out = []
    try:
        quotes = d["finance"]["result"][0]["quotes"]
    except (KeyError, IndexError, TypeError):
        return out
    for q in quotes:
        price, chg = q.get("regularMarketPrice"), q.get("regularMarketChangePercent")
        if not q.get("symbol") or price is None or chg is None:
            continue
        vol, avg = q.get("regularMarketVolume"), q.get("averageDailyVolume3Month")
        out.append({
            "symbol": q["symbol"],
            "name": (q.get("shortName") or q.get("longName") or "")[:40],
            "price": round(price, 4), "change_pct": round(chg, 2),
            "volume": vol,
            # 3.0 means three times its normal day's trading.
            "volume_x": round(vol / avg, 1) if vol and avg else None,
            "after_hours_pct": (round(q["postMarketChangePercent"], 2)
                                if q.get("postMarketChangePercent") is not None
                                else None),
        })
    return out


def gecko_rows(d):
    out = []
    for c in d.get("coins") or []:
        it = c.get("item") or {}
        if it.get("symbol"):
            out.append({"symbol": str(it["symbol"]).upper(),
                        "name": (it.get("name") or "")[:40],
                        "rank": it.get("market_cap_rank")})
    return out


def collect():
    """Fetch every source. One failing never stops the others."""
    snap = {"updated": dt.datetime.now(dt.timezone.utc).isoformat(
        timespec="seconds"), "sources": {}}

    def source(name, fn):
        try:
            rows = fn()
            snap["sources"][name] = "ok" if rows else "empty"
            return rows
        except Exception as e:                      # noqa: BLE001
            snap["sources"][name] = "down"
            print(f"{name}: down ({type(e).__name__})")
            return []

    snap["reddit_coins"] = source("Reddit mentions (coins)", lambda: ape_rows(
        [get(APE.format("all-crypto", p)) for p in (1, 2)]))[:80]
    snap["reddit_stocks"] = source("Reddit mentions (stocks)", lambda: ape_rows(
        [get(APE.format("all-stocks", p)) for p in (1, 2)]))[:80]
    snap["search_coins"] = source("CoinGecko most searched", lambda: gecko_rows(
        get(GECKO_TREND)))
    snap["stock_gainers"] = source("Yahoo biggest gainers", lambda: yahoo_rows(
        get(YAHOO_SCREEN.format("day_gainers"))))
    snap["stock_losers"] = source("Yahoo biggest losers", lambda: yahoo_rows(
        get(YAHOO_SCREEN.format("day_losers"))))
    snap["stock_active"] = source("Yahoo most traded", lambda: yahoo_rows(
        get(YAHOO_SCREEN.format("most_actives"))))
    snap["stock_searched"] = source("Yahoo most searched", lambda: [
        q["symbol"] for q in get(YAHOO_TREND)["finance"]["result"][0]["quotes"]])
    return snap


def selftest():
    rows = ape_rows([{"results": [
        {"ticker": "DOGE.X", "name": "Doge &amp; co", "mentions": 30,
         "mentions_24h_ago": 10, "upvotes": 5},
        {"ticker": "NEW.X", "name": "New", "mentions": 50,
         "mentions_24h_ago": 0, "upvotes": 1},
        {"ticker": "", "mentions": 9}]}])
    assert [r["symbol"] for r in rows] == ["NEW", "DOGE"], rows
    assert rows[1]["buzz_change_pct"] == 200
    assert rows[1]["name"] == "Doge & co"
    assert rows[0]["buzz_change_pct"] is None      # no yesterday: no made-up jump
    y = yahoo_rows({"finance": {"result": [{"quotes": [
        {"symbol": "ABC", "shortName": "Abc Inc", "regularMarketPrice": 2.5,
         "regularMarketChangePercent": 41.239, "regularMarketVolume": 900,
         "averageDailyVolume3Month": 300},
        {"symbol": "BAD"}]}]}})
    assert len(y) == 1 and y[0]["change_pct"] == 41.24 and y[0]["volume_x"] == 3.0
    assert y[0]["after_hours_pct"] is None
    assert yahoo_rows({}) == [] and yahoo_rows({"finance": {"result": []}}) == []
    g = gecko_rows({"coins": [{"item": {"symbol": "pengu", "name": "Pengu",
                                        "market_cap_rank": 90}}, {"item": {}}]})
    assert g == [{"symbol": "PENGU", "name": "Pengu", "rank": 90}]
    print("selftest OK")


if __name__ == "__main__":
    if "--selftest" in sys.argv:
        selftest()
        sys.exit(0)
    snap = collect()
    counts = {k: len(v) for k, v in snap.items() if isinstance(v, list)}
    print("Sources:", snap["sources"])
    print("Rows:", counts)
    if "--dry" in sys.argv:
        sys.exit(0)
    if not any(counts.values()):
        print("Every source is down; keeping the last published radar.")
        sys.exit(0)
    live_snapshot.publish(snap, BRANCH)
    print("Radar published.")

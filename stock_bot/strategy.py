"""The trading rules, in one place.

Both the live bot (stock_bot.py) and every backtest (backtest.py) call
these two functions, so what we test is exactly what trades. Rules use
the watchlist's keys: buy_below, buy_dip_pct, take_profit_pct,
stop_loss_pct, sell_above (0 or missing = off).
"""


def sell_reason(price, entry, rules):
    """Why to sell a position bought at `entry`, or None to keep it."""
    change = (price - entry) / entry * 100
    if rules.get("sell_above") and price >= rules["sell_above"]:
        return "sell_above", f"price {price:.2f} >= sell_above {rules['sell_above']}"
    if rules.get("take_profit_pct") and change >= rules["take_profit_pct"]:
        return "take_profit", (f"up {change:.1f}% "
                               f"(target {rules['take_profit_pct']}%)")
    if rules.get("stop_loss_pct") and change <= -rules["stop_loss_pct"]:
        return "stop_loss", (f"down {change:.1f}% "
                             f"(stop-loss {rules['stop_loss_pct']}%)")
    return None


def buy_reason(price, high20, rules):
    """Why to buy at `price`, given the recent 20-day high, or None."""
    if rules.get("buy_below") and price <= rules["buy_below"]:
        return "buy_below", f"price {price:.2f} <= buy_below {rules['buy_below']}"
    if rules.get("buy_dip_pct") and high20:
        dip = (high20 - price) / high20 * 100
        if dip >= rules["buy_dip_pct"]:
            return "dip", f"{dip:.1f}% under its 20-day high {high20:.2f}"
    return None


def average(closes, days):
    """Average of the last `days` daily closes, or None if there aren't
    that many (no history = no trend = no buy)."""
    if not closes or days <= 0 or len(closes) < days:
        return None
    return sum(closes[-days:]) / days


def trend_ok(price, closes, days):
    """Dip buys only in a healthy stock (NB2, 2026-12-08): the price must
    be above its `days`-day average. A 5-year replay on the robots' 21
    stocks: plain 12% dips lost $647 on 793 trades; with this check
    $261 on 313 trades (fewer trades, smaller loss, still no edge)."""
    avg = average(closes, days)
    if avg is None:
        return False, f"not enough history for a {days}-day average"
    if price <= avg:
        return False, f"below its {days}-day average {avg:.2f}: falling knife, skip"
    return True, f"above its {days}-day average {avg:.2f}"


def ride_buy_reason(price, closes, ride):
    """Ride the trend (NB2, 2026-12-08): buy when the price is more than
    buy_above_pct over its long average. The gap on both sides keeps it
    from buying and selling back and forth around the line all day."""
    days = int(ride.get("days", 200))
    avg = average(closes, days)
    above = float(ride.get("buy_above_pct", 1))
    if avg and price > avg * (1 + above / 100):
        return "trend_up", f"{(price / avg - 1) * 100:.1f}% over its {days}-day average {avg:.2f}"
    return None


def ride_sell_reason(price, closes, ride):
    """Sell when the price falls more than sell_below_pct under the long
    average. No history = keep (never sell on missing data)."""
    days = int(ride.get("days", 200))
    avg = average(closes, days)
    below = float(ride.get("sell_below_pct", 2))
    if avg and price < avg * (1 - below / 100):
        return "trend_down", f"{(1 - price / avg) * 100:.1f}% under its {days}-day average {avg:.2f}"
    return None


def rules_from(dip, take_profit, stop_loss):
    """Short form (dip/TP/SL %) to watchlist-style rules."""
    return {"buy_dip_pct": dip, "take_profit_pct": take_profit,
            "stop_loss_pct": stop_loss}

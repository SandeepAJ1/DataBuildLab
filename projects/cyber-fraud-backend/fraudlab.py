"""fraudlab: trace scam money through mule accounts, build mule features, rules, a model and a real-time check.
Plain Python + pandas + scikit-learn. All data is synthetic."""
import time
import numpy as np, pandas as pd

def inr(x):
    """Indian digit grouping: 1104261 -> ₹11,04,261"""
    x = int(round(float(x))); s_ = str(abs(x))
    if len(s_) > 3:
        head, tail = s_[:-3], s_[-3:]
        parts = []
        while len(head) > 2: parts.insert(0, head[-2:]); head = head[:-2]
        if head: parts.insert(0, head)
        s_ = ",".join(parts) + "," + tail
    return ("-" if x < 0 else "") + "₹" + s_


GONE_PREFIX = ("CASH", "OUTSIDE")           # money that left the network: cash, or an account outside these 4 banks


def load(base="data"):
    tx = pd.read_csv(f"{base}/transactions.csv", parse_dates=["ts"])
    acc = pd.read_csv(f"{base}/accounts.csv", parse_dates=["opened_on"])
    comp = pd.read_csv(f"{base}/complaints.csv", parse_dates=["fraud_start", "reported_at"])
    r = pd.read_csv(f"{base}/suspect_registry.csv", parse_dates=["added_on"])
    reg = dict(zip(r.account_id, r.added_on))      # account -> date it was confirmed as a mule
    return tx, acc, comp, reg


# ---------------------------------------------------------------- money trail (the 1930 / CFCFRMS idea)
def replay(tx, comp, report_delay_min=None, auto_holds=None, until=None):
    """Replay transactions in time order and follow each complaint's money ("taint").
    When money leaves an account, the complaint's money is assumed to leave first.
    A 1930 report puts a lien on that complaint's money wherever it sits at that moment (the rest stays usable).
    auto_holds {account: time} from a real-time model block every debit from that account."""
    seeds = {}
    for c in comp.itertuples():
        for tid in c.fraud_txn_ids.split(";"):
            seeds[tid] = c.complaint_id
    reports = []
    if report_delay_min is not None:
        for c in comp.itertuples():
            if getattr(c, "reported", 1) == 0: continue         # this victim never called 1930
            d = c.reported_at - c.fraud_start if report_delay_min == "actual" else pd.Timedelta(minutes=report_delay_min)
            reports.append((c.fraud_start + d, c.complaint_id))
    reports.sort()
    holds = dict(auto_holds or {})
    taint = {}            # account -> {complaint: rupees}
    gone = {}             # complaint -> rupees that left as cash / outside
    gone_by = {}          # complaint -> {cash, outside, spent}
    hop = {}              # account -> hops from the victim
    blocked = []          # debits stopped by a hold
    lien = {}             # account -> {complaint: rupees frozen after a 1930 report}
    sub = tx if until is None else tx[tx.ts <= until]
    ri = 0
    for t, tid, src, dst, amt in zip(sub.ts.values, sub.txn_id.values, sub.from_acct.values, sub.to_acct.values, sub.amount.values):
        while ri < len(reports) and reports[ri][0] <= t:
            rt, cid = reports[ri]; ri += 1
            for a, d in taint.items():                      # lien: freeze this complaint's money where it sits now
                if d.get(cid, 0) > 0:
                    lien.setdefault(a, {})[cid] = lien.get(a, {}).get(cid, 0) + d[cid]; d[cid] = 0
        if src in holds and holds[src] <= t:
            blocked.append((t, src, dst, amt)); continue
        if tid in seeds:
            cid = seeds[tid]; taint.setdefault(dst, {})[cid] = taint.get(dst, {}).get(cid, 0) + amt; hop.setdefault(dst, 1)
            continue
        d = taint.get(src)
        if not d: continue
        tot = sum(d.values())
        if tot <= 0: continue
        move = min(amt, tot); f = move / tot
        to_gone = dst.startswith(GONE_PREFIX)
        for cid in list(d):
            part = d[cid] * f; d[cid] -= part
            if to_gone or not (dst[:2] in ("AL", "BE", "GA", "DE") and dst[2:].isdigit()):
                gone[cid] = gone.get(cid, 0) + part
                k_ = "cash" if dst == "CASH" else "outside" if dst.startswith("OUTSIDE") else "spent"
                gone_by.setdefault(cid, {})[k_] = gone_by.get(cid, {}).get(k_, 0) + part
            else:
                taint.setdefault(dst, {})[cid] = taint.get(dst, {}).get(cid, 0) + part
                hop.setdefault(dst, hop.get(src, 0) + 1)
    while ri < len(reports):                      # reports after the last transaction
        rt, cid = reports[ri]; ri += 1
        for a, d in taint.items():
            if d.get(cid, 0) > 0:
                lien.setdefault(a, {})[cid] = lien.get(a, {}).get(cid, 0) + d[cid]; d[cid] = 0
    held = {}
    for a, d in lien.items():
        for cid, v in d.items(): held[cid] = held.get(cid, 0) + v
    for a, d in taint.items():                    # money stuck in an account the model put on hold
        if a in holds:
            for cid, v in d.items(): held[cid] = held.get(cid, 0) + v
    res = comp[["complaint_id", "loss"]].copy()
    res["held"] = res.complaint_id.map(held).fillna(0).round()
    res["gone"] = res.complaint_id.map(gone).fillna(0).round()
    for k_ in ("cash", "outside"):
        res["as_" + k_] = res.complaint_id.map(lambda c_: gone_by.get(c_, {}).get(k_, 0)).round()
    return res, holds, taint, hop, blocked, lien


def label_events(L, events, payers, sources, acct="from_acct", ts="ts", hours=24):
    """1 if the account is in `payers` and received money from `sources` in the `hours` before the event."""
    inflow = L[(L.dir == "in") & L.cp.isin(sources) & L.acct.isin(payers)][["acct", "ts"]].rename(columns={"acct": acct, "ts": "in_ts"})
    q = events[[acct, ts]].reset_index().sort_values(ts)
    m = pd.merge_asof(q, inflow.sort_values("in_ts"), left_on=ts, right_on="in_ts", by=acct, direction="backward")
    m["y"] = ((m[ts] - m.in_ts) <= pd.Timedelta(hours=hours)).astype(int)
    return m.set_index("index").y.reindex(events.index).fillna(0).astype(int)


def scorecard(truth, flag):
    tp = int(((flag == 1) & (truth == 1)).sum()); fp = int(((flag == 1) & (truth == 0)).sum()); fn = int(((flag == 0) & (truth == 1)).sum())
    return f"caught {tp} | false alarms {fp} | missed {fn} | precision {tp / max(1, tp + fp):.1%} | recall {tp / max(1, tp + fn):.1%}"


def labels_from_complaints(tx, comp, until):
    """Training labels the way a bank gets them: accounts that reported scam money actually reached (traced)."""
    c = comp[comp.reported_at <= until]
    _, _, _, hop, _, _ = replay(tx[tx.ts <= until], c)
    return set(hop)


def trail(tx, comp_row, at):
    """Where one complaint's money is at a moment in time: one row per account it reached."""
    one = comp_row.to_frame().T
    one["fraud_start"] = pd.to_datetime(one.fraud_start)
    _, _, taint, hop, _, _ = replay(tx[tx.ts <= at], one)
    cid = comp_row.complaint_id
    rows = [(a, hop.get(a, 0), round(d.get(cid, 0))) for a, d in taint.items() if cid in d]
    t = pd.DataFrame(rows, columns=["account", "hop", "still_there"]).sort_values(["hop", "account"])
    return t.reset_index(drop=True)


# ---------------------------------------------------------------- features (same code for batch and real time)
def legs(tx, acc):
    """Every transaction seen from each account's side: money in or money out."""
    ours = set(acc.account_id)
    o = tx[tx.from_acct.isin(ours)].rename(columns={"from_acct": "acct", "to_acct": "cp"}).assign(dir="out")
    i = tx[tx.to_acct.isin(ours)].rename(columns={"to_acct": "acct", "from_acct": "cp"}).assign(dir="in")
    L = pd.concat([o, i], ignore_index=True)[["acct", "ts", "dir", "cp", "amount", "txn_id"]]
    return L.sort_values(["acct", "ts"], kind="stable").reset_index(drop=True)


def features_at(L, acc, t, accounts=None, registry=None, start=pd.Timestamp("2026-11-01")):
    """Mule features for accounts active in the 24 hours before time t.
    registry: {account: date added}; only accounts already in the Suspect Registry at time t count."""
    w0 = t - pd.Timedelta(hours=24)
    W = L[(L.ts > w0) & (L.ts <= t)]
    if accounts is not None: W = W[W.acct.isin(accounts)]
    if W.empty: return pd.DataFrame()
    ins, outs = W[W.dir == "in"], W[W.dir == "out"]
    f = pd.DataFrame(index=pd.Index(W.acct.unique(), name="acct"))
    f["n_in"] = ins.groupby("acct").size(); f["amt_in"] = ins.groupby("acct").amount.sum()
    f["n_out"] = outs.groupby("acct").size(); f["amt_out"] = outs.groupby("acct").amount.sum()
    f["uniq_senders"] = ins.groupby("acct").cp.nunique()
    f = f.fillna(0)
    f["pass_through"] = np.where(f.amt_in > 0, (f.amt_out / f.amt_in.where(f.amt_in > 0)).clip(0, 3), 0)
    # minutes between money arriving and money leaving
    if len(outs) and len(ins):
        m = pd.merge_asof(outs.sort_values("ts")[["acct", "ts"]], ins.sort_values("ts")[["acct", "ts"]].rename(columns={"ts": "in_ts"}),
                          left_on="ts", right_on="in_ts", by="acct", direction="backward")
        m["mins"] = (m.ts - m.in_ts).dt.total_seconds() / 60
        f["fwd_minutes"] = m.groupby("acct").mins.median()
    f["fwd_minutes"] = f.get("fwd_minutes", pd.Series(dtype=float)).reindex(f.index).fillna(1440).clip(0, 1440)
    f["round100_share"] = ins.assign(r=(ins.amount % 100 == 0)).groupby("acct").r.mean().reindex(f.index).fillna(0)
    gone_out = outs[outs.cp.str.startswith(GONE_PREFIX)].groupby("acct").amount.sum()
    f["cash_out_share"] = (gone_out.reindex(f.index).fillna(0) / f.amt_out.where(f.amt_out > 0)).fillna(0)
    a = acc.set_index("account_id").reindex(f.index)
    f["age_days"] = (t.normalize() - a.opened_on).dt.days.fillna(0)
    prev = L[(L.ts <= w0) & L.acct.isin(f.index)].groupby("acct").ts.max()
    since = (w0 - prev).dt.total_seconds() / 86400
    base = a.days_since_last_activity + (w0 - start).total_seconds() / 86400
    f["dormant_days"] = since.reindex(f.index).fillna(base).clip(lower=0).round(1)
    h = L[(L.ts > t - pd.Timedelta(days=8)) & (L.ts <= w0) & (L.dir == "in") & L.acct.isin(f.index)]
    f["spike"] = (f.amt_in / (h.groupby("acct").amount.sum().reindex(f.index).fillna(0) / 7 + 500)).round(2)
    known = {a_ for a_, d in (registry or {}).items() if d <= t}
    f["known_mule_links"] = W[W.cp.isin(known)].groupby("acct").cp.nunique().reindex(f.index).fillna(0)
    return f.reset_index()


FEATURES = ["n_in", "amt_in", "n_out", "amt_out", "uniq_senders", "pass_through", "fwd_minutes", "round100_share",
            "cash_out_share", "age_days", "dormant_days", "spike", "known_mule_links"]


def daily_snapshots(L, acc, days, registry=None):
    parts = []
    for d in days:
        t = pd.Timestamp(d) + pd.Timedelta(hours=23, minutes=59, seconds=59)
        f = features_at(L, acc, t, registry=registry)
        if len(f): parts.append(f.assign(snapshot=t))
    return pd.concat(parts, ignore_index=True)


def rules(f):
    """Simple bank-style red flags. Any one rule flags the account."""
    r1 = (f.uniq_senders >= 3) & (f.pass_through >= 0.9) & (f.fwd_minutes <= 60)       # many in, fast out
    r2 = (f.dormant_days >= 180) & (f.amt_in >= 20000)                                  # sleeping account wakes up with big money
    r3 = (f.age_days <= 60) & (f.amt_in >= 20000) & (f.pass_through >= 0.8)              # brand-new account moving big money
    return (r1 | r2 | r3).astype(int)


# ---------------------------------------------------------------- feature store: the same features, fast, for one account
class FeatureStore:
    """Per-account history kept in arrays, so features for one payment take well under a millisecond.
    Same definitions as features_at(), checked by a test."""
    def __init__(self, L, acc, registry=None, start=pd.Timestamp("2026-11-01")):
        self.start = start
        self.reg = {a_: pd.Timestamp(d).value for a_, d in (registry or {}).items()}
        a = acc.set_index("account_id")
        self.opened = {k: v.value for k, v in a.opened_on.items()}
        self.dsla = a.days_since_last_activity.to_dict()
        self.h = {}
        for acct, g in L.groupby("acct", sort=False):
            self.h[acct] = (g.ts.values.astype("datetime64[ns]").astype("int64"), (g.dir.values == "in"), g.cp.values, g.amount.values.astype(float))

    def at(self, acct, t, pending=None):
        """Features for acct over the 24 hours up to t; pending = (counterparty, amount) of the payment being checked."""
        T = pd.Timestamp(t).value; D = 86400 * 10**9; w0 = T - D
        ts, isin, cp, amt = self.h.get(acct, (np.array([], "int64"), np.array([], bool), np.array([], object), np.array([], float)))
        i0, i1 = np.searchsorted(ts, w0, "right"), np.searchsorted(ts, T, "left" if pending is not None else "right")
        wts, win, wcp, wamt = ts[i0:i1], isin[i0:i1], cp[i0:i1], amt[i0:i1]
        if pending is not None:
            wts = np.append(wts, T); win = np.append(win, False); wcp = np.append(wcp, pending[0]); wamt = np.append(wamt, float(pending[1]))
        if len(wts) == 0: return None
        ia, oa = wamt[win], wamt[~win]
        amt_in, amt_out = ia.sum(), oa.sum()
        f = dict(n_in=float(win.sum()), amt_in=amt_in, n_out=float((~win).sum()), amt_out=amt_out,
                 uniq_senders=float(len(set(wcp[win]))))
        f["pass_through"] = float(np.clip(amt_out / amt_in, 0, 3)) if amt_in > 0 else 0.0
        its, ots = wts[win], wts[~win]
        if len(its) and len(ots):
            k = np.searchsorted(its, ots, "right") - 1
            mins = (ots[k >= 0] - its[k[k >= 0]]) / 6e10
            f["fwd_minutes"] = float(np.clip(np.median(mins), 0, 1440)) if len(mins) else 1440.0
        else:
            f["fwd_minutes"] = 1440.0
        f["round100_share"] = float(np.mean(ia % 100 == 0)) if len(ia) else 0.0
        gone = sum(x for c, x in zip(wcp[~win], oa) if str(c).startswith(GONE_PREFIX))
        f["cash_out_share"] = gone / amt_out if amt_out > 0 else 0.0
        f["age_days"] = float((pd.Timestamp(T).normalize().value - self.opened[acct]) // D)
        j = np.searchsorted(ts, w0, "right") - 1
        f["dormant_days"] = round(max(0.0, (w0 - ts[j]) / D if j >= 0 else self.dsla[acct] + (w0 - self.start.value) / D), 1)
        h0 = np.searchsorted(ts, T - 8 * D, "right")
        hist_in = amt[h0:i0][isin[h0:i0]].sum()
        f["spike"] = round(amt_in / (hist_in / 7 + 500), 2)
        f["known_mule_links"] = float(len({c for c in wcp if c in self.reg and self.reg[c] <= T}))
        return f


def payment_features(fs, pays):
    """Features at the moment of each payment (including that payment) for a table of payments."""
    rows = [fs.at(r.from_acct, r.ts, (r.to_acct, r.amount)) for r in pays.itertuples()]
    return pd.DataFrame(rows, index=pays.index)


# ---------------------------------------------------------------- real time: check each payment before it leaves
class RealTimeChecker:
    """Before a debit is executed, build the sender's last-24-hour features including this payment,
    score it, and hold the account if the score crosses the threshold."""
    def __init__(self, fs, model, threshold, review_min=0):
        self.fs, self.model, self.th, self.review = fs, model, threshold, pd.Timedelta(minutes=review_min)
        self.holds, self.alerts, self.log, self.ms = {}, {}, [], []

    def on_payment(self, txn_id, t, src, dst, amount):
        if src not in self.fs.opened: return "allow"          # not our customer
        if src in self.holds and self.holds[src] <= t: return "blocked"
        if src in self.alerts: return "allow"                  # already waiting for review
        t0 = time.perf_counter()
        f = self.fs.at(src, t, (dst, amount))
        p = float(self.model.predict_proba(pd.DataFrame([f])[FEATURES])[:, 1][0])
        self.ms.append((time.perf_counter() - t0) * 1000)
        if p >= self.th:
            self.alerts[src] = t
            self.holds[src] = t + self.review       # an analyst confirms the hold after the review time
            self.log.append(dict(ts=t, acct=src, txn_id=txn_id, amount=amount, score=round(p, 3)))
            return "hold" if self.review == pd.Timedelta(0) else "alert"
        return "allow"

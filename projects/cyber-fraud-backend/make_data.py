"""Make a synthetic payments dataset: 4 made-up banks, normal customers, and hidden mule rings.
Everything here is invented. No real person, account or bank."""
import numpy as np, pandas as pd, sys, os

OUT = sys.argv[1] if len(sys.argv) > 1 else "data"
os.makedirs(OUT + "/answers", exist_ok=True)
rng = np.random.default_rng(2026)
START = pd.Timestamp("2026-11-01"); DAYS = 30
BANKS = ["ALPHA", "BETA", "GAMMA", "DELTA"]; BANK_P = [0.4, 0.25, 0.2, 0.15]
N = 5000
TYPES = {"salaried": .30, "student": .14, "shop": .09, "gig": .10, "pensioner": .10, "business": .12, "treasurer": .02, "dormant": .03,
         "rent_split": .05, "family_pool": .02, "agent": .01, "new_salaried": .02, "trader": .04}

accts = []; rows = []
def new_id(bank, k): return f"{bank[:2]}{k:06d}"
k = 100000
def add_account(kind, opened, dormant_days, bank=None):
    global k
    k += int(rng.integers(1, 40))
    bank = bank or rng.choice(BANKS, p=BANK_P)
    a = dict(account_id=new_id(bank, k), bank=bank, opened_on=opened, days_since_last_activity=int(dormant_days), kind=kind,
             is_mule=0, ring=0, layer=0)
    accts.append(a); return a

for kind, p in TYPES.items():
    for _ in range(int(N * p)):
        new = kind == "new_salaried" or (kind not in ("dormant", "pensioner") and rng.random() < .08)   # plenty of honest new accounts
        opened = START - pd.Timedelta(days=int(rng.integers(5, 90)) if new else int(rng.integers(90, 3650)))
        dd = int(rng.integers(0, 6)) if kind != "dormant" else int(rng.integers(200, 2000))
        if kind == "pensioner": dd = int(rng.integers(0, 25))
        add_account(kind, opened, dd)

A = {a["account_id"]: a for a in accts}
by_kind = {}
for a in accts: by_kind.setdefault(a["kind"], []).append(a["account_id"])
normal_ids = [a["account_id"] for a in accts if a["kind"] != "dormant"]

HOUR_W = np.array([1, .5, .3, .2, .2, .4, 1, 2, 4, 6, 7, 7, 8, 7, 6, 6, 7, 8, 9, 9, 8, 6, 4, 2], float); HOUR_W /= HOUR_W.sum()
def ts(day=None, hour=None):
    d = int(rng.integers(0, DAYS)) if day is None else day
    h = int(rng.choice(24, p=HOUR_W)) if hour is None else hour
    return START + pd.Timedelta(days=d, hours=h, minutes=int(rng.integers(0, 60)), seconds=int(rng.integers(0, 60)))
def amt(median, sigma=0.7, lo=10, hi=500000, step=1):
    v = float(np.clip(rng.lognormal(np.log(median), sigma), lo, hi)); return int(max(step, round(v / step) * step))
def tx(t, src, dst, amount, channel=None):
    channel = channel or ("ATM" if dst == "CASH" else ("UPI" if amount <= 100000 else "IMPS"))
    rows.append((t, src, dst, int(amount), channel))
ext = lambda pre, n: f"{pre}-{int(rng.integers(1, n)):04d}"

# ---------------- normal behaviour ----------------
for a in accts:
    i = a["account_id"]; kind = a["kind"]
    if kind == "salaried":
        tx(ts(0, int(rng.integers(9, 13))), ext("EMPLOYER", 300), i, amt(45000, .5, 15000, 300000, 100))
        if rng.random() < .6:
            tx(ts(int(rng.integers(0, 5))), i, rng.choice(normal_ids), amt(14000, .4, 5000, 40000, 500))
        for _ in range(int(rng.integers(15, 40))): tx(ts(), i, ext("MERCHANT", 3000), amt(350, 1.0, 20, 15000))
        for _ in range(int(rng.integers(1, 6))): tx(ts(), i, rng.choice(normal_ids), amt(2000, .8, 100, 20000, 100))
        for _ in range(int(rng.integers(1, 4))): tx(ts(), i, "CASH", amt(3000, .6, 500, 20000, 500))
        for _ in range(int(rng.integers(2, 5))): tx(ts(), i, ext("BILLER", 60), amt(900, .6, 100, 6000))
    elif kind == "student":
        par = rng.choice(by_kind["salaried"])
        for _ in range(int(rng.integers(1, 3))):
            t = ts(); v = amt(6000, .6, 1000, 30000, 500); tx(t, par, i, v)
            if rng.random() < .3: tx(t + pd.Timedelta(minutes=int(rng.integers(20, 300))), i, ext("COLLEGE", 80), int(v * rng.uniform(.6, .95)))
        for _ in range(int(rng.integers(10, 30))): tx(ts(), i, ext("MERCHANT", 3000), amt(150, .9, 10, 3000))
        for _ in range(int(rng.integers(2, 9))): tx(ts(), i, rng.choice(by_kind["student"]), amt(200, .6, 20, 2000, 10))
        if rng.random() < .5: tx(ts(), i, "CASH", amt(1000, .5, 500, 5000, 500))
    elif kind == "shop":
        for _ in range(int(rng.integers(30, 110))): tx(ts(), rng.choice(normal_ids), i, amt(280, .9, 10, 5000))
        for _ in range(int(rng.integers(3, 8))): tx(ts(), i, ext("SUPPLIER", 500), amt(12000, .6, 2000, 80000, 100))
        for w in range(4): tx(ts(w * 7 + int(rng.integers(0, 7))), i, "CASH", amt(8000, .4, 2000, 20000, 500))
    elif kind == "gig":
        for _ in range(int(rng.integers(20, 55))): tx(ts(), ext("PLATFORM", 12), i, amt(500, .5, 80, 3000))
        for _ in range(int(rng.integers(10, 25))): tx(ts(), i, ext("MERCHANT", 3000), amt(250, .9, 20, 4000))
        for _ in range(int(rng.integers(1, 4))): tx(ts(), i, "CASH", amt(2000, .5, 500, 10000, 500))
    elif kind == "pensioner":
        tx(ts(0, int(rng.integers(9, 12))), ext("PENSION", 20), i, amt(22000, .4, 8000, 80000, 100))
        for _ in range(int(rng.integers(3, 10))): tx(ts(), i, ext("MERCHANT", 3000), amt(600, .8, 50, 8000))
        for _ in range(int(rng.integers(1, 3))): tx(ts(), i, "CASH", amt(4000, .5, 1000, 20000, 500))
    elif kind == "business":
        for _ in range(int(rng.integers(8, 30))): tx(ts(), ext("CLIENT", 800) if rng.random() < .6 else rng.choice(normal_ids), i, amt(15000, .9, 500, 400000))
        for _ in range(int(rng.integers(8, 25))): tx(ts(), i, ext("SUPPLIER", 500) if rng.random() < .7 else rng.choice(normal_ids), amt(11000, .9, 300, 300000))
        for _ in range(int(rng.integers(0, 3))): tx(ts(), i, "CASH", amt(10000, .5, 2000, 50000, 500))
    elif kind == "treasurer":
        flats = rng.choice(normal_ids, int(rng.integers(30, 90)), replace=False)
        for f in flats: tx(ts(int(rng.integers(0, 10))), f, i, amt(2500, .3, 1000, 6000, 100))
        for _ in range(int(rng.integers(3, 7))): tx(ts(int(rng.integers(8, 14))), i, ext("VENDOR", 200), amt(30000, .5, 5000, 120000, 100))
# honest look-alikes: people who also collect money and pass it on fast
pool = by_kind["salaried"] + by_kind["student"]
for i in by_kind["rent_split"]:          # flatmates send their share, one person pays the landlord
    for _ in range(int(rng.integers(15, 35))): tx(ts(), i, ext("MERCHANT", 3000), amt(300, .9, 20, 6000))
    tx(ts(0, int(rng.integers(9, 13))), ext("EMPLOYER", 300), i, amt(35000, .5, 12000, 150000, 100))
    for d in sorted(rng.choice(range(0, 6), int(rng.integers(1, 3)), replace=False)):
        t = ts(int(d), int(rng.integers(8, 22))); tot = 0
        for f_ in rng.choice(pool, int(rng.integers(2, 6)), replace=False):
            v = amt(5500, .3, 2000, 12000, 100); tot += v; t += pd.Timedelta(minutes=float(rng.uniform(1, 25))); tx(t, f_, i, v)
        tx(t + pd.Timedelta(minutes=float(rng.uniform(3, 45))), i, rng.choice(by_kind["pensioner"] + by_kind["salaried"]), int(tot * rng.uniform(1.0, 1.3)))
for i in by_kind["family_pool"]:         # family sends money for a hospital bill, paid within the hour
    tx(ts(0, int(rng.integers(9, 13))), ext("EMPLOYER", 300), i, amt(40000, .5, 12000, 150000, 100))
    for _ in range(int(rng.integers(10, 30))): tx(ts(), i, ext("MERCHANT", 3000), amt(400, .9, 20, 8000))
    t = ts(None, int(rng.integers(8, 21))); tot = 0
    for f_ in rng.choice(normal_ids, int(rng.integers(3, 9)), replace=False):
        v = amt(15000, .7, 2000, 100000, 1000); tot += v; t += pd.Timedelta(minutes=float(rng.uniform(2, 40))); tx(t, f_, i, v)
    tx(t + pd.Timedelta(minutes=float(rng.uniform(5, 90))), i, ext("HOSPITAL", 40), int(tot * rng.uniform(.9, 1.05)))
for i in by_kind["agent"]:               # a cash agent: many small credits, cash out the same day
    for d in range(DAYS):
        if rng.random() < .25: continue
        tot = 0
        for _ in range(int(rng.integers(5, 20))):
            v = amt(1200, .8, 100, 10000); tot += v; tx(ts(d, int(rng.integers(9, 19))), rng.choice(normal_ids), i, v)
        tx(START + pd.Timedelta(days=d, hours=int(rng.integers(19, 22)), minutes=int(rng.integers(0, 59))), i, "CASH", max(500, int(tot * rng.uniform(.8, 1.0)) // 500 * 500))
for i in by_kind["new_salaried"]:        # new job, new account: salary arrives, most of it goes to the old account
    t = ts(0, int(rng.integers(9, 13))); v = amt(38000, .4, 15000, 150000, 100)
    tx(t, ext("EMPLOYER", 300), i, v)
    tx(t + pd.Timedelta(minutes=float(rng.uniform(5, 120))), i, ext("SELF", 900) if rng.random() < .5 else rng.choice(by_kind["salaried"]), int(v * rng.uniform(.6, .95)))
    for _ in range(int(rng.integers(5, 20))): tx(ts(), i, ext("MERCHANT", 3000), amt(300, .9, 20, 5000))
for i in by_kind["trader"]:              # buys and sells: client pays, supplier is paid within the hour
    for _ in range(int(rng.integers(3, 10))):
        t = ts(None, int(rng.integers(9, 20))); tot = 0
        for _c in range(int(rng.integers(1, 5))):
            v = amt(60000, .8, 5000, 400000); tot += v; t += pd.Timedelta(minutes=float(rng.uniform(1, 30)))
            tx(t, ext("CLIENT", 800) if rng.random() < .5 else rng.choice(by_kind["business"] + by_kind["trader"]), i, v)
        for _s in range(int(rng.integers(1, 3))):
            tx(t + pd.Timedelta(minutes=float(rng.uniform(4, 60))), i, ext("SUPPLIER", 500) if rng.random() < .6 else rng.choice(by_kind["business"]), int(tot * rng.uniform(.4, .5)))
    for _ in range(int(rng.integers(5, 15))): tx(ts(), i, ext("MERCHANT", 3000), amt(500, .9, 20, 8000))
# a few dormant accounts wake up for a legit reason (refund, maturity, family money)
for i in rng.choice(by_kind["dormant"], 25, replace=False):
    t = ts(); v = amt(60000, .7, 10000, 400000, 100); tx(t, ext("REFUND", 50) if rng.random() < .5 else rng.choice(normal_ids), i, v)
    tx(t + pd.Timedelta(hours=float(rng.uniform(2, 120))), i, rng.choice(["CASH", ext("SUPPLIER", 500), rng.choice(normal_ids)]), int(v * rng.uniform(.3, .9)))

# ---------------- mule rings (hidden truth) ----------------
RINGS = {1: (2, 3), 2: (5, 3), 3: (9, 3), 4: (13, 3), 5: (16, 3), 6: (21, 3), 7: (24, 3), 8: (27, 1)}
victim_pool = list(rng.permutation(by_kind["salaried"] + by_kind["pensioner"] + by_kind["business"]))
cases = []
member = {}; ring_layers = {}
def make_mule(ring, layer, style, first_use):
    if style == "new":
        a = add_account("mule", first_use.normalize() - pd.Timedelta(days=int(rng.integers(3, 45))), 0)
        for _ in range(int(rng.integers(1, 4))):  # small credits so it looks used
            tx(first_use - pd.Timedelta(days=float(rng.uniform(.5, 3))), rng.choice(normal_ids), a["account_id"], int(rng.integers(1, 6)) * 100)
    elif style == "dormant":
        a = add_account("mule", START - pd.Timedelta(days=int(rng.integers(800, 3000))), int(rng.integers(200, 1500)))
    else:  # rented: an ordinary-looking account with normal activity
        a = add_account("mule", START - pd.Timedelta(days=int(rng.integers(200, 2500))), int(rng.integers(0, 6)))
        for _ in range(int(rng.integers(8, 25))): tx(ts(), a["account_id"], ext("MERCHANT", 3000), amt(250, .9, 20, 4000))
        for _ in range(int(rng.integers(1, 4))): tx(ts(), rng.choice(normal_ids), a["account_id"], amt(3000, .6, 500, 15000, 100))
    a.update(is_mule=1, ring=ring, layer=layer); return a["account_id"]

for r, (d0, ndays) in RINGS.items():
    t_first = START + pd.Timedelta(days=d0, hours=18)
    nL1, nL2, nL3 = (int(rng.integers(8, 13)), int(rng.integers(3, 5)), int(rng.integers(1, 3))) if r != 8 else (12, 4, 2)
    L1 = [make_mule(r, 1, rng.choice(["new", "dormant", "rented"], p=[.5, .25, .25]), t_first) for _ in range(nL1)]
    L2 = [make_mule(r, 2, rng.choice(["new", "dormant", "rented"], p=[.4, .3, .3]), t_first) for _ in range(nL2)]
    L3 = [make_mule(r, 3, rng.choice(["new", "rented"], p=[.6, .4]), t_first) for _ in range(nL3)]
    if r >= 3:   # networks reuse accounts: one layer-2 account from an older ring that was already caught
        old = [a_["account_id"] for a_ in accts if a_["is_mule"] and a_["ring"] <= r - 2 and a_["layer"] in (2, 3)]
        L2.append(str(rng.choice(old)))
    for l_, grp in ((1, L1), (2, L2), (3, L3)):
        for a_ in grp: member[(r, a_)] = l_
        ring_layers[(r, l_)] = list(grp)
    waves = [(d0 + j, int(rng.integers(18, 22))) for j in range(ndays)] if r != 8 else [(d0, 19)]
    for (wd, wh) in waves:
        nv = int(rng.integers(8, 25)) if r != 8 else 38
        w0 = START + pd.Timedelta(days=wd, hours=wh)
        for _ in range(nv):
            v = victim_pool.pop(); loss = amt(32000, .8, 3000, 250000, 1)
            t = w0 + pd.Timedelta(minutes=float(rng.uniform(0, 9 if r == 8 else 120)))
            parts = rng.integers(1, 4); first_tx = len(rows)
            for p_ in range(parts):
                tx(t + pd.Timedelta(minutes=p_ * float(rng.uniform(.3, 1.5))), v, rng.choice(L1), loss // parts if p_ < parts - 1 else loss - (loss // parts) * (parts - 1))
            fraud_keys = [(rows[q][0].floor('s'), rows[q][1], rows[q][2], rows[q][3]) for q in range(first_tx, len(rows))]
            u = rng.random()
            delay = (rng.uniform(5, 15) if u < .12 else rng.uniform(15, 60) if u < .35 else rng.uniform(60, 180) if u < .60
                     else rng.uniform(180, 720) if u < .85 else rng.uniform(720, 2880))
            cases.append(dict(victim=v, ring=r, fraud_start=t, loss=loss, reported_after_min=round(float(delay), 1), keys=fraud_keys,
                              reported=int(rng.random() < .75)))          # one in four victims never reports

# money flows through the layers: each mule forwards what it gets, after a short delay
tx_df = pd.DataFrame(rows, columns=["ts", "from_acct", "to_acct", "amount", "channel"])
lay = {a["account_id"]: (a["ring"], a["layer"]) for a in accts if a["is_mule"]}
VICT = set(c["victim"] for c in cases)
queue = [(row.ts, row.to_acct, row.amount, lay[row.to_acct][0]) for row in tx_df.itertuples() if row.to_acct in lay and lay[row.to_acct][1] == 1 and row.from_acct in VICT]
while queue:
    t, acc, v, r = queue.pop()
    l = member[(r, acc)]
    if l < 3:
        nxt = ring_layers[(r, l + 1)]
        slow = rng.random() < (.3 if l == 1 else .2)          # some mules wait before moving money
        delay = float(rng.lognormal(np.log((60 if slow else 7) if l == 1 else (90 if slow else 14)), .6))
        keep = rng.uniform(.93, .98) if l == 1 else rng.uniform(.96, .99)
        fwd = int(v * keep)
        splits = 2 if (rng.random() < .3 and fwd > 20000) else 1
        for s in range(splits):
            part = fwd // splits if s < splits - 1 else fwd - (fwd // splits) * (splits - 1)
            t2 = t + pd.Timedelta(minutes=delay + s * float(rng.uniform(.5, 2)))
            dst = str(rng.choice(nxt)); tx(t2, acc, dst, part); queue.append((t2, dst, part, r))
    else:
        t2 = t + pd.Timedelta(minutes=float(rng.lognormal(np.log(22), .6)))
        if rng.random() < .5:
            left = int(v * .99)
            while left >= 500:
                c = min(10000, (left // 500) * 500); tx(t2, acc, "CASH", c); left -= c; t2 += pd.Timedelta(minutes=float(rng.uniform(2, 5)))
        else:
            tx(t2, acc, ext("OUTSIDE", 30), int(v * .985))

# "zero washout": at day end each layer-1/2 mule empties what it kept (its cut) as cash or to an outside account
flow = pd.DataFrame(rows, columns=["ts", "from_acct", "to_acct", "amount", "channel"])
mm = sorted({a_ for (r_, a_), l_ in member.items() if l_ in (1, 2)})
fin = flow[flow.to_acct.isin(mm) & (flow.from_acct.isin(VICT) | flow.from_acct.isin(list(lay)))].assign(acct=lambda d: d.to_acct, s=lambda d: d.amount)
fout = flow[flow.from_acct.isin(mm) & flow.to_acct.isin(list(lay))].assign(acct=lambda d: d.from_acct, s=lambda d: -d.amount)
net = pd.concat([fin, fout]).assign(day=lambda d: d.ts.dt.normalize()).groupby(["acct", "day"]).s.sum()
for (acct_, day_), v in net.items():
    v = int(v)
    t2 = day_ + pd.Timedelta(hours=22, minutes=int(rng.integers(20, 95)))
    if v >= 500:
        if rng.random() < .7: tx(t2, acct_, "CASH", (v // 500) * 500)
        else: tx(t2, acct_, ext("OUTSIDE", 30), v)
tx_df = pd.DataFrame(rows, columns=["ts", "from_acct", "to_acct", "amount", "channel"]).sort_values("ts", kind="stable").reset_index(drop=True)
tx_df = tx_df[(tx_df.ts >= START) & (tx_df.ts < START + pd.Timedelta(days=DAYS))].copy()
tx_df["ts"] = tx_df.ts.dt.floor("s")
tx_df.insert(0, "txn_id", [f"T{n:07d}" for n in range(1, len(tx_df) + 1)])
acc_df = pd.DataFrame(accts)
acc_df["opened_on"] = pd.to_datetime(acc_df.opened_on).dt.date
acc_df = acc_df.sample(frac=1, random_state=7).reset_index(drop=True)

pub = acc_df[["account_id", "bank", "opened_on", "days_since_last_activity"]]
pub.to_csv(f"{OUT}/accounts.csv", index=False)
tx_df.to_csv(f"{OUT}/transactions.csv", index=False)
key2id = {(r.ts, r.from_acct, r.to_acct, r.amount): r.txn_id for r in tx_df.itertuples()}
for c in cases: c["fraud_txn_ids"] = ";".join(key2id[kk] for kk in c.pop("keys"))
cdf = pd.DataFrame(cases); cdf.insert(0, "complaint_id", [f"C{n:04d}" for n in range(1, len(cdf) + 1)])
cdf["reported_at"] = (cdf.fraud_start + pd.to_timedelta(cdf.reported_after_min, unit="min")).dt.floor("s")
cdf["fraud_start"] = cdf.fraud_start.dt.floor("s")
cdf[cdf.reported == 1][["complaint_id", "victim", "fraud_start", "loss", "reported_at", "fraud_txn_ids"]].to_csv(f"{OUT}/complaints.csv", index=False)
cdf.drop(columns=["keys"], errors="ignore").to_csv(f"{OUT}/answers/cases_truth.csv", index=False)
acc_df[["account_id", "kind", "is_mule", "ring", "layer"]].to_csv(f"{OUT}/answers/labels_truth.csv", index=False)
# the suspect registry: mule accounts of rings 1-7, each added 3 days after its ring ends (a time-aware list)
reg = acc_df[(acc_df.is_mule == 1) & (acc_df.ring <= 7)][["account_id", "ring"]].copy()
reg["added_on"] = reg.ring.map(lambda r_: (START + pd.Timedelta(days=RINGS[r_][0] + RINGS[r_][1] - 1 + 3)).date())
reg.sort_values(["added_on", "account_id"])[["account_id", "added_on"]].to_csv(f"{OUT}/suspect_registry.csv", index=False)
print("accounts", len(acc_df), "| transactions", len(tx_df), "| victims", len(cdf), "| complaints filed", int(cdf.reported.sum()), "| mules", int(acc_df.is_mule.sum()))

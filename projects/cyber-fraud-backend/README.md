# How scam money moves, and how the backend catches it

A hands-on data engineering + ML project from the **DataBuildLab** YouTube channel.

We build a small banking sandbox in Python, hide 8 scam rings in it, and then build the defence side the way the real system works:
trace a 1930 complaint across banks, measure the "golden hour", engineer mule-account features in pandas, try simple rules,
train two scikit-learn models with labels that come from complaints, and check payments in real time before the money leaves.

> **Synthetic data only.** Every account, bank and transaction here is made up by `make_data.py`.
> This is an educational demo of how detection and tracing work at system level, not a bank's live system.
> The four banks (ALPHA, BETA, GAMMA, DELTA) are fictional.

## Files

| File | What it is |
|---|---|
| `fraud_backend.ipynb` | Every step from the video, with the real outputs |
| `fraudlab.py` | The helpers the notebook uses: `load`, `replay`, `trail`, `legs`, `features_at`, `rules`, `FeatureStore`, `RealTimeChecker` |
| `make_data.py` | Recreates the whole dataset (seed 2026). `python make_data.py data` gives byte-identical CSVs |
| `data/accounts.csv` | 5,323 accounts in 4 banks |
| `data/transactions.csv` | 2,08,309 transactions in November 2026 |
| `data/complaints.csv` | 265 complaints filed (1 in 4 victims never reports) |
| `data/suspect_registry.csv` | 105 confirmed mule accounts, each with the date it was added |
| `data/answers/` | The truth a real bank would not have: every victim, and which accounts are mules. Used only to score the models |

## Run it

```bash
pip install -r requirements.txt jupyter
jupyter notebook fraud_backend.ipynb
```

Tested with Python 3.13, pandas 3.0.5, numpy 2.5.3 and scikit-learn 1.9.1. The whole notebook runs on a laptop.

## What you'll see (real outputs from the video)

- Ring 8: 38 victims lose ₹11,04,261 in under 9 minutes on 28 Nov 2026. By 9:30 PM, ₹4,51,500 is out as cash and ₹4,55,630 has left the banking network.
- Golden hour (everyone calls 1930 after the same delay): 15 min → 100% frozen, 1 hour → 59.8%, 2 hours → 22.5%.
- Rules on the test days: recall 49.9%, precision 57.5%.
- Logistic regression: PR-AUC 0.968, precision 88.2%, recall 92.1%. Gradient boosting: PR-AUC 0.996, 0 false alarms, recall 88.2%.
- Real-time check: median 2.26 ms per payment on a laptop (timings vary by machine).
- Rings 6–8 together: 1930 calls alone freeze 29.1%; real-time checks with a 30-minute review freeze 89.5%; both, 89.6%.

### Be careful with these numbers
The data is synthetic, so the patterns are cleaner than real life, and mules are far more common here (1 payment in 53) than in a real bank.
The replay also assumes every bank acts instantly on a hold. Treat the results as a demonstration of the method, not as what a bank would get.

## Three mistakes this project avoids
1. **Random train/test split.** Payments from the same scam ring land on both sides. We split by time: train on 1–20 Nov, test on 21–30 Nov.
2. **Training-serving skew.** The same `FeatureStore` code computes features for training and for real time, and a test checks it matches the pandas version.
3. **Judging a rare-event model by accuracy.** We use precision, recall and PR-AUC.

## If money leaves your account (India)
Call **1930** or report on **cybercrime.gov.in** as fast as you can. Report scam messages (even if you lost nothing) on **Chakshu** at sancharsaathi.gov.in.
Never install an app from a link in a message, never share an OTP, and never let anyone use your bank account for a commission.

Subscribe to **DataBuildLab** on YouTube for more hands-on data engineering and ML projects.

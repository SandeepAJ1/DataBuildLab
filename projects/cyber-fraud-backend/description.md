In my simulation of 4 banks, 38 people lose ₹11 lakh to an APK scam in under 9 minutes. Where does that money go, and how does the banking backend fight back? In this project I build the whole system in Python, pandas and scikit-learn: a sandbox with 2 lakh transactions and 8 hidden scam rings, then complaint tracing across banks, the 1930 "golden hour", mule-account features, rules, two ML models and a real-time payment check.

Everything runs on a laptop, and every number in the video is a real output from the code. The data is synthetic (made up), so treat the results as a demonstration of the method, not of what a real bank gets.

📂 All the data and code (free): https://github.com/SandeepAJ1/DataBuildLab/tree/main/projects/cyber-fraud-backend

⏱️ Chapters
0:00 38 people, 9 minutes, ₹11 lakh: where did it go?
1:34 How the scam works, as a system
3:28 The backend that fights back: 1930, CFCFRMS, Suspect Registry
5:31 Our sandbox: 4 banks, 2 lakh transactions, 8 hidden scam rings
7:12 Follow the money: tracing one complaint across banks
8:49 The golden hour, measured
10:17 Mule fingerprints: feature engineering in pandas
12:28 Rules first: what simple red flags catch and miss
13:45 Machine learning: labels, time split, models, rare events
16:13 Real time: checking a payment before it leaves
17:57 Putting it together: 1930 plus real-time checks
19:11 What you should do, 3 mistakes, recap

🛡️ If money leaves your account (India): call 1930 or report on https://cybercrime.gov.in immediately. Report scam calls and messages on Chakshu: https://sancharsaathi.gov.in
Never install an app from a link in a message, never share an OTP, and never let anyone use your bank account for a commission.

What you'll learn
• How scam money moves through layers of mule accounts in minutes
• How a 1930 complaint becomes a hold that follows the money across banks
• Feature engineering at payment time in pandas (pass-through, forward time, account age, spike)
• Why rules alone catch about half, and freeze honest people too
• Labels from complaints, a time-based train/test split, PR-AUC, rare-event maths
• Training-serving skew, and checking a payment in about 2 milliseconds

▶️ Watch next: PySpark Full Course: https://youtu.be/rBr7OvHlUmI
▶️ Databricks Full Course: https://youtu.be/iG7rLuMk-bs

Sources for the real-world facts
• Losses in 2025 (₹22,495 crore, 28.15 lakh cases): https://theprint.in/india/cybercrime-saw-24-spike-in-2025-indians-lost-rs-22495-crore-mainly-in-investment-scams/2859930
• CFCFRMS, Suspect Registry figures (PIB, 28 Jul 2026): https://pib.gov.in/PressReleasePage.aspx?PRID=2290377
• RBI directions on suspected mule accounts (27 Nov 2026): https://rbi.org.in/Scripts/BS_PressReleaseDisplay.aspx?prid=64062
• MuleHunter.AI: https://www.business-standard.com/amp/finance/news/what-is-mulehunter-ai-rbi-s-latest-tool-against-financial-fraud-explained-124120600865_1.html
• APK scam flow (PhonePe): https://www.phonepe.com/blog/trust-and-safety/how-to-stay-safe-from-downloading-fake-apps-via-apk-scams/
• Mule patterns seen by banks: https://www.business-standard.com/amp/economy/news/commercial-banks-step-up-account-control-to-counter-mule-fraud-in-india-124071400342_1.html
• Chakshu (Sanchar Saathi): https://sancharsaathi.gov.in

This video uses an AI voice cloned from my own voice. The banks, accounts and people in the demo are fictional.

💬 What's the most convincing scam message you or your family has received? Please leave out any personal details.

If you're finding these practical data engineering projects useful, subscribe to DataBuildLab for more hands-on builds.

#DataEngineering #MachineLearning #FraudDetection #Python #Pandas #CyberSecurity #MuleAccount

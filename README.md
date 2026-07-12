# RedFlag — Fraud Detection Engine

**PayFast Fraud Investigation**  
*The Unlox Academy | DA/DS Track – Minor Project*

A pure SQL-based fraud detection system built to identify 12 real-world fraud patterns in 200,000 synthetic transactions from a fictional Indian payment aggregator.

> "Build a fraud detection engine using pure SQL. No ML. No Python. No excuses."

---

## 📌 Project Overview

RedFlag is an industry-grade minor project designed to simulate the day-to-day work of a **fraud analyst** at companies like Razorpay, PhonePay, Cred, Slice, or Jupiter.

Instead of building machine learning models, this project focuses on writing **targeted SQL queries** that catch fraud patterns — exactly what most fintech fraud teams do in production.

The goal: Detect 12 distinct fraud patterns using only SQL.

---

## 🛠 Tech Stack

- **Language**: SQL (MySQL 8.0+)
- **Tools**: MySQL Workbench / DBeaver / CLI
- **Techniques**: CTEs, Window Functions (`LAG`, `ROW_NUMBER`), Correlated Subqueries, `TIMESTAMPDIFF`, `CASE WHEN`

## 📊 Dataset

- **Source**: `redflag_transactions.sql` (200,000 synthetic transactions)
- **Period**: 1st January 2024 – 30th June 2024
- **Table**: `transactions` (single denormalized table)
- **Columns**: `txn_id`, `user_id`, `merchant_id`, `amount`, `txn_time`, `status`, `payment_mode`, `city`, `txn_type`

---

## 🚀 How to Use

### 1. Import the Dataset
Follow the instructions in the original project brief (increase MySQL Workbench timeout to 600).

### 2. Run the Queries
Open `redflag_fraud_detection.sql` in your MySQL client (Workbench, DBeaver, or CLI) and execute the script.

### 3. Review Results
Each query returns flagged users or merchants. Compare the number of results with the expected counts mentioned in the comments.

---

## 📁 Repository Structure

```
redflag-fraud-detection/
├── README.md
├── redflag_fraud_detection.sql
├── redflag_transactions.sql
└── screenshots/
    ├── ss1.png
    ├── ss2.png
    ├── ss3.png
    ├── ss4.png
    ├── ss5.png
    ├── ss6.png
    ├── ss7.png
    ├── ss8.png
    ├── ss9.png
    ├── ss10.png
    ├── ss11_1.png
    ├── ss11_2.png
    ├── ss12_1.png
    └── ss12_2.png
```

## 📸 Screenshots

All query result screenshots are stored in the `screenshots/` folder.

### Image Gallery

#### P1 - Velocity Fraud
![P1](screenshots/ss1.png)

#### P2 - Round-Amount Clustering
![P2](screenshots/ss2.png)

#### P3 - Card Testing
![P3](screenshots/ss3.png)

#### P4 - Failed-Then-Succeeded
![P4](screenshots/ss4.png)

#### P5 - Odd-Hour Concentration
![P5](screenshots/ss5.png)

#### P6 - Mule Accounts
![P6](screenshots/ss6.png)

#### P7 - Refund Abuse
![P7](screenshots/ss7.png)

#### P8 - Merchant Collusion
![P8](screenshots/ss8.png)

#### P9 - Just-Under-Threshold
![P9](screenshots/ss9.png)

#### P10 - Dormant-Then-Active
![P10](screenshots/ss10.png)

#### P11 - Velocity Spike
![P11 Part 1](screenshots/ss11_1.png)
![P11 Part 2](screenshots/ss11_2.png)

#### P12 - Geographic Impossibility
![P12 Part 1](screenshots/ss12_1.png)
![P12 Part 2](screenshots/ss12_2.png)

---

## 🔍 The 12 Fraud Patterns

### Tier 1 (Basic Aggregates)
| # | Pattern | Description | Expected Suspects |
|---|---------|-------------|-------------------|
| P1 | Velocity Fraud | 30+ transactions in a single day | ~45–55 |
| P2 | Round-Amount Clustering | 15+ transactions with round amounts | 25 |
| P3 | Card Testing | 30+ micro-transactions (< ₹10) in one day | 20 |
| P4 | Failed-Then-Succeeded | 20+ failed → success pairs within 2 mins | 25 |
| P5 | Odd-Hour Concentration | 80%+ activity between 2–4 AM | 20 |

### Tier 2 (Subqueries & Joins)
| # | Pattern | Description | Expected Suspects |
|---|---------|-------------|-------------------|
| P6 | Mule Accounts | CREDIT → DEBIT (70%+) within 30 mins (5+ times) | 30 |
| P7 | Refund Abuse | Refund ratio > 40% with 20+ transactions | 24–25 |
| P8 | Merchant Collusion | Top 5 users > 60% of merchant volume | 15 merchants |
| P9 | Just-Under-Threshold | 10+ transactions at exactly ₹9,999 | 20 |
| P10 | Dormant-Then-Active | 90+ day gap followed by 15+ transactions | 25–27 |

### Tier 3 (Window Functions)
| # | Pattern | Description | Expected Suspects |
|---|---------|-------------|-------------------|
| P11 | Velocity Spike | Peak monthly txns ≥ 5× average | 72 |
| P12 | Geographic Impossibility | Different cities within 60 minutes | 15 |

---

## 📁 Project Files

| File | Description |
|------|-------------|
| `redflag_fraud_detection.sql` | Main file containing all 12 fraud detection queries with detailed comments |
| `README.md` | This file |

---

## 🧠 Skills Demonstrated

- SQL Query Optimization
- Window Functions & CTEs
- Fraud Pattern Detection
- Data Analysis & Aggregation
- Correlated Subqueries
- Time-based Analysis (`TIMESTAMPDIFF`, `LAG`)
- Professional Documentation

## ✅ Key Highlights

- **100% Pure SQL** — No Python, no ML, no external tools
- **Human-readable comments** — Every query explains *what* we're looking for and *how* we catch it
- **Advanced techniques** — Uses CTEs, window functions (`LAG`, `ROW_NUMBER`), correlated subqueries, and `TIMESTAMPDIFF`
- **Interview-ready** — Clean formatting and documentation that stands out in portfolios

---

## 💡 Notes & Tips

- Some patterns have both **simplified** and **advanced** versions. The advanced versions (P4, P6, P10) are implemented here for full marks.
- Results may vary slightly due to the synthetic nature of the data.
- Always review flagged accounts manually before taking action — false positives are normal in fraud detection.
- This project demonstrates real skills used daily by fraud teams at Indian fintech companies.

---

## 🏆 Why This Project Matters

Most freshers submit calculator apps or weather apps.  
This project shows you can apply SQL to **real business problems** — something hiring managers at Razorpay, PhonePe, Cred, and Slice actually care about.

---

*Last updated: 12 July 2026*

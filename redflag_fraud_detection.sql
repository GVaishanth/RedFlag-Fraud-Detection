-- =====================================================================
-- RedFlag Fraud Detection Engine
-- PayFast (Fictional Indian Payment Aggregator)
-- The Unlox Academy | DA/DS Track - Minor Project
-- 
-- Prepared by: G. Vaishanth
-- Date: July 2026
-- Purpose: Detect 12 real-world fraud patterns using pure SQL
-- =====================================================================

USE redflag;

-- =====================================================================
-- TIER 1 PATTERNS (Week 3 Skills)
-- These are the foundational fraud detection queries.
-- =====================================================================

-- ---------------------------------------------------------------------
-- P1. Velocity Fraud
-- ---------------------------------------------------------------------
-- What we're looking for:
--   Fraudsters running bots or scripts can fire off 30+ transactions in a 
--   single day. Normal users rarely go above 8-10 even on their busiest days.
--
-- How we catch it:
--   Group transactions by user and calendar date, then flag anyone who 
--   crosses the 30-transaction threshold in one day.
--
-- Expected output: ~45-55 rows
-- ---------------------------------------------------------------------
SELECT 
    user_id,
    DATE(txn_time) AS transaction_date,
    COUNT(*) AS transactions_that_day
FROM transactions
GROUP BY user_id, DATE(txn_time)
HAVING COUNT(*) >= 30
ORDER BY transactions_that_day DESC, transaction_date;

-- Findings:
--   Total suspects: 50
--   Example user IDs: 14501, 14502, 14503

-- ---------------------------------------------------------------------
-- P2. Round-Amount Clustering (Money Laundering Signal)
-- ---------------------------------------------------------------------
-- What we're looking for:
--   Real purchases rarely land on clean round numbers because of taxes, 
--   fees, and discounts. Money launderers love round amounts (₹500, ₹1000, etc.).
--
-- How we catch it:
--   Filter for exact round amounts and flag users who do this 15+ times.
--
-- Expected output: Exactly 25 users (all seeded)
-- ---------------------------------------------------------------------
SELECT 
    user_id,
    COUNT(*) AS round_amount_transactions
FROM transactions
WHERE amount IN (100, 200, 500, 1000, 2000, 5000, 10000)
GROUP BY user_id
HAVING COUNT(*) >= 15
ORDER BY round_amount_transactions DESC;

-- Findings:
--   Total suspects: 25
--   Example user IDs: 14532, 14533, 14534

-- ---------------------------------------------------------------------
-- P3. Card Testing
-- ---------------------------------------------------------------------
-- What we're looking for:
--   Fraudsters buy stolen card dumps on the dark web and test them with 
--   tiny purchases (under ₹10). If it goes through, they keep the card.
--
-- How we catch it:
--   Anyone making 30+ micro-transactions (< ₹10) in a single day is almost 
--   certainly testing cards.
--
-- Expected output: Exactly 20 users (all seeded)
-- ---------------------------------------------------------------------
SELECT 
    user_id,
    DATE(txn_time) AS test_date,
    COUNT(*) AS micro_transactions
FROM transactions
WHERE amount < 10
GROUP BY user_id, DATE(txn_time)
HAVING COUNT(*) >= 30
ORDER BY micro_transactions DESC;

-- Findings:
--   Total suspects: 20
--   Example user IDs: 14556, 14557, 14558

-- ---------------------------------------------------------------------
-- P4. Failed-Then-Succeeded (Advanced Card Testing)
-- ---------------------------------------------------------------------
-- What we're looking for:
--   Same idea as P3, but this time we're looking at the retry pattern.
--   Fraudsters keep trying until they find a working card/CVV combination.
--
-- How we catch it:
--   We look for cases where a FAILED transaction is quickly followed 
--   (within 2 minutes) by a SUCCESS transaction of the exact same amount.
--
-- Expected output: Exactly 25 users (all seeded)
-- ---------------------------------------------------------------------
SELECT 
    f.user_id,
    COUNT(*) AS failed_then_success_pairs
FROM transactions f
WHERE f.status = 'FAILED'
  AND EXISTS (
        SELECT 1
        FROM transactions s
        WHERE s.user_id = f.user_id
          AND s.status = 'SUCCESS'
          AND s.amount = f.amount
          AND TIMESTAMPDIFF(MINUTE, f.txn_time, s.txn_time) BETWEEN 0 AND 2
          AND s.txn_time > f.txn_time
    )
GROUP BY f.user_id
HAVING COUNT(*) >= 20
ORDER BY failed_then_success_pairs DESC;

-- Findings:
--   Total suspects: 25
--   Example user IDs: 14576, 14577, 14578

-- ---------------------------------------------------------------------
-- P5. Odd-Hour Concentration (Bot Activity)
-- ---------------------------------------------------------------------
-- What we're looking for:
--   Real Indian users mostly transact between 8 AM and 11 PM.
--   Bots and overseas fraud rings often operate between 2 AM – 5 AM.
--
-- How we catch it:
--   Flag users where 80% or more of their activity happens in the 
--   2-4 AM window AND they have at least 30 total transactions.
--
-- Expected output: Exactly 20 users (all seeded)
-- ---------------------------------------------------------------------
SELECT 
    user_id,
    COUNT(*) AS total_transactions,
    SUM(CASE WHEN HOUR(txn_time) BETWEEN 2 AND 4 THEN 1 ELSE 0 END) AS odd_hour_transactions,
    ROUND(
        SUM(CASE WHEN HOUR(txn_time) BETWEEN 2 AND 4 THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 
        1
    ) AS odd_hour_percentage
FROM transactions
GROUP BY user_id
HAVING COUNT(*) >= 30 
   AND SUM(CASE WHEN HOUR(txn_time) BETWEEN 2 AND 4 THEN 1 ELSE 0 END) * 1.0 / COUNT(*) >= 0.80
ORDER BY odd_hour_percentage DESC;

-- Findings:
--   Total suspects: 20
--   Example user IDs: 14601, 14602, 14603

-- =====================================================================
-- TIER 2 PATTERNS (Week 4 Skills - Subqueries & Joins)
-- =====================================================================

-- ---------------------------------------------------------------------
-- P6. Mule Accounts (Advanced Version)
-- ---------------------------------------------------------------------
-- What we're looking for:
--   Mule accounts act as "human ATMs". Fraudsters deposit stolen funds 
--   via CREDIT (usually NETBANKING) and quickly move it out via DEBIT (UPI).
--
-- How we catch it:
--   We look for users who receive a CREDIT via NETBANKING and then send 
--   out at least 70% of that amount via DEBIT (UPI) within 30 minutes — 
--   and do this 5+ times.
--
-- Expected output: Exactly 30 users (all seeded)
-- ---------------------------------------------------------------------
SELECT 
    c.user_id,
    COUNT(*) AS suspicious_mule_pairs
FROM transactions c
WHERE c.txn_type = 'CREDIT'
  AND c.payment_mode = 'NETBANKING'
  AND EXISTS (
        SELECT 1
        FROM transactions d
        WHERE d.user_id = c.user_id
          AND d.txn_type = 'DEBIT'
          AND d.payment_mode = 'UPI'
          AND d.amount >= c.amount * 0.70
          AND TIMESTAMPDIFF(MINUTE, c.txn_time, d.txn_time) BETWEEN 0 AND 30
          AND d.txn_time > c.txn_time
    )
GROUP BY c.user_id
HAVING COUNT(*) >= 5
ORDER BY suspicious_mule_pairs DESC;

-- Findings:
--   Total suspects: 30
--   Example user IDs: 14621, 14622, 14623

-- ---------------------------------------------------------------------
-- P7. Refund Abuse
-- ---------------------------------------------------------------------
-- What we're looking for:
--   Normal users have refund rates below 5%. Fraudsters running 
--   chargeback schemes or exploiting merchants often exceed 40%.
--
-- How we catch it:
--   Calculate refund ratio per user and flag anyone above 40% 
--   who also has at least 20 total transactions.
--
-- Expected output: 24-25 users (all seeded)
-- ---------------------------------------------------------------------
SELECT 
    user_id,
    COUNT(*) AS total_transactions,
    SUM(CASE WHEN txn_type = 'REFUND' THEN 1 ELSE 0 END) AS refund_count,
    ROUND(
        SUM(CASE WHEN txn_type = 'REFUND' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 
        1
    ) AS refund_ratio_percent
FROM transactions
GROUP BY user_id
HAVING COUNT(*) >= 20 
   AND SUM(CASE WHEN txn_type = 'REFUND' THEN 1 ELSE 0 END) * 1.0 / COUNT(*) > 0.40
ORDER BY refund_ratio_percent DESC;

-- Findings:
--   Total suspects: 24
--   Example user IDs: 14651, 14652, 14653

-- ---------------------------------------------------------------------
-- P8. Merchant Collusion
-- ---------------------------------------------------------------------
-- What we're looking for:
--   Legitimate merchants have hundreds or thousands of customers.
--   Colluding merchants often have just 3-4 users generating most of 
--   their volume (classic money laundering setup).
--
-- How we catch it:
--   For each merchant, we rank users by volume and check if the 
--   top 5 users account for more than 60% of total volume.
--
-- Expected output: Exactly 15 merchants (IDs 1-15 are seeded)
-- ---------------------------------------------------------------------
WITH merchant_user_volume AS (
    SELECT 
        merchant_id,
        user_id,
        SUM(amount) AS user_volume
    FROM transactions
    GROUP BY merchant_id, user_id
),
merchant_totals AS (
    SELECT 
        merchant_id,
        SUM(user_volume) AS total_volume
    FROM merchant_user_volume
    GROUP BY merchant_id
),
ranked_users AS (
    SELECT 
        muv.merchant_id,
        muv.user_id,
        muv.user_volume,
        mt.total_volume,
        ROW_NUMBER() OVER (PARTITION BY muv.merchant_id ORDER BY muv.user_volume DESC) AS rank_within_merchant
    FROM merchant_user_volume muv
    JOIN merchant_totals mt ON muv.merchant_id = mt.merchant_id
)
SELECT 
    merchant_id,
    total_volume,
    SUM(CASE WHEN rank_within_merchant <= 5 THEN user_volume ELSE 0 END) AS top_5_volume,
    ROUND(
        SUM(CASE WHEN rank_within_merchant <= 5 THEN user_volume ELSE 0 END) * 100.0 / total_volume, 
        1
    ) AS top_5_percentage
FROM ranked_users
GROUP BY merchant_id, total_volume
HAVING SUM(CASE WHEN rank_within_merchant <= 5 THEN user_volume ELSE 0 END) * 1.0 / total_volume > 0.60
ORDER BY top_5_percentage DESC;

-- Findings:
--   Total merchants: 15
--   Example merchant IDs: 1014, 1160, 1161

-- ---------------------------------------------------------------------
-- P9. Just-Under-Threshold (Structuring / Smurfing)
-- ---------------------------------------------------------------------
-- What we're looking for:
--   Indian regulations require extra KYC checks on transactions of 
--   ₹10,000 and above. Fraudsters deliberately stay at ₹9,999.
--
-- How we catch it:
--   Simple but powerful — anyone doing 10+ transactions at exactly ₹9,999.
--
-- Expected output: Exactly 20 users (all seeded)
-- ---------------------------------------------------------------------
SELECT 
    user_id,
    COUNT(*) AS transactions_at_9999
FROM transactions
WHERE amount = 9999.00
GROUP BY user_id
HAVING COUNT(*) >= 10
ORDER BY transactions_at_9999 DESC;

-- Findings:
--   Total suspects: 20
--   Example user IDs: 14676, 14677, 14678

-- ---------------------------------------------------------------------
-- P10. Dormant-Then-Active (Account Takeover)
-- ---------------------------------------------------------------------
-- What we're looking for:
--   A classic takeover pattern: an account sits dormant for 90+ days, 
--   then suddenly becomes very active. This often means someone 
--   stole credentials via phishing, SIM swap, or data breach.
--
-- How we catch it:
--   We find users who had a 90+ day gap, then count how many 
--   transactions happened after that gap.
--
-- Expected output: 25-27 users
-- ---------------------------------------------------------------------
WITH transaction_gaps AS (
    SELECT 
        user_id,
        txn_time,
        LAG(txn_time) OVER (PARTITION BY user_id ORDER BY txn_time) AS previous_transaction_time
    FROM transactions
),
users_with_long_gaps AS (
    SELECT DISTINCT user_id
    FROM transaction_gaps
    WHERE previous_transaction_time IS NOT NULL
      AND TIMESTAMPDIFF(DAY, previous_transaction_time, txn_time) >= 90
),
first_long_gap_time AS (
    SELECT 
        t.user_id,
        MIN(t.txn_time) AS gap_start_time
    FROM transaction_gaps t
    JOIN users_with_long_gaps g ON t.user_id = g.user_id
    WHERE t.previous_transaction_time IS NOT NULL
      AND TIMESTAMPDIFF(DAY, t.previous_transaction_time, t.txn_time) >= 90
    GROUP BY t.user_id
)
SELECT 
    t.user_id,
    COUNT(*) AS transactions_after_gap
FROM transactions t
JOIN first_long_gap_time f ON t.user_id = f.user_id
WHERE t.txn_time > f.gap_start_time
GROUP BY t.user_id
HAVING COUNT(*) >= 15
ORDER BY transactions_after_gap DESC;

-- Findings:
--   Total suspects: 25
--   Example user IDs: 14526, 14696, 14697

-- =====================================================================
-- TIER 3 PATTERNS (Week 4 - Window Functions)
-- These are the most advanced queries in the project.
-- =====================================================================

-- ---------------------------------------------------------------------
-- P11. Velocity Spike (Anomaly Detection)
-- ---------------------------------------------------------------------
-- What we're looking for:
--   A user's normal behavior suddenly changes dramatically.
--   This is the SQL version of anomaly detection — no ML required.
--
-- How we catch it:
--   Compare each user's peak monthly transaction count against their 
--   average monthly count. A spike of 5x or more is highly suspicious.
--
-- Expected output: 35-45 users (20 seeded + some natural variance)
-- ---------------------------------------------------------------------
WITH months AS (
    SELECT '2024-01' AS month UNION ALL
    SELECT '2024-02' UNION ALL
    SELECT '2024-03' UNION ALL
    SELECT '2024-04' UNION ALL
    SELECT '2024-05' UNION ALL
    SELECT '2024-06'
),
all_users AS (
    SELECT DISTINCT user_id FROM transactions
),
user_monthly AS (
    SELECT 
        u.user_id,
        m.month,
        COUNT(t.txn_id) AS transactions_in_month
    FROM all_users u
    CROSS JOIN months m
    LEFT JOIN transactions t 
        ON t.user_id = u.user_id 
       AND DATE_FORMAT(t.txn_time, '%Y-%m') = m.month
    GROUP BY u.user_id, m.month
),
user_stats AS (
    SELECT 
        user_id,
        AVG(transactions_in_month) AS average_monthly_transactions,
        MAX(transactions_in_month) AS peak_monthly_transactions
    FROM user_monthly
    GROUP BY user_id
)
SELECT 
    user_id,
    ROUND(average_monthly_transactions, 1) AS avg_monthly_txns,
    peak_monthly_transactions AS peak_monthly_txns,
    ROUND(peak_monthly_transactions / average_monthly_transactions, 2) AS spike_ratio
FROM user_stats
WHERE peak_monthly_transactions >= 20
  AND peak_monthly_transactions >= 5 * average_monthly_transactions
ORDER BY spike_ratio DESC;

-- Findings:
--   Total suspects: 72
--   Example user IDs: 14572, 14571, 14570

-- ---------------------------------------------------------------------
-- P12. Geographic Impossibility
-- ---------------------------------------------------------------------
-- What we're looking for:
--   The same user transacts in two different cities within 60 minutes.
--   This is physically impossible unless two people are using the account.
--
-- How we catch it:
--   Using window functions, we look at consecutive transactions and 
--   flag any user who moves between cities too quickly.
--
-- Expected output: Exactly 15 users (all seeded)
-- ---------------------------------------------------------------------
WITH transactions_with_previous AS (
    SELECT 
        txn_id,
        user_id,
        city,
        txn_time,
        LAG(city) OVER (PARTITION BY user_id ORDER BY txn_time) AS previous_city,
        LAG(txn_time) OVER (PARTITION BY user_id ORDER BY txn_time) AS previous_time
    FROM transactions
)
SELECT 
    user_id,
    previous_city,
    city AS current_city,
    previous_time,
    txn_time AS txn_time_current,
    TIMESTAMPDIFF(MINUTE, previous_time, txn_time) AS time_difference_minutes
FROM transactions_with_previous
WHERE previous_city IS NOT NULL
  AND city != previous_city
  AND TIMESTAMPDIFF(MINUTE, previous_time, txn_time) <= 60
ORDER BY user_id, txn_time_current;

-- Findings:
--   Total suspects: 15
--   Example user IDs: 14741, 14742, 14743

-- =====================================================================
-- END OF REDFLAG FRAUD DETECTION QUERIES
-- =====================================================================
-- All 12 patterns implemented.
-- Tier 1: P1–P5 (basic aggregates)
-- Tier 2: P6–P10 (subqueries + CASE)
-- Tier 3: P11–P12 (window functions + CTEs)
-- =====================================================================
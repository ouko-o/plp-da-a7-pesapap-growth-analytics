-- Query: validation
-- Business question: How many transactions predate the associated user's signup, and what share of all transactions are affected?
SELECT
    COUNT(*) AS total_transactions,
    SUM(CASE WHEN t.txn_date < u.signup_date THEN 1 ELSE 0 END) AS pre_signup_transactions,
    ROUND(
        100.0 * SUM(CASE WHEN t.txn_date < u.signup_date THEN 1 ELSE 0 END)
        / NULLIF(COUNT(*), 0),
        2
    ) AS pre_signup_pct,
    MIN(u.signup_date) AS first_signup_date,
    MAX(u.signup_date) AS last_signup_date,
    MIN(t.txn_date) AS first_transaction_date,
    MAX(t.txn_date) AS last_transaction_date
FROM transactions AS t
JOIN users AS u ON u.user_id = t.user_id;

-- Query: a
-- Business question: How many new users signed up in each month, split by acquisition channel?
SELECT
    strftime('%Y-%m', signup_date) AS signup_month,
    acquisition_channel,
    COUNT(*) AS signups
FROM users
GROUP BY signup_month, acquisition_channel
ORDER BY signup_month, acquisition_channel;

-- Query: b
-- Business question: What are monthly valid transaction volume, transacting users, and gross transaction value?
SELECT
    strftime('%Y-%m', t.txn_date) AS transaction_month,
    COUNT(*) AS transaction_count,
    COUNT(DISTINCT t.user_id) AS transacting_users,
    ROUND(SUM(t.amount), 2) AS gtv_kes
FROM transactions AS t
JOIN users AS u ON u.user_id = t.user_id
WHERE t.txn_date >= u.signup_date
GROUP BY transaction_month
ORDER BY transaction_month;

-- Query: c
-- Business question: Which products contribute the most valid transaction volume and value?
SELECT
    t.product,
    COUNT(*) AS transaction_count,
    COUNT(DISTINCT t.user_id) AS transacting_users,
    ROUND(SUM(t.amount), 2) AS gtv_kes,
    ROUND(AVG(t.amount), 2) AS average_ticket_kes
FROM transactions AS t
JOIN users AS u ON u.user_id = t.user_id
WHERE t.txn_date >= u.signup_date
GROUP BY t.product
ORDER BY gtv_kes DESC;

-- Query: d
-- Business question: Which counties have the most signups and what share of their users have transacted after signup?
WITH county_users AS (
    SELECT
        u.county,
        u.user_id,
        EXISTS (
            SELECT 1
            FROM transactions AS t
            WHERE t.user_id = u.user_id
              AND t.txn_date >= u.signup_date
        ) AS has_valid_transaction
    FROM users AS u
    WHERE u.signup_date >= (SELECT MIN(txn_date) FROM transactions)
      AND date(u.signup_date, '+30 days') <= (SELECT MAX(txn_date) FROM transactions)
)
SELECT
    county,
    COUNT(*) AS signups,
    SUM(CASE WHEN has_valid_transaction THEN 1 ELSE 0 END) AS activated_users,
    ROUND(100.0 * SUM(CASE WHEN has_valid_transaction THEN 1 ELSE 0 END)
          / NULLIF(COUNT(*), 0), 2) AS observed_activation_pct
FROM county_users
GROUP BY county
ORDER BY signups DESC, county;

-- Query: e
-- Business question: Among fully observable signups, how does 30-day post-signup transaction activation compare across channels?
WITH user_activation AS (
    SELECT
        u.user_id,
        u.acquisition_channel,
        CASE WHEN EXISTS (
            SELECT 1
            FROM transactions AS t
            WHERE t.user_id = u.user_id
              AND t.txn_date >= u.signup_date
              AND t.txn_date < date(u.signup_date, '+30 days')
        ) THEN 1 ELSE 0 END AS activated_within_30d
    FROM users AS u
    WHERE u.signup_date >= (SELECT MIN(txn_date) FROM transactions)
      AND date(u.signup_date, '+30 days') <= (SELECT MAX(txn_date) FROM transactions)
)
SELECT
    acquisition_channel,
    COUNT(*) AS signups,
    SUM(activated_within_30d) AS activated_within_30d,
    ROUND(100.0 * SUM(activated_within_30d) / NULLIF(COUNT(*), 0), 2)
        AS activation_30d_pct
FROM user_activation
GROUP BY acquisition_channel
ORDER BY activation_30d_pct DESC, acquisition_channel;

-- Query: f
-- Business question: How many users completed zero, one, or multiple valid transactions?
WITH user_frequency AS (
    SELECT
        u.user_id,
        COUNT(t.txn_id) AS valid_transaction_count
    FROM users AS u
    LEFT JOIN transactions AS t
        ON t.user_id = u.user_id
       AND t.txn_date >= u.signup_date
    GROUP BY u.user_id
)
SELECT
    CASE
        WHEN valid_transaction_count = 0 THEN '0 - No valid transaction'
        WHEN valid_transaction_count = 1 THEN '1 - One transaction'
        ELSE '2+ - Repeat transactor'
    END AS frequency_segment,
    COUNT(*) AS users
FROM user_frequency
GROUP BY frequency_segment
ORDER BY frequency_segment;

-- Query: g
-- Business question: How did monthly valid transaction volume and value change versus the preceding month?
WITH monthly_performance AS (
    SELECT
        strftime('%Y-%m', t.txn_date) AS transaction_month,
        COUNT(*) AS transaction_count,
        ROUND(SUM(t.amount), 2) AS gtv_kes
    FROM transactions AS t
    JOIN users AS u ON u.user_id = t.user_id
    WHERE t.txn_date >= u.signup_date
    GROUP BY strftime('%Y-%m', t.txn_date)
),
with_prior_month AS (
    SELECT
        transaction_month,
        transaction_count,
        gtv_kes,
        LAG(transaction_count) OVER (ORDER BY transaction_month) AS prior_month_transactions,
        LAG(gtv_kes) OVER (ORDER BY transaction_month) AS prior_month_gtv_kes
    FROM monthly_performance
)
SELECT
    transaction_month,
    transaction_count,
    prior_month_transactions,
    CASE
        WHEN prior_month_transactions IS NULL THEN 'No prior month'
        WHEN transaction_count > prior_month_transactions THEN 'Up'
        WHEN transaction_count < prior_month_transactions THEN 'Down'
        ELSE 'Flat'
    END AS transaction_trend,
    gtv_kes,
    prior_month_gtv_kes,
    CASE
        WHEN prior_month_gtv_kes IS NULL THEN NULL
        ELSE ROUND(100.0 * (gtv_kes - prior_month_gtv_kes)
                   / NULLIF(prior_month_gtv_kes, 0), 2)
    END AS gtv_change_pct
FROM with_prior_month
ORDER BY transaction_month;

-- Query: h
-- Business question: How does 30-day activation by signup month and channel trend versus the prior signup month?
WITH user_activation AS (
    SELECT
        u.user_id,
        strftime('%Y-%m', u.signup_date) AS signup_month,
        u.acquisition_channel,
        CASE WHEN EXISTS (
            SELECT 1
            FROM transactions AS t
            WHERE t.user_id = u.user_id
              AND t.txn_date >= u.signup_date
              AND t.txn_date < date(u.signup_date, '+30 days')
        ) THEN 1 ELSE 0 END AS activated_within_30d
    FROM users AS u
    WHERE u.signup_date >= (SELECT MIN(txn_date) FROM transactions)
      AND date(u.signup_date, '+30 days') <= (SELECT MAX(txn_date) FROM transactions)
),
monthly_channel_activation AS (
    SELECT
        signup_month,
        acquisition_channel,
        COUNT(*) AS signups,
        SUM(activated_within_30d) AS activations,
        1.0 * SUM(activated_within_30d) / NULLIF(COUNT(*), 0) AS activation_rate
    FROM user_activation
    GROUP BY signup_month, acquisition_channel
),
with_prior_month AS (
    SELECT
        signup_month,
        acquisition_channel,
        signups,
        activations,
        activation_rate,
        LAG(activation_rate) OVER (
            PARTITION BY acquisition_channel ORDER BY signup_month
        ) AS prior_month_activation_rate
    FROM monthly_channel_activation
)
SELECT
    signup_month,
    acquisition_channel,
    signups,
    activations,
    ROUND(100.0 * activation_rate, 2) AS activation_30d_pct,
    CASE
        WHEN prior_month_activation_rate IS NULL THEN 'No prior month'
        WHEN activation_rate > prior_month_activation_rate THEN 'Up'
        WHEN activation_rate < prior_month_activation_rate THEN 'Down'
        ELSE 'Flat'
    END AS activation_trend
FROM with_prior_month
ORDER BY signup_month, acquisition_channel;

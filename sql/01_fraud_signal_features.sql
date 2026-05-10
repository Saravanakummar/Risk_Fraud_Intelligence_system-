-- =========================================
- =========================================
-- FRAUD SIGNAL FEATURE ENGINE
-- =========================================

DROP TABLE IF EXISTS fraud_signal_features;

CREATE TABLE fraud_signal_features AS
SELECT
    t.transaction_id,
    t.user_id,
    t.transaction_time,
    t.amount,
    t.payment_method,
    t.merchant_category,
    t.transaction_status,

    u.account_age_days,
    u.city,
    u.state,
    u.kyc_status,
    u.user_status,

    CASE
        WHEN t.amount > 50000 THEN 1
        ELSE 0
    END AS high_amount_flag,

    CASE
        WHEN t.transaction_status = 'Failed' THEN 1
        ELSE 0
    END AS failed_payment_flag,

    CASE
        WHEN tx.user_txn_count_24h > 5 THEN 1
        ELSE 0
    END AS rapid_txn_flag,

    CASE
        WHEN tx.refund_txn_count > 3 THEN 1
        ELSE 0
    END AS refund_abuse_flag,

    CASE
        WHEN t.chargeback_flag = 1 THEN 1
        ELSE 0
    END AS chargeback_signal_flag,

    CASE
        WHEN u.account_age_days < 30
             AND t.amount > 20000 THEN 1
        ELSE 0
    END AS new_account_risk_flag,

    CASE
        WHEN d.device_user_count > 3 THEN 1
        ELSE 0
    END AS multi_account_device_flag,

    CASE
        WHEN g.geo_mismatch_count > 0 THEN 1
        ELSE 0
    END AS geo_mismatch_flag

FROM transactions_clean t

LEFT JOIN users_clean u
    ON t.user_id = u.user_id

LEFT JOIN (
    SELECT
        user_id,
        COUNT(*) AS user_txn_count_24h,
        SUM(refund_flag) AS refund_txn_count
    FROM transactions_clean
    WHERE transaction_time >= NOW() - INTERVAL 1 DAY
    GROUP BY user_id
) tx
    ON t.user_id = tx.user_id

LEFT JOIN (
    SELECT
        device_id,
        COUNT(DISTINCT user_id) AS device_user_count
    FROM device_registry_clean
    GROUP BY device_id
) d
    ON u.device_id = d.device_id

LEFT JOIN (
    SELECT
        l.user_id,
        COUNT(*) AS geo_mismatch_count
    FROM login_activity_clean l
    JOIN users_clean u2
        ON l.user_id = u2.user_id
    WHERE l.ip_address <> u2.ip_address
    GROUP BY l.user_id
) g
    ON t.user_id = g.user_id;

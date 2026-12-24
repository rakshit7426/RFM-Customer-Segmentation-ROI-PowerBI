-- =====================================================================
-- RFM Customer Segmentation & Value Categorization View (PostgreSQL)
-- =====================================================================

CREATE OR REPLACE VIEW customer_analysis.rfm_analysis AS
WITH customers AS (
    SELECT
        customer_id,
        COUNT(DISTINCT invoice) AS frequency,
        SUM(revenue) AS monetary,
        MAX(invoice_date) AS last_purchase_date
    FROM customer_analysis.retail_cleaning
    GROUP BY customer_id
),
rfm AS (
    SELECT
        customer_id,
        last_purchase_date,
        MAX(last_purchase_date) OVER ()::DATE AS snapshot_date,
        MAX(last_purchase_date) OVER ()::DATE - last_purchase_date::DATE AS recency,
        frequency,
        monetary
    FROM customers
),
rfm_scores AS (
    SELECT
        *,
        NTILE(5) OVER (ORDER BY recency DESC) AS r_score,
        NTILE(5) OVER (ORDER BY frequency ASC) AS f_score,
        NTILE(5) OVER (ORDER BY monetary ASC) AS m_score
    FROM rfm
),
rfm_segmented AS (
    SELECT
        *,
        CASE
            WHEN r_score >= 4 AND f_score >= 4 AND m_score >= 4 THEN 'Champions'
            WHEN r_score >= 3 AND f_score >= 3 THEN 'Loyal Customers'
            WHEN r_score >= 3 AND f_score <= 2 THEN 'New'
            WHEN r_score <= 2 AND f_score >= 3 THEN 'At Risk'
            WHEN r_score = 2 AND f_score <= 2 THEN 'Hibernating'
            WHEN r_score = 1 AND f_score <= 2 THEN 'Lost'
        END AS customer_segment,
        CASE
            WHEN f_score >= 4 AND m_score >= 4 THEN 'High Value'
            WHEN f_score >= 3 AND m_score >= 3 THEN 'Medium Value'
            ELSE 'Low Value'
        END AS customer_value_category
    FROM rfm_scores
)
SELECT *
FROM rfm_segmented
ORDER BY m_score DESC;

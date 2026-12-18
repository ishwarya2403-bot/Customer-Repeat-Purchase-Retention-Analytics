-- ============================================================
-- REPORT 1: KPI CARDS
-- ============================================================

-- 1. Total Buyers (at least one completed order)
SELECT
    COUNT(DISTINCT customer_id) AS total_buyers
FROM order_details
WHERE order_status = 'Completed';

-- 2. Repeat Buyers (more than one completed order)
SELECT
    COUNT(*) AS repeat_customers
FROM (
    SELECT
        customer_id,
        COUNT(DISTINCT order_id) AS total_orders
    FROM order_details
    WHERE order_status = 'Completed'
    GROUP BY customer_id
    HAVING COUNT(DISTINCT order_id) > 1
) AS repeat_buyers;

-- 3. Repeat Purchase Rate %(Repeat buyers/Total Buyers)
SELECT
    ROUND(
        COUNT(*) FILTER (WHERE total_orders > 1) * 100.0
        / NULLIF(COUNT(*), 0),
        2
    ) AS repeat_purchase_rate
FROM (
    SELECT
        customer_id,
        COUNT(DISTINCT order_id) AS total_orders
    FROM order_details
    WHERE order_status = 'Completed'
    GROUP BY customer_id
) AS customer_orders;

-- 4. Average Orders per Customer
SELECT
    ROUND(AVG(total_orders), 2) AS avg_orders_per_customer
FROM (
    SELECT
        customer_id,
        COUNT(DISTINCT order_id) AS total_orders
    FROM order_details
    WHERE order_status = 'Completed'
    GROUP BY customer_id
) AS customer_orders;

-- 5. Repeat Revenue Multiple(Repeat buyers/One time Buyers)
SELECT ROUND(
       AVG(total_revenue) FILTER (WHERE total_orders > 1)/
       NULLIF(
       AVG(total_revenue) FILTER (WHERE total_orders = 1),2)
       ) AS repeat_revenue_multiple
FROM
( SELECT customer_id,
  COUNT(DISTINCT order_id) AS total_orders,
  SUM(total_amount) AS total_revenue
  FROM order_details
  WHERE order_status = 'Completed'
  GROUP BY customer_id
) AS customer_revenue;


-- ============================================================
-- REPORT 2
-- ============================================================
-- 6. Average Days to 2nd Purchase
SELECT
    ROUND(AVG(second_order_date - first_order_date), 2) AS avg_days_to_second_purchase
FROM (
    SELECT
        customer_id,
        MIN(CASE WHEN order_number = 1 THEN order_date END) AS first_order_date,
        MIN(CASE WHEN order_number = 2 THEN order_date END) AS second_order_date
    FROM (
        SELECT
            customer_id,
            order_id,
            order_date,
            ROW_NUMBER() OVER (
                PARTITION BY customer_id
                ORDER BY order_date, order_id
            ) AS order_number
        FROM (
            SELECT
                customer_id,
                order_id,
                MIN(order_date) AS order_date
            FROM order_details
            WHERE order_status = 'Completed'
            GROUP BY customer_id, order_id
        ) AS unique_orders
    ) AS numbered_orders
    GROUP BY customer_id
) AS customer_purchase_dates
WHERE second_order_date IS NOT NULL;

-- 7. Median Days to 2nd Purchase
SELECT
    PERCENTILE_CONT(0.5) WITHIN GROUP (
        ORDER BY second_order_date - first_order_date
    ) AS median_days_to_second_purchase
FROM (
    SELECT
        customer_id,
        MIN(CASE WHEN order_number = 1 THEN order_date END) AS first_order_date,
        MIN(CASE WHEN order_number = 2 THEN order_date END) AS second_order_date
    FROM (
        SELECT
            customer_id,
            order_id,
            order_date,
            ROW_NUMBER() OVER (
                PARTITION BY customer_id
                ORDER BY order_date, order_id
            ) AS order_number
        FROM (
            SELECT
                customer_id,
                order_id,
                MIN(order_date) AS order_date
            FROM order_details
            WHERE order_status = 'Completed'
            GROUP BY customer_id, order_id
        ) AS unique_orders
    ) AS numbered_orders
    GROUP BY customer_id
) AS customer_purchase_dates
WHERE second_order_date IS NOT NULL;

-- 8. Returned Within 30 Days %
SELECT
    ROUND(
        COUNT(*) FILTER (WHERE second_order_date <= first_order_date + 30) * 100.0
        / NULLIF(COUNT(*), 0),
        2
    ) AS returned_within_30_days
FROM (
    SELECT
        customer_id,
        MIN(CASE WHEN order_number = 1 THEN order_date END) AS first_order_date,
        MIN(CASE WHEN order_number = 2 THEN order_date END) AS second_order_date
    FROM (
        SELECT
            customer_id,
            order_id,
            order_date,
            ROW_NUMBER() OVER (
                PARTITION BY customer_id
                ORDER BY order_date, order_id
            ) AS order_number
        FROM (
            SELECT
                customer_id,
                order_id,
                MIN(order_date) AS order_date
            FROM order_details
            WHERE order_status = 'Completed'
            GROUP BY customer_id, order_id
        ) AS unique_orders
    ) AS numbered_orders
    GROUP BY customer_id
) AS customer_purchase_dates
WHERE first_order_date <= CURRENT_DATE - 30;

-- 9. Average Gap Between Orders
SELECT
    ROUND(AVG(purchase_gap), 2) AS avg_gap_between_orders
FROM (
    SELECT
        customer_id,
        order_id,
        order_date,
        order_date - LAG(order_date) OVER (
            PARTITION BY customer_id
            ORDER BY order_date, order_id
        ) AS purchase_gap
    FROM (
        SELECT
            customer_id,
            order_id,
            MIN(order_date) AS order_date
        FROM order_details
        WHERE order_status = 'Completed'
        GROUP BY customer_id, order_id
    ) AS unique_orders
) AS order_gaps
WHERE purchase_gap IS NOT NULL;

-- 10. 90-Day Repeat Rate
SELECT
    ROUND(
        COUNT(*) FILTER (WHERE second_order_date <= first_order_date + 90) * 100.0
        / NULLIF(COUNT(*), 0),
        2
    ) AS repeat_rate_90_days
FROM (
    SELECT
        customer_id,
        MIN(CASE WHEN order_number = 1 THEN order_date END) AS first_order_date,
        MIN(CASE WHEN order_number = 2 THEN order_date END) AS second_order_date
    FROM (
        SELECT
            customer_id,
            order_id,
            order_date,
            ROW_NUMBER() OVER (
                PARTITION BY customer_id
                ORDER BY order_date, order_id
            ) AS order_number
        FROM (
            SELECT
                customer_id,
                order_id,
                MIN(order_date) AS order_date
            FROM order_details
            WHERE order_status = 'Completed'
            GROUP BY customer_id, order_id
        ) AS unique_orders
    ) AS numbered_orders
    GROUP BY customer_id
) AS customer_purchase_dates
WHERE first_order_date <= CURRENT_DATE - 90;


-- ============================================================
-- REPORT 3:
-- ============================================================

-- 11. One-time Customers Awaiting Second Purchase
SELECT
    COUNT(*) AS one_time_awaiting_second_purchase
FROM (
    SELECT
        customer_id,
        COUNT(DISTINCT order_id) AS total_orders,
        MAX(order_date) AS last_purchase_date
    FROM order_details
    WHERE order_status = 'Completed'
    GROUP BY customer_id
    HAVING COUNT(DISTINCT order_id) = 1
) AS one_time_customers
WHERE last_purchase_date < CURRENT_DATE - 30;

-- 12. Customers at Risk
SELECT
    COUNT(*) AS customers_at_risk
FROM (
    SELECT
        customer_id,
        MAX(order_date) AS last_purchase_date,
        AVG(purchase_gap) AS average_purchase_gap
    FROM (
        SELECT
            customer_id,
            order_id,
            order_date,
            order_date - LAG(order_date) OVER (
                PARTITION BY customer_id
                ORDER BY order_date, order_id
            ) AS purchase_gap
        FROM (
            SELECT
                customer_id,
                order_id,
                MIN(order_date) AS order_date
            FROM order_details
            WHERE order_status = 'Completed'
            GROUP BY customer_id, order_id
        ) AS unique_orders
    ) AS order_gaps
    GROUP BY customer_id
    HAVING COUNT(purchase_gap) >= 1
) AS customer_purchase_metrics
WHERE (CURRENT_DATE - last_purchase_date) * 1.0
          / GREATEST(average_purchase_gap, 1) > 1
  AND (CURRENT_DATE - last_purchase_date) * 1.0
          / GREATEST(average_purchase_gap, 1) <= 2;

-- 13. Revenue at Risk
SELECT
    COALESCE(SUM(total_revenue), 0) AS revenue_at_risk
FROM (
    SELECT
        customer_id,
        SUM(total_amount) AS total_revenue
    FROM order_details
    WHERE order_status = 'Completed'
    GROUP BY customer_id
) AS customer_revenue
WHERE customer_id IN (
    SELECT customer_id
    FROM (
        SELECT
            customer_id,
            MAX(order_date) AS last_purchase_date,
            AVG(purchase_gap) AS average_purchase_gap
        FROM (
            SELECT
                customer_id,
                order_id,
                order_date,
                order_date - LAG(order_date) OVER (
                    PARTITION BY customer_id
                    ORDER BY order_date, order_id
                ) AS purchase_gap
            FROM (
                SELECT
                    customer_id,
                    order_id,
                    MIN(order_date) AS order_date
                FROM order_details
                WHERE order_status = 'Completed'
                GROUP BY customer_id, order_id
            ) AS unique_orders
        ) AS order_gaps
        GROUP BY customer_id
        HAVING COUNT(purchase_gap) >= 1
    ) AS customer_purchase_metrics
    WHERE (CURRENT_DATE - last_purchase_date) * 1.0
              / GREATEST(average_purchase_gap, 1) > 1
      AND (CURRENT_DATE - last_purchase_date) * 1.0
              / GREATEST(average_purchase_gap, 1) <= 2
);

-- 14. Average Overdue Ratio
SELECT
    ROUND(
        AVG(
            (CURRENT_DATE - last_purchase_date) * 1.0
            / GREATEST(average_purchase_gap, 1)
        ),
        2
    ) AS avg_overdue_ratio
FROM (
    SELECT
        customer_id,
        MAX(order_date) AS last_purchase_date,
        AVG(purchase_gap) AS average_purchase_gap
    FROM (
        SELECT
            customer_id,
            order_id,
            order_date,
            order_date - LAG(order_date) OVER (
                PARTITION BY customer_id
                ORDER BY order_date, order_id
            ) AS purchase_gap
        FROM (
            SELECT
                customer_id,
                order_id,
                MIN(order_date) AS order_date
            FROM order_details
            WHERE order_status = 'Completed'
            GROUP BY customer_id, order_id
        ) AS unique_orders
    ) AS order_gaps
    GROUP BY customer_id
    HAVING COUNT(purchase_gap) >= 1
) AS customer_purchase_metrics;

-- 15. High-likelihood New Customers
SELECT
    COUNT(*) AS high_likelihood_new_customers
FROM (
    SELECT
        customer_id,
        first_order_date,
        first_order_value
    FROM (
        SELECT
            customer_id,
            MIN(CASE WHEN order_number = 1 THEN order_date END) AS first_order_date,
            SUM(CASE WHEN order_number = 1 THEN order_value ELSE 0 END) AS first_order_value
        FROM (
            SELECT
                customer_id,
                order_id,
                order_date,
                order_value,
                ROW_NUMBER() OVER (
                    PARTITION BY customer_id
                    ORDER BY order_date, order_id
                ) AS order_number
            FROM (
                SELECT
                    customer_id,
                    order_id,
                    MIN(order_date) AS order_date,
                    SUM(total_amount) AS order_value
                FROM order_details
                WHERE order_status = 'Completed'
                GROUP BY customer_id, order_id
            ) AS unique_orders
        ) AS numbered_orders
        GROUP BY customer_id
    ) AS first_order_metrics
    WHERE first_order_date >= CURRENT_DATE - 90
) AS new_customers
WHERE first_order_value > (
    SELECT AVG(first_order_value)
    FROM (
        SELECT
            customer_id,
            SUM(order_value) AS first_order_value
        FROM (
            SELECT
                customer_id,
                order_id,
                order_date,
                order_value,
                ROW_NUMBER() OVER (
                    PARTITION BY customer_id
                    ORDER BY order_date, order_id
                ) AS order_number
            FROM (
                SELECT
                    customer_id,
                    order_id,
                    MIN(order_date) AS order_date,
                    SUM(total_amount) AS order_value
                FROM order_details
                WHERE order_status = 'Completed'
                GROUP BY customer_id, order_id
            ) AS unique_orders
        ) AS numbered_orders
        WHERE order_number = 1
        GROUP BY customer_id
    ) AS all_first_orders
);


-- ============================================================
-- REPORT 4
-- ============================================================

-- 16. Marketing-ready Customers
SELECT
    COUNT(*) AS marketing_ready_customers
FROM customer_details
WHERE customer_status = 'Active';

-- 17. Loyal Customers (3+ completed orders, last order within 30 days)
SELECT
    COUNT(*) AS loyal_customers
FROM (
    SELECT
        customer_id,
        COUNT(DISTINCT order_id) AS total_orders,
        MAX(order_date) AS last_purchase_date
    FROM order_details
    WHERE order_status = 'Completed'
    GROUP BY customer_id
    HAVING COUNT(DISTINCT order_id) >= 3
) AS customer_metrics
WHERE last_purchase_date >= CURRENT_DATE - 30;

-- 18. At-Risk Customers
SELECT
    COUNT(*) AS at_risk_customers
FROM (
    SELECT
        customer_id,
        MAX(order_date) AS last_purchase_date,
        AVG(purchase_gap) AS average_purchase_gap
    FROM (
        SELECT
            customer_id,
            order_id,
            order_date,
            order_date - LAG(order_date) OVER (
                PARTITION BY customer_id
                ORDER BY order_date, order_id
            ) AS purchase_gap
        FROM (
            SELECT
                customer_id,
                order_id,
                MIN(order_date) AS order_date
            FROM order_details
            WHERE order_status = 'Completed'
            GROUP BY customer_id, order_id
        ) AS unique_orders
    ) AS order_gaps
    GROUP BY customer_id
    HAVING COUNT(purchase_gap) >= 1
) AS customer_purchase_metrics
WHERE (CURRENT_DATE - last_purchase_date) * 1.0
          / GREATEST(average_purchase_gap, 1) > 1
  AND (CURRENT_DATE - last_purchase_date) * 1.0
          / GREATEST(average_purchase_gap, 1) <= 2;

-- 19. Inactive Customers (overdue by more than 2x their usual gap)
SELECT
    COUNT(*) AS inactive_customers
FROM (
    SELECT
        customer_id,
        MAX(order_date) AS last_purchase_date,
        AVG(purchase_gap) AS average_purchase_gap
    FROM (
        SELECT
            customer_id,
            order_id,
            order_date,
            order_date - LAG(order_date) OVER (
                PARTITION BY customer_id
                ORDER BY order_date, order_id
            ) AS purchase_gap
        FROM (
            SELECT
                customer_id,
                order_id,
                MIN(order_date) AS order_date
            FROM order_details
            WHERE order_status = 'Completed'
            GROUP BY customer_id, order_id
        ) AS unique_orders
    ) AS order_gaps
    GROUP BY customer_id
    HAVING COUNT(purchase_gap) >= 1
) AS customer_purchase_metrics
WHERE (CURRENT_DATE - last_purchase_date) * 1.0
          / GREATEST(average_purchase_gap, 1) > 2;

-- 20. New Customers (Last 90 Days)
SELECT
    COUNT(*) AS new_customers_last_90_days
FROM (
    SELECT
        customer_id,
        MIN(order_date) AS first_purchase_date
    FROM order_details
    WHERE order_status = 'Completed'
    GROUP BY customer_id
) AS customer_first_purchase
WHERE first_purchase_date >= CURRENT_DATE - 90;

-------------------------------------------------------------------------

--Solution 1 One time Buyer & Repeat buyers Percentage
SELECT buyer_type,
COUNT(*) AS total_customers,
ROUND(
COUNT(*) * 100.0 / SUM(COUNT(*)) OVER(),2
) AS customer_percentage
FROM
(
SELECT customer_id,
COUNT(DISTINCT order_id) AS total_orders,
CASE
   WHEN COUNT(DISTINCT order_id) = 1
   THEN 'One-Time Buyer'
   ELSE 'Repeat Buyer'
   END AS buyer_type
   FROM order_details
   WHERE order_status = 'Completed'
   GROUP BY customer_id
) AS customer_summary
GROUP BY buyer_type
ORDER BY total_customers DESC;

--Solution 2 Customer segment generates the highest revenue
SELECT customer_segment,
COUNT(*) AS total_customers,
SUM(total_revenue) AS total_revenue
FROM
( SELECT customer_id,
  COUNT(DISTINCT order_id) AS total_orders,
  SUM(total_amount) AS total_revenue,
  CASE
  WHEN COUNT(DISTINCT order_id) = 1
  THEN 'One-Time'
  WHEN COUNT(DISTINCT order_id) BETWEEN 2 AND 4
  THEN 'Occasional'
  ELSE 'Frequent'
  END AS customer_segment
  FROM order_details
  WHERE order_status = 'Completed'
  GROUP BY customer_id
) AS customer_summary
GROUP BY customer_segment
ORDER BY total_revenue DESC;

--Solution 3 Customers are not making a second purchase
SELECT c.customer_id,c.customer_name,
COUNT(DISTINCT o.order_id) AS total_orders,
MIN(o.order_date) AS first_purchase_date,
CURRENT_DATE - MIN(o.order_date) AS days_since_first_purchase
FROM customer_details c
JOIN order_details o
    ON c.customer_id = o.customer_id
WHERE o.order_status = 'Completed'
GROUP BY c.customer_id, c.customer_name
HAVING COUNT(DISTINCT o.order_id) = 1
ORDER BY days_since_first_purchase DESC;

--Solution 4 customer segment has the shortest time between purchases
SELECT customer_segment,
ROUND(AVG(average_gap), 2) AS avg_days_between_purchases
FROM( SELECT customer_id,
COUNT(*) AS total_orders,
AVG(purchase_gap) AS average_gap,
CASE
 WHEN COUNT(*) BETWEEN 2 AND 4
 THEN 'Occasional'
 WHEN COUNT(*) >= 5
 THEN 'Frequent'
END AS customer_segment
FROM(SELECT customer_id,order_id,order_date,order_date - LAG(order_date) OVER
(
 PARTITION BY customer_id
 ORDER BY order_date, order_id
) AS purchase_gap
FROM(SELECT customer_id,order_id,MIN(order_date) AS order_date
FROM order_details
WHERE order_status = 'Completed'
GROUP BY customer_id, order_id
 ) AS unique_orders
) AS order_gaps
GROUP BY customer_id
HAVING COUNT(*) >= 2
) AS customer_gaps
GROUP BY customer_segment
ORDER BY avg_days_between_purchases ASC;

--Solution 5 Average number of purchases per customer
SELECT ROUND(AVG(total_orders), 2) AS avg_purchases_per_customer
FROM
( SELECT c.customer_id,
  COUNT(DISTINCT o.order_id) AS total_orders
  FROM customer_details c
  LEFT JOIN order_details o
  ON c.customer_id = o.customer_id
  AND o.order_status = 'Completed'
  GROUP BY c.customer_id
) AS customer_orders;

--Solution 6 How many days does it take a new customer to make a second purchase
SELECT customer_id, first_order_date, second_order_date,
second_order_date - first_order_date AS days_to_second_purchase
FROM
(
SELECT customer_id,
MIN(CASE WHEN order_number = 1 THEN order_date END)
 AS first_order_date,
MIN(CASE WHEN order_number = 2 THEN order_date END)
 AS second_order_date
FROM
(
SELECT customer_id,order_id,order_date,
ROW_NUMBER() OVER
(
PARTITION BY customer_id
ORDER BY order_date, order_id
) AS order_number
FROM
(
SELECT customer_id,order_id,
MIN(order_date) AS order_date
FROM order_details
WHERE order_status = 'Completed'
GROUP BY customer_id, order_id
) AS unique_orders
) AS numbered_orders
GROUP BY customer_id
) AS customer_purchase_dates
WHERE second_order_date IS NOT NULL
ORDER BY days_to_second_purchase ASC;

--Solution 7 How much more revenue do repeat customers generate than one-time customers
SELECT buyer_type,
COUNT(*) AS total_customers,
SUM(total_revenue) AS total_revenue,
ROUND(AVG(total_revenue), 2) AS avg_revenue_per_customer
FROM
(
SELECT customer_id,
COUNT(DISTINCT order_id) AS total_orders,
SUM(total_amount) AS total_revenue,
CASE
WHEN COUNT(DISTINCT order_id) = 1
 THEN 'One-Time Buyer'
 ELSE 'Repeat Buyer'
END AS buyer_type
FROM order_details
WHERE order_status = 'Completed'
GROUP BY customer_id
) AS customer_summary
GROUP BY buyer_type
ORDER BY total_revenue DESC;

--Solution 8 Which frequent customers have stopped purchasing recently
SELECT
    customer_id,
    total_orders,
    last_purchase_date,
    ROUND(average_purchase_gap, 2) AS average_purchase_gap,
    CURRENT_DATE - last_purchase_date AS days_since_last_purchase
FROM (
    SELECT
        customer_id,
        COUNT(*) AS total_orders,
        MAX(order_date) AS last_purchase_date,
        AVG(purchase_gap) AS average_purchase_gap
    FROM (
        SELECT
            customer_id,
            order_id,
            order_date,
            order_date - LAG(order_date) OVER (
                PARTITION BY customer_id
                ORDER BY order_date, order_id
            ) AS purchase_gap
        FROM (
            SELECT
                customer_id,
                order_id,
                MIN(order_date) AS order_date
            FROM order_details
            WHERE order_status = 'Completed'
            GROUP BY customer_id, order_id
        ) AS unique_orders
    ) AS order_gaps
    GROUP BY customer_id
    HAVING COUNT(*) >= 5
) AS frequent_customers
WHERE CURRENT_DATE - last_purchase_date > GREATEST(average_purchase_gap, 1) * 2
ORDER BY days_since_last_purchase DESC;

-- Solution 9 How does repeat purchase behavior differ by customer attributes
SELECT
    'Region' AS analysis_type,
    region AS analysis_value,
    COUNT(*) AS total_customers,
    COUNT(*) FILTER
        (WHERE total_orders > 1) AS repeat_customers,
    ROUND(
        COUNT(*) FILTER (WHERE total_orders > 1) * 100.0
        / NULLIF(COUNT(*), 0),
        2
    ) AS repeat_purchase_percentage
FROM
(
    SELECT
        c.customer_id,
        l.region,
        COUNT(DISTINCT o.order_id) AS total_orders
    FROM customer_details c
    JOIN location_details l
        ON c.location_id = l.location_id
    JOIN order_details o
        ON c.customer_id = o.customer_id
    WHERE o.order_status = 'Completed'
    GROUP BY c.customer_id, l.region
) AS customer_region
GROUP BY region

UNION ALL

SELECT
    'Signup Channel' AS analysis_type,
    signup_channel AS analysis_value,
    COUNT(*) AS total_customers,
    COUNT(*) FILTER
        (WHERE total_orders > 1) AS repeat_customers,
    ROUND(
        COUNT(*) FILTER (WHERE total_orders > 1) * 100.0
        / NULLIF(COUNT(*), 0),
        2
    ) AS repeat_purchase_percentage
FROM
(
    SELECT
        c.customer_id,
        c.signup_channel,
        COUNT(DISTINCT o.order_id) AS total_orders
    FROM customer_details c
    JOIN order_details o
        ON c.customer_id = o.customer_id
    WHERE o.order_status = 'Completed'
    GROUP BY c.customer_id, c.signup_channel
) AS customer_channel
GROUP BY signup_channel
UNION ALL
SELECT
    'Product Category' AS analysis_type,
    category AS analysis_value,
    COUNT(*) AS total_customers,
    COUNT(*) FILTER
        (WHERE total_orders > 1) AS repeat_customers,
    ROUND(
        COUNT(*) FILTER (WHERE total_orders > 1) * 100.0
        / NULLIF(COUNT(*), 0),
        2
    ) AS repeat_purchase_percentage
FROM
(
    SELECT
        o.customer_id,
        p.category,
        COUNT(DISTINCT o.order_id) AS total_orders
    FROM order_details o
    JOIN product_details p
        ON o.product_id = p.product_id
    WHERE o.order_status = 'Completed'
    GROUP BY o.customer_id, p.category
) AS customer_category
GROUP BY category

ORDER BY analysis_type, repeat_purchase_percentage DESC;

--Solution 10 customers are likely to become repeat buyers
WITH customer_orders AS (
    SELECT
        customer_id,
        order_id,
        MIN(order_date) AS order_date,
        SUM(total_amount) AS order_value
    FROM order_details
    WHERE order_status = 'Completed'
    GROUP BY customer_id, order_id
),
 
ranked_orders AS (
    SELECT
        customer_id,
        order_date,
        order_value,
        ROW_NUMBER() OVER (
            PARTITION BY customer_id
            ORDER BY order_date, order_id
        ) AS order_number
    FROM customer_orders
),
 
customer_behavior AS (
    SELECT
        customer_id,
        MAX(CASE WHEN order_number = 1 THEN order_date END)  AS first_order_date,
        MAX(CASE WHEN order_number = 1 THEN order_value END) AS first_order_value,
        COUNT(*) AS total_orders
    FROM ranked_orders
    GROUP BY customer_id
),
 
avg_first_order AS (
    SELECT AVG(first_order_value) AS avg_first_order_value
    FROM customer_behavior
)
 
SELECT
    b.customer_id,
    b.first_order_date,
    b.first_order_value,
    ROUND(a.avg_first_order_value, 2) AS avg_first_order_value,
    CURRENT_DATE - b.first_order_date AS days_since_first_purchase,
    CASE
        WHEN b.first_order_value > a.avg_first_order_value      -- was: > 500
         AND CURRENT_DATE - b.first_order_date <= 90            -- was: <= 30
        THEN 'High Priority'
        ELSE 'Normal Priority'
    END AS customer_priority
FROM customer_behavior b
CROSS JOIN avg_first_order a
WHERE b.total_orders = 1
ORDER BY b.first_order_value DESC;

--Solution 11 How does the repeat purchase rate change over time
WITH customer_orders AS (
    SELECT
        customer_id,
        order_id,
        MIN(order_date) AS order_date
    FROM order_details
    WHERE order_status = 'Completed'
    GROUP BY customer_id, order_id
),
 
numbered_orders AS (
    SELECT
        customer_id,
        order_date,
        ROW_NUMBER() OVER (
            PARTITION BY customer_id
            ORDER BY order_date, order_id
        ) AS order_number
    FROM customer_orders
),
 
customer_purchase_dates AS (
    SELECT
        customer_id,
        MIN(CASE WHEN order_number = 1 THEN order_date END) AS first_order_date,
        MIN(CASE WHEN order_number = 2 THEN order_date END) AS second_order_date
    FROM numbered_orders
    GROUP BY customer_id
)
 
SELECT
    TO_CHAR(first_order_date, 'YYYY-MM') AS cohort_month,
    COUNT(*) AS total_new_customers,
    COUNT(*) FILTER (
        WHERE second_order_date <= first_order_date + 30
    ) AS repeat_customers_within_30_days,
    ROUND(
        COUNT(*) FILTER (
            WHERE second_order_date <= first_order_date + 30
        ) * 100.0 / COUNT(*),
        2
    ) AS repeat_purchase_rate
FROM customer_purchase_dates
WHERE first_order_date <= CURRENT_DATE - 30
GROUP BY TO_CHAR(first_order_date, 'YYYY-MM')
ORDER BY cohort_month;

--Solution 12 customer segments should receive retention or re-engagement campaigns
WITH customer_metrics AS (
    SELECT
        c.customer_id,
        c.customer_name,
        COUNT(DISTINCT o.order_id) AS total_orders,
        SUM(o.total_amount) AS total_revenue,
        MIN(o.order_date) AS first_order_date,
        MAX(o.order_date) AS last_order_date,
        CURRENT_DATE - MAX(o.order_date) AS days_since_last_order
    FROM customer_details c
    JOIN order_details o
        ON c.customer_id = o.customer_id
    WHERE o.order_status = 'Completed'
    GROUP BY c.customer_id, c.customer_name
),
 
customer_segments AS (
    SELECT
        *,
        CASE
            WHEN total_orders = 1
                THEN 'New / One-Time'
            WHEN total_orders >= 5
                 AND days_since_last_order <= 30
                THEN 'Loyal Customer'
            WHEN total_orders >= 2
                 AND days_since_last_order BETWEEN 31 AND 60
                THEN 'At-Risk Customer'
            WHEN total_orders >= 2
                 AND days_since_last_order > 60
                THEN 'Inactive Customer'
            WHEN total_orders BETWEEN 2 AND 4
                THEN 'Occasional Customer'
            ELSE 'Other'
        END AS customer_segment
    FROM customer_metrics
)
 
SELECT
    customer_id,
    customer_name,
    total_orders,
    ROUND(total_revenue::numeric, 2) AS total_revenue,
    last_order_date,
    days_since_last_order,
    customer_segment,
    CASE
        WHEN customer_segment = 'Loyal Customer'       THEN 'Provide Loyalty Rewards'
        WHEN customer_segment = 'Occasional Customer'  THEN 'Offer Purchase Incentives'
        WHEN customer_segment = 'At-Risk Customer'     THEN 'Send Re-engagement Offer'
        WHEN customer_segment = 'Inactive Customer'    THEN 'Launch Win-Back Campaign'
        WHEN customer_segment = 'New / One-Time'       THEN 'Send Second Purchase Offer'
        ELSE 'Monitor Customer'
    END AS recommended_action
FROM customer_segments
ORDER BY total_revenue DESC;

--Solution 13 customers should be sent to the CRM or marketing system
WITH customer_metrics AS (
    SELECT
        c.customer_id,
        c.customer_name,
        c.signup_channel,
        l.region,
        COUNT(DISTINCT o.order_id) AS total_orders,
        COALESCE(SUM(o.total_amount), 0) AS total_revenue,
        MIN(o.order_date) AS first_order_date,
        MAX(o.order_date) AS last_order_date
    FROM customer_details c
    LEFT JOIN order_details o
        ON c.customer_id = o.customer_id
       AND o.order_status = 'Completed'
    LEFT JOIN location_details l
        ON c.location_id = l.location_id
    WHERE c.customer_status = 'Active'
    GROUP BY
        c.customer_id,
        c.customer_name,
        c.signup_channel,
        l.region
),
 
customer_analysis AS (
    SELECT
        *,
        CASE
            WHEN last_order_date IS NOT NULL
                THEN CURRENT_DATE - last_order_date
            ELSE NULL
        END AS days_since_last_order
    FROM customer_metrics
),
 
customer_segments AS (
    SELECT
        *,
        CASE
            WHEN total_orders = 0
                THEN 'No Purchase'
            WHEN total_orders = 1
                THEN 'New / One-Time'
            WHEN total_orders >= 5
                 AND days_since_last_order <= 30
                THEN 'Loyal Customer'
            WHEN total_orders >= 2
                 AND days_since_last_order BETWEEN 31 AND 60
                THEN 'At-Risk Customer'
            WHEN total_orders >= 2
                 AND days_since_last_order > 60
                THEN 'Inactive Customer'
            WHEN total_orders BETWEEN 2 AND 4
                THEN 'Occasional Customer'
            ELSE 'Other'
        END AS customer_segment
    FROM customer_analysis
)
 
SELECT
    customer_id,
    customer_name,
    signup_channel,
    region,
    total_orders,
    ROUND(total_revenue::numeric, 2) AS total_revenue,
    first_order_date,
    last_order_date,
    days_since_last_order,
    customer_segment,
    CASE
        WHEN customer_segment = 'Loyal Customer'       THEN 'Provide Loyalty Rewards'
        WHEN customer_segment = 'Occasional Customer'  THEN 'Offer Purchase Incentives'
        WHEN customer_segment = 'At-Risk Customer'     THEN 'Send Re-engagement Offer'
        WHEN customer_segment = 'Inactive Customer'    THEN 'Launch Win-Back Campaign'
        WHEN customer_segment = 'New / One-Time'       THEN 'Send Second Purchase Offer'
        WHEN customer_segment = 'No Purchase'          THEN 'Send First Purchase Offer'
        ELSE 'Monitor Customer'
    END AS recommended_action
FROM customer_segments
ORDER BY total_revenue DESC;
CREATE DATABASE EcommerceDB;
GO

USE EcommerceDB;
GO






/* purchase Rate */

SELECT 
    YEAR(signup_date) AS [Year],
    CAST(
        COUNT(CASE WHEN frequency= 2 THEN 1 END) * 100.0
        / NULLIF(COUNT(CASE WHEN frequency >= 1 THEN 1 END), 0)
        AS DECIMAL(10,2)
    ) AS repeat_purchase_rate
FROM customers_cleaned
GROUP BY YEAR(signup_date)
ORDER BY [Year] ;



/* Average Purchase Frequency */


SELECT
    YEAR(order_date) AS [Year],
    CAST(
        COUNT(order_id) * 1.0 / COUNT(DISTINCT customer_id)
        AS DECIMAL(10,2)
    ) AS average_purchase_frequency
FROM orders_cleaned
GROUP BY YEAR(order_date)
ORDER BY [Year];






/* Chun Rate and Retention Rate */


WITH customer_activity AS (
    SELECT
        customer_id,
        MAX(order_date) AS last_order_date
    FROM orders_cleaned
    GROUP BY customer_id
)

SELECT
    CAST(ROUND(
        COUNT(CASE WHEN last_order_date < '2025-06-01' THEN 1 END)
        * 100.0 / COUNT(*), 2
    ) AS DECIMAL(10,2)) AS churn_rate,

    CAST(ROUND(
        COUNT(CASE WHEN last_order_date >= '2025-06-01' THEN 1 END)
        * 100.0 / COUNT(*), 2
    ) AS DECIMAL(10,2)) AS retention_rate
FROM customer_activity;





/* Average Order Value */

SELECT
    SUM(order_value) / COUNT(order_id) AS average_order_value
FROM orders_cleaned;

 
/* Average Activation Reriod */

SELECT
    AVG(CAST(activation_period AS DECIMAL(10,2)))
        AS avg_activation_period
FROM dbo.customers_cleaned
WHERE activation_period IS NOT NULL;




/* Activation Catagory */


WITH ActivationCategory AS (
    SELECT
        customer_id,
        CASE
            WHEN activation_period = 0 THEN 'Same Day'
            WHEN activation_period <= 30 THEN '0-30 Days'
            WHEN activation_period <= 90 THEN '31-90 Days'
            WHEN activation_period <= 180 THEN '91-180 Days'
            WHEN activation_period <= 365 THEN '181-365 Days'
            ELSE 'Above 1 Year'
        END AS activation_category
    FROM dbo.customers_cleaned
    WHERE activation_period IS NOT NULL
)

SELECT
    activation_category,
    COUNT(customer_id) AS total_customers
FROM ActivationCategory
GROUP BY activation_category
ORDER BY
    CASE activation_category
        WHEN 'Same Day' THEN 1
        WHEN '0-30 Days' THEN 2
        WHEN '31-90 Days' THEN 3
        WHEN '91-180 Days' THEN 4
        WHEN '181-365 Days' THEN 5
        WHEN 'Above 1 Year' THEN 6
    END;



 

 SELECT customer_id,purchased_products,customer_segment FROM customers_cleaned  WHERE customer_segment = 'Loyal' OR 'Champions';


 /* which products are the most popular among the customer base? */



SELECT  TOP 7
    LTRIM(RTRIM(value)) AS product_name,
    COUNT(DISTINCT customer_id) AS total_customers
FROM dbo.customers_cleaned
CROSS APPLY STRING_SPLIT(purchased_products, ',')
WHERE customer_segment IN ('Loyal', 'Champions')
GROUP BY LTRIM(RTRIM(value))
ORDER BY total_customers DESC ;



SELECT * FROM customers_cleaned ;




/*  "Which products are purchased by the top customers  */

WITH TopCustomers AS (
    SELECT TOP 20 PERCENT
        customer_id,
        monetary
    FROM dbo.customers_cleaned
    ORDER BY monetary DESC
)

SELECT TOP 10
    TRIM(value) AS product_name,
    COUNT(DISTINCT tc.customer_id) AS total_customers
FROM TopCustomers tc
JOIN dbo.customers_cleaned c
    ON tc.customer_id = c.customer_id
CROSS APPLY STRING_SPLIT(c.purchased_products, ',')
WHERE c.purchased_products IS NOT NULL
GROUP BY TRIM(value)
ORDER BY total_customers DESC;


/* Conduct Pareto (80/20) analysis. Show how much revenue comes from the top customers */
WITH CustomerRevenue AS (
    SELECT
        customer_id,
        MAX(monetary) AS revenue
    FROM dbo.customers_cleaned
    GROUP BY customer_id
),

RankedCustomers AS (
    SELECT *,
        ROW_NUMBER() OVER (
            ORDER BY revenue DESC
        ) AS rn,
        COUNT(*) OVER () AS total_customers
    FROM CustomerRevenue
),

CustomerGroups AS (
    SELECT
        CASE
            WHEN rn <= CEILING(total_customers * 0.20)
            THEN 'Top 20% Customers'
            ELSE 'Remaining 80% Customers'
        END AS customer_group,
        revenue
    FROM RankedCustomers
)

SELECT
    customer_group AS Customer,
    SUM(revenue) AS Revenue_Value,
    ROUND(
        SUM(revenue) * 100.0 /
        SUM(SUM(revenue)) OVER (), 2
    ) AS Percentage
FROM CustomerGroups
GROUP BY customer_group
ORDER BY
    CASE
        WHEN customer_group = 'Top 20% Customers'
        THEN 1 ELSE 2
    END;




SELECT *
FROM customers_cleaned ;


SELECT
    retention_period,
    COUNT(customer_id) AS Total_Customers
FROM dbo.customers_cleaned
GROUP BY retention_period
ORDER BY
    CASE retention_period
        WHEN '1 Month' THEN 1
        WHEN '3 Month' THEN 2
        WHEN '6 Month' THEN 3
        WHEN '12 Month' THEN 4
        WHEN 'Other Month' THEN 5
        WHEN 'No Repeat Order' THEN 6
        ELSE 7
    END;





/*Estimate revenue at risk from churned customers.and the revenue recoverable if retention improves by 5% and 10%. */




WITH churn_analysis AS (
    SELECT
        COUNT(*) AS total_customers,
        SUM(CASE
            WHEN customer_status = 'Churn' THEN 1
            ELSE 0
        END) AS churned_customers,
        AVG(CASE
            WHEN customer_status = 'Churn' THEN monetary
        END) AS avg_churned_revenue
    FROM dbo.customers_cleaned
)
SELECT
    improvement.retention_improvement,
    CAST(analysis.total_customers *
         improvement.improvement_pct AS INT)
         AS additional_retained_customers,

    ROUND(
        analysis.total_customers *
        improvement.improvement_pct *
        analysis.avg_churned_revenue, 0
    ) AS revenue_recoverable

FROM churn_analysis AS analysis
CROSS JOIN (
    SELECT '5%' AS retention_improvement, 0.05 AS improvement_pct
    UNION ALL
    SELECT '10%', 0.10
) AS improvement;



SELECT * FROM customers_cleaned ; 


SELECT SUM(monetary)/(SELECT  SUM(frequency) FROM customers_cleaned)  FROM customers_cleaned ; 



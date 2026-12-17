CREATE DATABASE EcommerceDB;
GO

USE EcommerceDB;
GO










SELECT * FROM  customers_cleaned ;

SELECT * FROM orders_cleaned ; 

SELECT * FROM dbo.reviews_cleaned ;

SELECT * FROM order_items_cleaned ; 

SELECT * FROM products_cleaned ; 

SELECT * FROM  ecommerce_master_flat_cleaned ; 


SELECT customer_id,product_name FROM  ecommerce_master_flat_cleaned ; 



ALTER TABLE dbo.customers_cleaned
ADD purchased_products VARCHAR(MAX);


UPDATE c
SET c.purchased_products = p.purchased_products
FROM dbo.customers_cleaned AS c
INNER JOIN
(
    SELECT
        customer_id,
        STRING_AGG(product_name, ', ') AS purchased_products
    FROM
    (
        SELECT DISTINCT
            customer_id,
            product_name
        FROM dbo.ecommerce_master_flat_cleaned
    ) AS unique_products
    GROUP BY customer_id
) AS p
ON c.customer_id = p.customer_id;



SELECT
    customer_id,
    STRING_AGG(product_name, ', ') AS purchased_products
FROM
(
    SELECT DISTINCT
        customer_id,
        product_name
    FROM dbo.ecommerce_master_flat_cleaned
) AS unique_products
GROUP BY customer_id
ORDER BY customer_id;





SELECT DISTINCT
    customer_id,
    product_name
FROM ecommerce_master_flat_cleaned
ORDER BY
    customer_id,
    product_name;




SELECT * FROM  ecommerce_master_flat_cleaned ;







SELECT
    category,
    brand,
    COUNT(DISTINCT customer_id) AS total_customers
FROM ecommerce_master_flat_cleaned
GROUP BY
    category,
    brand
ORDER BY
    category,
    brand;








ALTER TABLE dbo.customers_cleaned
ADD shipping_fee_count INT;

UPDATE c
SET c.shipping_fee_count = e.shipping_fee_count
FROM dbo.customers_cleaned AS c
INNER JOIN
(
    SELECT
        customer_id,
        SUM(CASE
            WHEN shipping_fee = 49 THEN 1
            ELSE 0
        END) AS shipping_fee_count
    FROM dbo.ecommerce_master_flat_cleaned
    GROUP BY customer_id
) AS e
ON c.customer_id = e.customer_id;



SELECT DISTINCT shipping_fee_count , COUNT(shipping_fee_count)
FROM dbo.customers_cleaned
GROUP BY shipping_fee_count
ORDER BY shipping_fee_count;






SELECT COUNT(*) FROM dbo.reviews_cleaned ;

SELECT DISTINCT( coupon_code) ,COUNT(coupon_code) AS No_of_coupon_code FROM  customers_cleaned GROUP BY coupon_code;
SELECT * FROM  customers_cleaned ;


SELECT delay_days,rating FROM dbo.ecommerce_master_flat_cleaned ; 

ALTER TABLE dbo.customers_cleaned
ADD avg_discount_pct_order INT;


UPDATE c
SET
    c.avg_discount_pct_order = e.avg_discount_pct_order
FROM dbo.customers_cleaned AS c
INNER JOIN
(
    SELECT
        customer_id,
        AVG(discount_pct_order) AS avg_discount_pct_order
    FROM dbo.ecommerce_master_flat_cleaned
    GROUP BY customer_id
) AS e
ON c.customer_id = e.customer_id;











ALTER TABLE dbo.customers_cleaned
ADD
    avg_delay_days DECIMAL(10,2),
    avg_rating DECIMAL(10,2);


UPDATE c
SET
    c.avg_delay_days = e.avg_delay_days,
    c.avg_rating = e.avg_rating
FROM dbo.customers_cleaned AS c
INNER JOIN
(
    SELECT
        customer_id,
        AVG(CAST(delay_days AS DECIMAL(10,2))) AS avg_delay_days,
        AVG(CAST(rating AS DECIMAL(10,2))) AS avg_rating
    FROM dbo.ecommerce_master_flat_cleaned
    GROUP BY customer_id
) AS e
ON c.customer_id = e.customer_id;






SELECT
    customer_id,
    MAX(category) AS preferred_category
FROM dbo.ecommerce_master_flat_cleaned
GROUP BY customer_id
ORDER BY customer_id; 


SELECT * FROM  customers_cleaned ;






SELECT
    c.*,
    o.order_year,
    o.total_order_value,
    o.total_items
FROM customers_cleaned AS c
LEFT JOIN (
    SELECT
        customer_id,
        YEAR(order_date) AS order_year,
        SUM(order_value) AS total_order_value,
        SUM(num_items) AS total_items
    FROM orders_cleaned
    WHERE YEAR(order_date) = 2025
    GROUP BY customer_id, YEAR(order_date)
) AS o
ON c.customer_id = o.customer_id
ORDER BY c.customer_id, o.order_year;


ALTER TABLE customers_cleaned
ADD
    total_order_value FLOAT NULL,
    total_items INT NULL;



ALTER TABLE customers_cleaned
ADD recency INT;





UPDATE c
SET
    c.total_order_value = ISNULL(o.total_order_value, 0),
    c.total_items = ISNULL(o.total_items, 0)
FROM customers_cleaned AS c
LEFT JOIN (
    SELECT
        customer_id,
        SUM(order_value) AS total_order_value,
        SUM(num_items) AS total_items
    FROM orders_cleaned
    GROUP BY customer_id
) AS o
ON c.customer_id = o.customer_id;




UPDATE c
SET c.recency = r.recency
FROM customers_cleaned AS c
LEFT JOIN (
    SELECT
        customer_id,
        DATEDIFF(DAY, MAX(order_date), '2025-12-31') AS recency
    FROM orders_cleaned
    GROUP BY customer_id
) AS r
    ON c.customer_id = r.customer_id;



EXEC sp_rename 'customers_cleaned.recency', 'recency', 'COLUMN';
EXEC sp_rename 'customers_cleaned.total_items', 'frequency', 'COLUMN';
EXEC sp_rename 'customers_cleaned.total_order_value', 'monetary', 'COLUMN';



ALTER TABLE dbo.customers_cleaned
ADD
    rfm_score INT,
    customer_segment VARCHAR(50);

SELECT * FROM customers_cleaned ; 





ALTER TABLE dbo.customers_cleaned
ADD preferred_category VARCHAR(30);


UPDATE c
SET c.preferred_category = p.preferred_category
FROM dbo.customers_cleaned AS c
INNER JOIN
(
    SELECT
        customer_id,
        MAX(category) AS preferred_category
    FROM dbo.ecommerce_master_flat_cleaned
    GROUP BY customer_id
) AS p
ON c.customer_id = p.customer_id;









ALTER TABLE dbo.customers_cleaned
ADD
    payment_method VARCHAR(20),
    coupon_code VARCHAR(20);





UPDATE c
SET
    c.payment_method = e.payment_method,
    c.coupon_code = e.coupon_code
FROM dbo.customers_cleaned AS c
INNER JOIN
(
    SELECT
        customer_id,
        MAX(payment_method) AS payment_method,
        MAX(coupon_code) AS coupon_code
    FROM dbo.ecommerce_master_flat_cleaned
    GROUP BY customer_id
) AS e
ON c.customer_id = e.customer_id;






ALTER TABLE dbo.customers_cleaned
ADD retention_period VARCHAR(30);










WITH ValidOrders AS (
    SELECT DISTINCT
        customer_id,
        order_id,
        CAST(order_date AS DATE) AS order_date
    FROM dbo.ecommerce_master_flat_cleaned
    WHERE LOWER(order_status) <> 'cancelled'
),

RankedOrders AS (
    SELECT
        customer_id,
        order_id,
        order_date,
        ROW_NUMBER() OVER (
            PARTITION BY customer_id
            ORDER BY order_date, order_id
        ) AS purchase_number
    FROM ValidOrders
),

FirstSecondPurchase AS (
    SELECT
        customer_id,
        MAX(CASE WHEN purchase_number = 1 THEN order_date END) AS first_purchase_date,
        MAX(CASE WHEN purchase_number = 2 THEN order_date END) AS second_order_date
    FROM RankedOrders
    WHERE purchase_number <= 2
    GROUP BY customer_id
)

UPDATE c
SET retention_period =
    CASE
        WHEN f.second_order_date IS NULL
            THEN 'No Repeat Order'

        WHEN DATEDIFF(DAY, f.first_purchase_date, f.second_order_date) < 30
            THEN '1 Month'

        WHEN DATEDIFF(DAY, f.first_purchase_date, f.second_order_date) < 120
            THEN '3 Month'

        WHEN DATEDIFF(DAY, f.first_purchase_date, f.second_order_date) < 180
            THEN '6 Month'

        WHEN DATEDIFF(DAY, f.first_purchase_date, f.second_order_date) < 365
            THEN '12 Month'

        ELSE 'Other Month'
    END
FROM dbo.customers_cleaned c
LEFT JOIN FirstSecondPurchase f
    ON c.customer_id = f.customer_id;










/* purchase Rate */

SELECT 
    YEAR(signup_date) AS [Year],
    CAST(
        COUNT(CASE WHEN total_items >= 2 THEN 1 END) * 100.0
        / NULLIF(COUNT(CASE WHEN total_items >= 1 THEN 1 END), 0)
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
    COUNT(CASE
        WHEN last_order_date < '2025-06-01' THEN 1
    END) * 100.0 / COUNT(*) AS churn_rate,

    COUNT(CASE
        WHEN last_order_date >= '2025-06-01' THEN 1
    END) * 100.0 / COUNT(*) AS retention_rate

FROM customer_activity;



/* Average Order Value */

SELECT
    SUM(order_value) / COUNT(order_id) AS average_order_value
FROM orders_cleaned;





SELECT * FROM customers_cleaned ; 


SELECT
    customer_segment,
    COUNT(customer_id) AS total_customers
FROM dbo.customers_cleaned
GROUP BY customer_segment
ORDER BY total_customers DESC;


SELECT customer_id, frequency ,customer_segment , retention_period  FROM customers_cleaned ; 


SELECT
    COLUMN_NAME,
    DATA_TYPE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_NAME = 'customers_cleaned'
ORDER BY ORDINAL_POSITION;


ALTER TABLE dbo.customers_cleaned
ADD
    total_order_value DECIMAL(18,2),
    total_items INT;


WITH CustomerTotals AS (
    SELECT
        customer_id,
        SUM(line_total) AS total_order_value,
        SUM(quantity) AS total_items
    FROM dbo.ecommerce_master_flat_cleaned
    WHERE LOWER(order_status) <> 'cancelled'
    GROUP BY customer_id
)

UPDATE c
SET
    c.total_order_value = t.total_order_value,
    c.total_items = t.total_items
FROM dbo.customers_cleaned c
LEFT JOIN CustomerTotals t
    ON c.customer_id = t.customer_id;









ALTER TABLE dbo.customers_cleaned
ADD
    first_order_date DATE,
    last_order_date DATE;




WITH CustomerDates AS (
    SELECT
        customer_id,
        MIN(CAST(order_date AS DATE)) AS first_order_date,
        MAX(CAST(order_date AS DATE)) AS last_order_date
    FROM dbo.ecommerce_master_flat_cleaned
    
    GROUP BY customer_id
)

UPDATE c
SET
    c.first_order_date = d.first_order_date,
    c.last_order_date = d.last_order_date
FROM dbo.customers_cleaned AS c
LEFT JOIN CustomerDates AS d
    ON c.customer_id = d.customer_id;




SELECT
    customer_id,
    first_order_date,
    last_order_date
FROM dbo.customers_cleaned
ORDER BY customer_id;





ALTER TABLE dbo.customers_cleaned
ADD activation_period INT;



UPDATE dbo.customers_cleaned
SET activation_period =
    DATEDIFF(DAY, first_order_date, last_order_date);






ALTER TABLE dbo.customers_cleaned
ADD second_order_date DATE;



WITH RankedOrders AS (
    SELECT
        customer_id,
        CAST(order_date AS DATE) AS order_date,
        ROW_NUMBER() OVER (
            PARTITION BY customer_id
            ORDER BY order_date
        ) AS order_rank
    FROM dbo.ecommerce_master_flat_cleaned
 
)

UPDATE c
SET c.second_order_date = r.second_order_date
FROM dbo.customers_cleaned AS c
LEFT JOIN (
    SELECT
        customer_id,
        MAX(CASE WHEN order_rank = 2 THEN order_date END)
            AS second_order_date
    FROM RankedOrders
    GROUP BY customer_id
) AS r
ON c.customer_id = r.customer_id;




SELECT
    customer_id,
    first_order_date,
    second_order_date,
    last_order_date
FROM dbo.customers_cleaned
ORDER BY customer_id;


ALTER TABLE dbo.customers_cleaned
ADD customer_status VARCHAR(10);

UPDATE dbo.customers_cleaned
SET customer_status =
    CASE
        WHEN recency > 180 THEN 'Churn'
        ELSE 'Retain'
    END;


SELECT * FROM customers_cleaned ; 




ALTER TABLE dbo.customers_cleaned
ADD customer_group VARCHAR(30);





WITH CustomerRanking AS (
    SELECT
        customer_id,
        ROW_NUMBER() OVER (
            ORDER BY monetary DESC, customer_id ASC
        ) AS customer_rank
    FROM dbo.customers_cleaned
)

UPDATE c
SET customer_group =
    CASE
        WHEN r.customer_rank <= 1600
            THEN 'Top 20% Customers'
        ELSE 'Bottom 80% Customers'
    END
FROM dbo.customers_cleaned c
JOIN CustomerRanking r
    ON c.customer_id = r.customer_id;



SELECT
    customer_group,
    COUNT(*) AS total_customers
FROM dbo.customers_cleaned
GROUP BY customer_group;




ALTER TABLE dbo.customers_cleaned
ADD discount_group VARCHAR(10);

UPDATE dbo.customers_cleaned
SET discount_group =
    CASE
        WHEN avg_discount_pct_order = 0 THEN '0%'
        WHEN avg_discount_pct_order <= 5 THEN '1-5%'
        WHEN avg_discount_pct_order <= 10 THEN '6-10%'
        WHEN avg_discount_pct_order <= 15 THEN '11-15%'
        WHEN avg_discount_pct_order <= 20 THEN '16-20%'
        WHEN avg_discount_pct_order <= 25 THEN '21-25%'
    END;
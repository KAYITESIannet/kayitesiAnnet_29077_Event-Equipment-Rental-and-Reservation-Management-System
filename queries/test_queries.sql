-- ===================================================================
-- Name    : Kayitesi Annet
-- Student : 29077
-- Group   : B
-- Project : Event Equipment Rental and Reservation Management System
-- File    : queries/test_queries.sql (Phase IV - Reporting & View Queries)
-- ===================================================================

-- 1. MULTI-TABLE JOIN + GROUP BY: Revenue and total bookings by Rwandan District
SELECT d.district_name,
       COUNT(DISTINCT r.reservation_id) AS total_bookings,
       SUM(p.amount)                    AS total_paid_rwf
FROM   district d
JOIN   customer c    ON c.district_id = d.district_id
JOIN   reservation r ON r.customer_id = c.customer_id
JOIN   payment p     ON p.reservation_id = r.reservation_id
GROUP  BY d.district_name
ORDER  BY total_paid_rwf DESC;

-- 2. SUBQUERY: Equipment items priced above the average standard daily rate
SELECT item_code,
       item_name,
       standard_daily_rate
FROM   equipment
WHERE  standard_daily_rate > (SELECT AVG(standard_daily_rate) FROM equipment)
ORDER  BY standard_daily_rate DESC;

-- 3. VIEW QUERIES: Verify all 3 Phase IV views
SELECT * FROM vw_reservation_details FETCH FIRST 10 ROWS ONLY;
SELECT * FROM vw_category_revenue_summary;
SELECT * FROM vw_payment_audit_readonly FETCH FIRST 10 ROWS ONLY;

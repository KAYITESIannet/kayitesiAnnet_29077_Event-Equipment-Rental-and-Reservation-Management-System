-- ===================================================================
-- Name    : Kayitesi Annet
-- Student : 29077
-- Group   : B
-- Project : Event Equipment Rental and Reservation Management System
-- File    : queries/audit_queries.sql (Phase VI - Audit Trail & Security Queries)
-- ===================================================================

-- 1. View all ALLOWED and DENIED DML attempts recorded by triggers
SELECT audit_id,
       db_user,
       TO_CHAR(attempt_time, 'YYYY-MM-DD HH24:MI:SS') AS attempt_time,
       table_name,
       operation,
       result,
       reason
FROM   audit_log
ORDER  BY audit_id DESC;

-- 2. Summary count of ALLOWED vs DENIED attempts per table
SELECT table_name,
       operation,
       result,
       COUNT(*) AS attempt_count
FROM   audit_log
GROUP  BY table_name, operation, result
ORDER  BY table_name, result;

-- 3. Least-privilege verification (run as CLERK_USER - expected to fail with ORA-00942 / ORA-01031)
-- SELECT * FROM annet_admin.audit_log;
-- DROP TABLE annet_admin.reservation;

-- ===================================================================
-- Name    : Kayitesi Annet
-- Student : 29077
-- Group   : B
-- Project : Event Equipment Rental and Reservation Management System
-- Task 2  : Create the PDB admin user (run as SYS)
-- ===================================================================
ALTER SESSION SET CONTAINER = b_29077_annet_eventrental_db;

-- Lab-only convention from the brief: password = first name
CREATE USER annet_admin IDENTIFIED BY annet;
GRANT DBA TO annet_admin;

SELECT username, created FROM dba_users WHERE username = 'ANNET_ADMIN';

-- ---------------------------------------------------------------
-- CONNECTION TEST: do this in a SECOND SQL Developer connection:
--   Name: annet_admin_pdb | Username: annet_admin | Password: annet
--   Hostname: localhost | Port: 1521 | Service name: b_29077_annet_eventrental_db
-- Then run the query below in THAT connection and screenshot it.
-- The result must show ANNET_ADMIN (not SYS) and your PDB name.
-- ---------------------------------------------------------------
SELECT USER AS connected_user,
       SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name,
       TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS connected_at
FROM dual;

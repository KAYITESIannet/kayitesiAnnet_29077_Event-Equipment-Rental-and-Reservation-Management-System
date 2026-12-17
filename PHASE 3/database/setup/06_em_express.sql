-- ===================================================================
-- Name    : Kayitesi Annet
-- Student : 29077
-- Group   : B
-- Project : Event Equipment Rental and Reservation Management System
-- Task 5  : EM Express HTTPS port 5577 (55 + last two digits of 29077)
-- ===================================================================
ALTER SESSION SET CONTAINER = CDB$ROOT;
BEGIN
  DBMS_XDB_CONFIG.SETGLOBALPORTENABLED(FALSE);  -- use one port per PDB
END;
/
ALTER SESSION SET CONTAINER = b_29077_annet_eventrental_db;
BEGIN
  DBMS_XDB_CONFIG.SETHTTPSPORT(5577);
END;
/
ALTER SYSTEM REGISTER;

SELECT DBMS_XDB_CONFIG.GETHTTPSPORT AS https_port,
       SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name
FROM   dual;
-- Then open https://localhost:5577/em and log in as annet_admin (password annet).

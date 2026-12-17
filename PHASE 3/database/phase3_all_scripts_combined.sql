-- ##################################################################
-- PHASE III - ALL SCRIPTS IN ONE FILE (for reading only)
-- The graded scripts are the separate files in database/setup/
-- ##################################################################


-- >>>>>>>>>> FILE: 01_create_pdb.sql <<<<<<<<<<
-- ===================================================================
-- Name    : Kayitesi Annet
-- Student : 29077
-- Group   : B
-- Project : Event Equipment Rental and Reservation Management System
-- Task 1  : Create the pluggable database (run as SYS in CDB$ROOT)
-- ===================================================================
-- PDB name pattern: GroupName_StudentID_FirstName_ProjectName_DB (28 characters)
CREATE PLUGGABLE DATABASE b_29077_annet_eventrental_db
  ADMIN USER pdb_creator IDENTIFIED BY "Pdb#Creator_2026"
  ROLES = (CONNECT)
  FILE_NAME_CONVERT = ('pdbseed', 'b_29077_annet_eventrental_db');

-- Open the PDB and save its state so it opens automatically after a restart
ALTER PLUGGABLE DATABASE b_29077_annet_eventrental_db OPEN;
ALTER PLUGGABLE DATABASE b_29077_annet_eventrental_db SAVE STATE;

-- Check: the PDB exists and is open (screenshot this)
SELECT con_id, name, open_mode, restricted,
       TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS checked_at
FROM   v$pdbs
WHERE  name = 'B_29077_ANNET_EVENTRENTAL_DB';


-- >>>>>>>>>> FILE: 02_create_user.sql <<<<<<<<<<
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


-- >>>>>>>>>> FILE: 03_tablespaces.sql <<<<<<<<<<
-- ===================================================================
-- Name    : Kayitesi Annet
-- Student : 29077
-- Group   : B
-- Project : Event Equipment Rental and Reservation Management System
-- Task 3  : Tablespaces inside the PDB (run as SYS)
-- ===================================================================
ALTER SESSION SET CONTAINER = b_29077_annet_eventrental_db;

DECLARE
  v_dir VARCHAR2(512);
  FUNCTION ts_exists(p_name VARCHAR2) RETURN BOOLEAN IS
    v_n NUMBER;
  BEGIN
    SELECT COUNT(*) INTO v_n FROM dba_tablespaces WHERE tablespace_name = UPPER(p_name);
    RETURN v_n > 0;
  END;
BEGIN
  -- folder where this PDB keeps its files (works on Windows and Linux)
  SELECT dir INTO v_dir FROM (
    SELECT SUBSTR(f.name, 1, GREATEST(INSTR(f.name,'/',-1), INSTR(f.name,'\',-1))) AS dir
    FROM   v$datafile f
    JOIN   v$tablespace t ON t.ts# = f.ts# AND t.con_id = f.con_id
    WHERE  t.name = 'SYSTEM'
  ) WHERE ROWNUM = 1;

  IF NOT ts_exists('eventrental_data') THEN
    EXECUTE IMMEDIATE 'CREATE TABLESPACE eventrental_data DATAFILE ''' || v_dir ||
      'eventrental_data.dbf'' SIZE 100M AUTOEXTEND ON NEXT 10M MAXSIZE 1G';
  END IF;
  IF NOT ts_exists('eventrental_idx') THEN
    EXECUTE IMMEDIATE 'CREATE TABLESPACE eventrental_idx DATAFILE ''' || v_dir ||
      'eventrental_idx.dbf'' SIZE 50M AUTOEXTEND ON NEXT 10M MAXSIZE 500M';
  END IF;
  IF NOT ts_exists('eventrental_temp') THEN
    EXECUTE IMMEDIATE 'CREATE TEMPORARY TABLESPACE eventrental_temp TEMPFILE ''' || v_dir ||
      'eventrental_temp.dbf'' SIZE 50M AUTOEXTEND ON NEXT 10M MAXSIZE 500M';
  END IF;
END;
/

-- Default and temporary tablespace of the admin user, unlimited quota on data and index
ALTER USER annet_admin
  DEFAULT TABLESPACE   eventrental_data
  TEMPORARY TABLESPACE eventrental_temp
  QUOTA UNLIMITED ON   eventrental_data
  QUOTA UNLIMITED ON   eventrental_idx;

SELECT username, default_tablespace, temporary_tablespace
FROM   dba_users WHERE username = 'ANNET_ADMIN';


-- >>>>>>>>>> FILE: 04_archive_log.sql <<<<<<<<<<
-- ===================================================================
-- Name    : Kayitesi Annet
-- Student : 29077
-- Group   : B
-- Project : Event Equipment Rental and Reservation Management System
-- Task 4  : Archive logging (run as SYS)
-- ===================================================================
-- WHY ARCHIVE LOGGING CANNOT BE ENABLED FOR ONE PDB:
-- The redo logs and control files belong to the whole container database (CDB), not to a PDB.
-- All PDBs write into the same redo stream, and archiving copies those shared redo logs,
-- so ARCHIVELOG mode is one setting for the entire CDB (V$DATABASE.LOG_MODE).
-- Changing it needs SYSDBA in CDB$ROOT and a restart into MOUNT state, which stops every PDB.

ALTER SESSION SET CONTAINER = CDB$ROOT;

-- Current archive log mode (screenshot this)
SELECT name, log_mode, TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS checked_at
FROM   v$database;

-- ---------------------------------------------------------------
-- LOCAL INSTALLATION ONLY. DO NOT RUN ON THE SHARED LAB SERVER.
-- Run these lines one by one in SQL*Plus (sqlplus / as sysdba) on your own computer.
-- SQL Developer cannot run SHUTDOWN / STARTUP. This restarts the whole CDB.
--   SHUTDOWN IMMEDIATE
--   STARTUP MOUNT
--   ALTER DATABASE ARCHIVELOG;
--   ALTER DATABASE OPEN;
--   ALTER PLUGGABLE DATABASE ALL OPEN;
--   ALTER PLUGGABLE DATABASE b_29077_annet_eventrental_db SAVE STATE;
--   SELECT name, log_mode FROM v$database;
-- ---------------------------------------------------------------


-- >>>>>>>>>> FILE: 05_verify.sql <<<<<<<<<<
-- ===================================================================
-- Name    : Kayitesi Annet
-- Student : 29077
-- Group   : B
-- Project : Event Equipment Rental and Reservation Management System
-- Task 6  : Verification queries (run as SYS)
-- ===================================================================
ALTER SESSION SET CONTAINER = CDB$ROOT;

-- 1. My PDB exists and is open
SELECT con_id, name, open_mode, restricted,
       TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS checked_at
FROM   v$pdbs
WHERE  name = 'B_29077_ANNET_EVENTRENTAL_DB';

-- 1b. State is saved (opens after restart)
SELECT con_name, state FROM dba_pdb_saved_states
WHERE  con_name = 'B_29077_ANNET_EVENTRENTAL_DB';

-- 4. Archive log mode of the database
SELECT name, log_mode, TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS checked_at
FROM   v$database;

ALTER SESSION SET CONTAINER = b_29077_annet_eventrental_db;

-- 2. Admin user default and temporary tablespace (with PDB name and time)
SELECT username, default_tablespace, temporary_tablespace,
       SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name,
       TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS checked_at
FROM   dba_users WHERE username = 'ANNET_ADMIN';

-- 2b. DBA role and unlimited quota
SELECT grantee, granted_role FROM dba_role_privs
WHERE  grantee = 'ANNET_ADMIN' AND granted_role = 'DBA';
SELECT tablespace_name, DECODE(max_bytes,-1,'UNLIMITED',TO_CHAR(max_bytes)) AS quota
FROM   dba_ts_quotas WHERE username = 'ANNET_ADMIN';

-- 3. Tablespaces: size, autoextend, increment, maximum (MB), with PDB name and time
SELECT d.tablespace_name, 'DATA/IDX' AS kind,
       ROUND(SUM(d.bytes)/1024/1024) AS size_mb,
       MAX(d.autoextensible) AS autoextend,
       ROUND(MAX(d.increment_by * ts.block_size)/1024/1024) AS next_mb,
       ROUND(SUM(CASE WHEN d.autoextensible='YES' THEN d.maxbytes ELSE d.bytes END)/1024/1024) AS max_mb,
       SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name,
       TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS checked_at
FROM   dba_data_files d
JOIN   dba_tablespaces ts ON ts.tablespace_name = d.tablespace_name
WHERE  d.tablespace_name LIKE 'EVENTRENTAL%'
GROUP  BY d.tablespace_name
UNION ALL
SELECT t.tablespace_name, 'TEMP',
       ROUND(SUM(t.bytes)/1024/1024),
       MAX(t.autoextensible),
       ROUND(MAX(t.increment_by * ts.block_size)/1024/1024),
       ROUND(SUM(CASE WHEN t.autoextensible='YES' THEN t.maxbytes ELSE t.bytes END)/1024/1024),
       SYS_CONTEXT('USERENV','CON_NAME'),
       TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS')
FROM   dba_temp_files t
JOIN   dba_tablespaces ts ON ts.tablespace_name = t.tablespace_name
WHERE  t.tablespace_name LIKE 'EVENTRENTAL%'
GROUP  BY t.tablespace_name
ORDER  BY 1;

-- 3b. Same check per file (shows the real maximum size of each file)
SELECT file_name, tablespace_name, ROUND(bytes/1024/1024) AS size_mb,
       autoextensible, ROUND(maxbytes/1024/1024) AS max_mb
FROM   dba_data_files WHERE tablespace_name LIKE 'EVENTRENTAL%'
UNION ALL
SELECT file_name, tablespace_name, ROUND(bytes/1024/1024),
       autoextensible, ROUND(maxbytes/1024/1024)
FROM   dba_temp_files WHERE tablespace_name LIKE 'EVENTRENTAL%';


-- >>>>>>>>>> FILE: 06_em_express.sql <<<<<<<<<<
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


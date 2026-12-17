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

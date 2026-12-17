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

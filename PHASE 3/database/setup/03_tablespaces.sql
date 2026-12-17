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

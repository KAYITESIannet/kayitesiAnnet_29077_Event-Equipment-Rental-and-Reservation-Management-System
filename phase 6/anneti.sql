-- ===================================================================
-- Name    : Kayitesi Annet
-- Student : 29077
-- Group   : B
-- Project : Event Equipment Rental and Reservation Management System
-- Task 1  : Create the pluggable database (run as SYS in CDB$ROOT)
-- ===================================================================
CREATE PLUGGABLE DATABASE b_29077_annet_eventrental_db
  ADMIN USER pdb_creator IDENTIFIED BY "Pdb#Creator_2026"
  ROLES = (CONNECT)
  FILE_NAME_CONVERT = ('pdbseed', 'b_29077_annet_eventrental_db');



ALTER PLUGGABLE DATABASE b_29077_annet_eventrental_db OPEN;
ALTER PLUGGABLE DATABASE b_29077_annet_eventrental_db SAVE STATE;


SELECT con_id, name, open_mode, restricted,
       TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS checked_at
FROM   v$pdbs
WHERE  name = 'B_29077_ANNET_EVENTRENTAL_DB';


--CREATING USER 

ALTER SESSION SET CONTAINER = b_29077_annet_eventrental_db;

CREATE USER annet_admin IDENTIFIED BY annet;
GRANT DBA TO annet_admin;

SELECT username, created FROM dba_users WHERE username = 'ANNET_ADMIN';

SELECT USER AS connected_user,
       SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name,
       TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS connected_at
FROM dual;



-- Task 3  : Tablespaces inside the PDB (run as SYS)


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

ALTER USER annet_admin
  DEFAULT TABLESPACE   eventrental_data
  TEMPORARY TABLESPACE eventrental_temp
  QUOTA UNLIMITED ON   eventrental_data
  QUOTA UNLIMITED ON   eventrental_idx;

SELECT username, default_tablespace, temporary_tablespace
FROM   dba_users WHERE username = 'ANNET_ADMIN';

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
-- Run these one by one in SQL*Plus on your own computer (it restarts the whole CDB):
--   SHUTDOWN IMMEDIATE
--   STARTUP MOUNT
--   ALTER DATABASE ARCHIVELOG;
--   ALTER DATABASE OPEN;
--   ALTER PLUGGABLE DATABASE ALL OPEN;
--   ALTER PLUGGABLE DATABASE b_29077_annet_eventrental_db SAVE STATE;
--   SELECT name, log_mode FROM v$database;
-- ---------------------------------------------------------------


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

-- 4. Archive log mode
SELECT name, log_mode FROM v$database;

ALTER SESSION SET CONTAINER = b_29077_annet_eventrental_db;

-- 2. Admin user default and temporary tablespace
SELECT username, default_tablespace, temporary_tablespace
FROM   dba_users WHERE username = 'ANNET_ADMIN';

-- 2b. DBA role and unlimited quota
SELECT grantee, granted_role FROM dba_role_privs
WHERE  grantee = 'ANNET_ADMIN' AND granted_role = 'DBA';
SELECT tablespace_name, DECODE(max_bytes,-1,'UNLIMITED',TO_CHAR(max_bytes)) AS quota
FROM   dba_ts_quotas WHERE username = 'ANNET_ADMIN';

-- 3. Tablespaces: size, autoextend, increment, maximum (MB)
SELECT d.tablespace_name, 'DATA/IDX' AS kind,
       ROUND(SUM(d.bytes)/1024/1024) AS size_mb,
       MAX(d.autoextensible) AS autoextend,
       ROUND(MAX(d.increment_by * ts.block_size)/1024/1024) AS next_mb,
       ROUND(SUM(CASE WHEN d.autoextensible='YES' THEN d.maxbytes ELSE d.bytes END)/1024/1024) AS max_mb
FROM   dba_data_files d
JOIN   dba_tablespaces ts ON ts.tablespace_name = d.tablespace_name
WHERE  d.tablespace_name LIKE 'EVENTRENTAL%'
GROUP  BY d.tablespace_name
UNION ALL
SELECT t.tablespace_name, 'TEMP',
       ROUND(SUM(t.bytes)/1024/1024),
       MAX(t.autoextensible),
       ROUND(MAX(t.increment_by * ts.block_size)/1024/1024),
       ROUND(SUM(CASE WHEN t.autoextensible='YES' THEN t.maxbytes ELSE t.bytes END)/1024/1024)
FROM   dba_temp_files t
JOIN   dba_tablespaces ts ON ts.tablespace_name = t.tablespace_name
WHERE  t.tablespace_name LIKE 'EVENTRENTAL%'
GROUP  BY t.tablespace_name
ORDER  BY 1;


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



-- ===================================================================
-- Name    : Kayitesi Annet
-- Student : 29077
-- Group   : B
-- Project : Event Equipment Rental and Reservation Management System
-- File    : 01_create_tables.sql (Phase IV - Task 3)
-- ===================================================================

-- 1. DISTRICT (Parent)
CREATE TABLE district (
    district_id   NUMBER(10) GENERATED BY DEFAULT AS IDENTITY NOT NULL,
    district_name VARCHAR2(60) NOT NULL
) TABLESPACE eventrental_data;

-- 2. EVENT_TYPE (Parent)
CREATE TABLE event_type (
    event_type_id NUMBER(10) GENERATED BY DEFAULT AS IDENTITY NOT NULL,
    type_name     VARCHAR2(60) NOT NULL
) TABLESPACE eventrental_data;

-- 3. STAFF (Parent)
CREATE TABLE staff (
    staff_id   NUMBER(10) GENERATED BY DEFAULT AS IDENTITY NOT NULL,
    staff_code VARCHAR2(20) NOT NULL,
    staff_role VARCHAR2(40) DEFAULT 'Rental Clerk' NOT NULL
) TABLESPACE eventrental_data;

-- 4. CATEGORY (Parent)
CREATE TABLE category (
    category_id   NUMBER(10) GENERATED BY DEFAULT AS IDENTITY NOT NULL,
    category_name VARCHAR2(60) NOT NULL
) TABLESPACE eventrental_data;

-- 5. SUPPLIER (Parent)
CREATE TABLE supplier (
    supplier_id   NUMBER(10) GENERATED BY DEFAULT AS IDENTITY NOT NULL,
    supplier_name VARCHAR2(100) NOT NULL
) TABLESPACE eventrental_data;

-- 6. CUSTOMER (Child of DISTRICT)
CREATE TABLE customer (
    customer_id   NUMBER(10) GENERATED BY DEFAULT AS IDENTITY NOT NULL,
    customer_code VARCHAR2(20) NOT NULL,
    customer_type VARCHAR2(30) DEFAULT 'Individual' NOT NULL,
    district_id   NUMBER(10) NOT NULL
) TABLESPACE eventrental_data;

-- 7. EQUIPMENT (Child of CATEGORY, SUPPLIER)
CREATE TABLE equipment (
    equipment_id        NUMBER(10) GENERATED BY DEFAULT AS IDENTITY NOT NULL,
    item_code           VARCHAR2(20) NOT NULL,
    item_name           VARCHAR2(100) NOT NULL,
    stock_owned         NUMBER(8) DEFAULT 0 NOT NULL,
    standard_daily_rate NUMBER(12,2) NOT NULL,
    category_id         NUMBER(10) NOT NULL,
    supplier_id         NUMBER(10) NULL
) TABLESPACE eventrental_data;

-- 8. RESERVATION (Child of CUSTOMER, EVENT_TYPE, STAFF)
CREATE TABLE reservation (
    reservation_id   NUMBER(10) GENERATED BY DEFAULT AS IDENTITY NOT NULL,
    booking_ref      VARCHAR2(30) NOT NULL,
    booking_date     DATE DEFAULT SYSDATE NOT NULL,
    event_start_date DATE NOT NULL,
    event_end_date   DATE NOT NULL,
    venue            VARCHAR2(120) NULL,
    status           VARCHAR2(20) DEFAULT 'Pending' NOT NULL,
    customer_id      NUMBER(10) NOT NULL,
    event_type_id    NUMBER(10) NOT NULL,
    staff_id         NUMBER(10) NOT NULL
) TABLESPACE eventrental_data;

-- 9. RESERVATION_ITEM (Junction: Child of RESERVATION, EQUIPMENT)
CREATE TABLE reservation_item (
    reservation_item_id NUMBER(10) GENERATED BY DEFAULT AS IDENTITY NOT NULL,
    reservation_id      NUMBER(10) NOT NULL,
    equipment_id        NUMBER(10) NOT NULL,
    quantity            NUMBER(8) NOT NULL,
    agreed_daily_rate   NUMBER(12,2) NOT NULL
) TABLESPACE eventrental_data;

-- 10. PAYMENT (Child of RESERVATION)
CREATE TABLE payment (
    payment_id     NUMBER(10) GENERATED BY DEFAULT AS IDENTITY NOT NULL,
    reservation_id NUMBER(10) NOT NULL,
    payment_type   VARCHAR2(20) NOT NULL,
    payment_date   DATE DEFAULT SYSDATE NOT NULL,
    amount         NUMBER(12,2) NOT NULL,
    payment_method VARCHAR2(30) NOT NULL
) TABLESPACE eventrental_data;

-- 11. RETURN_RECORD (Child of RESERVATION_ITEM, STAFF)
CREATE TABLE return_record (
    return_id           NUMBER(10) GENERATED BY DEFAULT AS IDENTITY NOT NULL,
    reservation_item_id NUMBER(10) NOT NULL,
    staff_id            NUMBER(10) NOT NULL,
    return_date         DATE NOT NULL,
    qty_returned        NUMBER(8) DEFAULT 0 NOT NULL,
    qty_damaged         NUMBER(8) DEFAULT 0 NOT NULL,
    qty_missing         NUMBER(8) DEFAULT 0 NOT NULL,
    damage_charge       NUMBER(12,2) DEFAULT 0 NULL
) TABLESPACE eventrental_data;


-- ===================================================================
-- Name    : Kayitesi Annet
-- Student : 29077
-- Group   : B
-- Project : Event Equipment Rental and Reservation Management System
-- File    : 02_constraints.sql (Phase IV - Tasks 3 & 4)
-- ===================================================================

-- PRIMARY KEYS
ALTER TABLE district         ADD CONSTRAINT pk_district         PRIMARY KEY (district_id);
ALTER TABLE event_type       ADD CONSTRAINT pk_event_type       PRIMARY KEY (event_type_id);
ALTER TABLE staff            ADD CONSTRAINT pk_staff            PRIMARY KEY (staff_id);
ALTER TABLE category         ADD CONSTRAINT pk_category         PRIMARY KEY (category_id);
ALTER TABLE supplier         ADD CONSTRAINT pk_supplier         PRIMARY KEY (supplier_id);
ALTER TABLE customer         ADD CONSTRAINT pk_customer         PRIMARY KEY (customer_id);
ALTER TABLE equipment        ADD CONSTRAINT pk_equipment        PRIMARY KEY (equipment_id);
ALTER TABLE reservation      ADD CONSTRAINT pk_reservation      PRIMARY KEY (reservation_id);
ALTER TABLE reservation_item ADD CONSTRAINT pk_reservation_item PRIMARY KEY (reservation_item_id);
ALTER TABLE payment          ADD CONSTRAINT pk_payment          PRIMARY KEY (payment_id);
ALTER TABLE return_record    ADD CONSTRAINT pk_return_record    PRIMARY KEY (return_id);

-- UNIQUE CONSTRAINTS
ALTER TABLE district         ADD CONSTRAINT uq_district_name         UNIQUE (district_name);
ALTER TABLE event_type       ADD CONSTRAINT uq_event_type_name       UNIQUE (type_name);
ALTER TABLE staff            ADD CONSTRAINT uq_staff_code            UNIQUE (staff_code);
ALTER TABLE category         ADD CONSTRAINT uq_category_name         UNIQUE (category_name);
ALTER TABLE supplier         ADD CONSTRAINT uq_supplier_name         UNIQUE (supplier_name);
ALTER TABLE customer         ADD CONSTRAINT uq_customer_code         UNIQUE (customer_code);
ALTER TABLE equipment        ADD CONSTRAINT uq_equipment_item_code   UNIQUE (item_code);
ALTER TABLE reservation      ADD CONSTRAINT uq_reservation_ref       UNIQUE (booking_ref);
ALTER TABLE reservation_item ADD CONSTRAINT uq_res_item_pair         UNIQUE (reservation_id, equipment_id);
ALTER TABLE return_record    ADD CONSTRAINT uq_return_res_item_id    UNIQUE (reservation_item_id);

-- FOREIGN KEYS (with ON DELETE CASCADE, ON DELETE SET NULL, and NO ACTION)
ALTER TABLE customer
    ADD CONSTRAINT fk_customer_district FOREIGN KEY (district_id)
    REFERENCES district (district_id); -- NO ACTION

ALTER TABLE equipment
    ADD CONSTRAINT fk_equipment_category FOREIGN KEY (category_id)
    REFERENCES category (category_id); -- NO ACTION

ALTER TABLE equipment
    ADD CONSTRAINT fk_equipment_supplier FOREIGN KEY (supplier_id)
    REFERENCES supplier (supplier_id) ON DELETE SET NULL;

ALTER TABLE reservation
    ADD CONSTRAINT fk_reservation_customer FOREIGN KEY (customer_id)
    REFERENCES customer (customer_id); -- NO ACTION

ALTER TABLE reservation
    ADD CONSTRAINT fk_reservation_event_type FOREIGN KEY (event_type_id)
    REFERENCES event_type (event_type_id); -- NO ACTION

ALTER TABLE reservation
    ADD CONSTRAINT fk_reservation_staff FOREIGN KEY (staff_id)
    REFERENCES staff (staff_id); -- NO ACTION

ALTER TABLE reservation_item
    ADD CONSTRAINT fk_res_item_reservation FOREIGN KEY (reservation_id)
    REFERENCES reservation (reservation_id) ON DELETE CASCADE;

ALTER TABLE reservation_item
    ADD CONSTRAINT fk_res_item_equipment FOREIGN KEY (equipment_id)
    REFERENCES equipment (equipment_id); -- NO ACTION

ALTER TABLE payment
    ADD CONSTRAINT fk_payment_reservation FOREIGN KEY (reservation_id)
    REFERENCES reservation (reservation_id) ON DELETE CASCADE;

ALTER TABLE return_record
    ADD CONSTRAINT fk_return_res_item FOREIGN KEY (reservation_item_id)
    REFERENCES reservation_item (reservation_item_id) ON DELETE CASCADE;

ALTER TABLE return_record
    ADD CONSTRAINT fk_return_staff FOREIGN KEY (staff_id)
    REFERENCES staff (staff_id); -- NO ACTION

-- CHECK CONSTRAINTS
ALTER TABLE staff
    ADD CONSTRAINT ck_staff_role
    CHECK (staff_role IN ('Rental Clerk', 'Warehouse Staff', 'Manager'));

ALTER TABLE customer
    ADD CONSTRAINT ck_customer_type
    CHECK (customer_type IN ('Individual', 'Company', 'Church', 'School', 'NGO'));

ALTER TABLE equipment
    ADD CONSTRAINT ck_equipment_stock
    CHECK (stock_owned >= 0);

ALTER TABLE equipment
    ADD CONSTRAINT ck_equipment_daily_rate
    CHECK (standard_daily_rate > 0);

ALTER TABLE reservation
    ADD CONSTRAINT ck_reservation_dates
    CHECK (event_end_date >= event_start_date);

ALTER TABLE reservation
    ADD CONSTRAINT ck_reservation_status
    CHECK (status IN ('Pending', 'Confirmed', 'Issued', 'Closed', 'Cancelled'));

ALTER TABLE reservation_item
    ADD CONSTRAINT ck_res_item_qty
    CHECK (quantity > 0);

ALTER TABLE reservation_item
    ADD CONSTRAINT ck_res_item_rate
    CHECK (agreed_daily_rate > 0);

ALTER TABLE payment
    ADD CONSTRAINT ck_payment_type
    CHECK (payment_type IN ('Deposit', 'Final', 'Damage charge'));

ALTER TABLE payment
    ADD CONSTRAINT ck_payment_amount
    CHECK (amount > 0);

ALTER TABLE payment
    ADD CONSTRAINT ck_payment_method
    CHECK (payment_method IN ('Cash', 'Mobile Money', 'Bank'));

ALTER TABLE return_record
    ADD CONSTRAINT ck_return_quantities
    CHECK (qty_returned >= 0 AND qty_damaged >= 0 AND qty_missing >= 0);

ALTER TABLE return_record
    ADD CONSTRAINT ck_return_damage_charge
    CHECK (damage_charge >= 0);

-- VERIFY ALL CONSTRAINTS ARE ENABLED & VALIDATED
SELECT constraint_name, constraint_type, table_name, status, validated
FROM   user_constraints
WHERE  constraint_name NOT LIKE 'SYS_%'
ORDER  BY table_name, constraint_type, constraint_name;


-- ===================================================================
-- Name    : Kayitesi Annet
-- Student : 29077
-- Group   : B
-- Project : Event Equipment Rental and Reservation Management System
-- File    : 03_indexes.sql (Phase IV - Task 5)
-- ===================================================================

-- STEP A: Execution Plan BEFORE adding index on reservation(event_start_date, status)
EXPLAIN PLAN FOR
SELECT booking_ref, venue, status
FROM   reservation
WHERE  event_start_date >= DATE '2026-01-01'
AND    status = 'Confirmed';

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- STEP B: Foreign Key Indexes (prevent full table locks on parent DELETE/UPDATE and speed up JOINs)
CREATE INDEX idx_customer_district_id     ON customer(district_id)            TABLESPACE eventrental_idx;
CREATE INDEX idx_equipment_category_id    ON equipment(category_id)           TABLESPACE eventrental_idx;
CREATE INDEX idx_equipment_supplier_id    ON equipment(supplier_id)           TABLESPACE eventrental_idx;
CREATE INDEX idx_reservation_customer_id  ON reservation(customer_id)         TABLESPACE eventrental_idx;
CREATE INDEX idx_reservation_event_type   ON reservation(event_type_id)       TABLESPACE eventrental_idx;
CREATE INDEX idx_reservation_staff_id     ON reservation(staff_id)            TABLESPACE eventrental_idx;
CREATE INDEX idx_res_item_reservation_id  ON reservation_item(reservation_id) TABLESPACE eventrental_idx;
CREATE INDEX idx_res_item_equipment_id    ON reservation_item(equipment_id)   TABLESPACE eventrental_idx;
CREATE INDEX idx_payment_reservation_id   ON payment(reservation_id)          TABLESPACE eventrental_idx;
CREATE INDEX idx_return_staff_id          ON return_record(staff_id)          TABLESPACE eventrental_idx;
-- Note: return_record(reservation_item_id) already has a unique index via uq_return_res_item_id

-- STEP C: Composite Index (speeds up filtering upcoming reservations by date and status)
CREATE INDEX idx_res_date_status ON reservation(event_start_date, status) TABLESPACE eventrental_idx;

-- STEP D: Function-Based Index (speeds up case-insensitive searches on equipment names)
CREATE INDEX idx_equipment_upper_name ON equipment(UPPER(item_name)) TABLESPACE eventrental_idx;

-- STEP E: Execution Plan AFTER adding composite index (screenshot before vs after)
EXPLAIN PLAN FOR
SELECT booking_ref, venue, status
FROM   reservation
WHERE  event_start_date >= DATE '2026-01-01'
AND    status = 'Confirmed';

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Verify all indexes are in EVENTRENTAL_IDX
SELECT index_name, table_name, uniqueness, tablespace_name, status
FROM   user_indexes
WHERE  index_name LIKE 'IDX_%'
ORDER  BY table_name, index_name;


SELECT constraint_name, constraint_type, table_name, status, validated
FROM   user_constraints
WHERE  table_name IN ('DISTRICT','EVENT_TYPE','STAFF','CATEGORY','SUPPLIER','CUSTOMER','EQUIPMENT','RESERVATION','RESERVATION_ITEM','PAYMENT','RETURN_RECORD')
ORDER  BY table_name, constraint_type, constraint_name;

-- ===================================================================
-- Name    : Kayitesi Annet
-- Student : 29077
-- Group   : B
-- Project : Event Equipment Rental and Reservation Management System
-- File    : 08_constraint_tests.sql (Phase IV - Task 3)
-- ===================================================================

-- Setup 1 valid parent row so we can test UNIQUE, FK, and CHECK violations
INSERT INTO district (district_id, district_name) VALUES (999, 'Gasabo');
COMMIT;

-- 1. PRIMARY KEY violation (ORA-00001: unique constraint PK_DISTRICT violated)
INSERT INTO district (district_id, district_name) VALUES (999, 'Kicukiro');

-- 2. UNIQUE violation (ORA-00001: unique constraint UQ_DISTRICT_NAME violated)
INSERT INTO district (district_id, district_name) VALUES (998, 'Gasabo');

-- 3. NOT NULL violation (ORA-01400: cannot insert NULL into DISTRICT_NAME)
INSERT INTO district (district_id, district_name) VALUES (997, NULL);

-- 4. FOREIGN KEY violation (ORA-02291: parent key not found - district 8888 does not exist)
INSERT INTO customer (customer_code, customer_type, district_id)
VALUES ('C999', 'Individual', 8888);

-- 5. CHECK violation (ORA-02290: check constraint CK_CUSTOMER_TYPE violated)
INSERT INTO customer (customer_code, customer_type, district_id)
VALUES ('C999', 'InvalidType', 999);

-- Cleanup test row
DELETE FROM district WHERE district_id = 999;
COMMIT;

-- ===================================================================
-- Name    : Kayitesi Annet
-- Student : 29077
-- Group   : B
-- Project : Event Equipment Rental and Reservation Management System
-- File    : 09_cascade_tests.sql (Phase IV - Task 4)
-- ===================================================================

-- Setup test data
INSERT INTO district (district_id, district_name) VALUES (901, 'Nyarugenge');
INSERT INTO event_type (event_type_id, type_name) VALUES (901, 'Wedding');
INSERT INTO staff (staff_id, staff_code, staff_role) VALUES (901, 'S99', 'Rental Clerk');
INSERT INTO category (category_id, category_name) VALUES (901, 'Tents');
INSERT INTO supplier (supplier_id, supplier_name) VALUES (901, 'Kigali Tents Ltd');

INSERT INTO customer (customer_id, customer_code, customer_type, district_id)
VALUES (901, 'C901', 'Company', 901);

INSERT INTO equipment (equipment_id, item_code, item_name, stock_owned, standard_daily_rate, category_id, supplier_id)
VALUES (901, 'E901', 'VIP Marquee Tent', 10, 50000, 901, 901);

INSERT INTO reservation (reservation_id, booking_ref, booking_date, event_start_date, event_end_date, status, customer_id, event_type_id, staff_id)
VALUES (901, 'B901', DATE '2026-05-01', DATE '2026-05-10', DATE '2026-05-12', 'Confirmed', 901, 901, 901);

INSERT INTO payment (payment_id, reservation_id, payment_type, payment_date, amount, payment_method)
VALUES (901, 901, 'Deposit', DATE '2026-05-01', 50000, 'Mobile Money');
COMMIT;

-- TEST 1: NO ACTION (Must FAIL with ORA-02292 because customer 901 has a reservation)
DELETE FROM customer WHERE customer_id = 901;

-- TEST 2: ON DELETE SET NULL (Deleting supplier 901 sets equipment.supplier_id to NULL)
DELETE FROM supplier WHERE supplier_id = 901;
SELECT equipment_id, item_code, supplier_id FROM equipment WHERE equipment_id = 901;

-- TEST 3: ON DELETE CASCADE (Deleting reservation 901 automatically deletes payment 901)
DELETE FROM reservation WHERE reservation_id = 901;
SELECT COUNT(*) AS remaining_payments FROM payment WHERE reservation_id = 901;

-- Cleanup remaining test rows
DELETE FROM equipment WHERE equipment_id = 901;
DELETE FROM customer WHERE customer_id = 901;
DELETE FROM category WHERE category_id = 901;
DELETE FROM staff WHERE staff_id = 901;
DELETE FROM event_type WHERE event_type_id = 901;
DELETE FROM district WHERE district_id = 901;
COMMIT;


-- ===================================================================
-- Name    : Kayitesi Annet
-- Student : 29077
-- Group   : B
-- Project : Event Equipment Rental and Reservation Management System
-- File    : 05_staging_load.sql (Phase IV - Task 7)
-- ===================================================================

CREATE TABLE stg_event_rental (
    booking_id           VARCHAR2(100),
    booking_date         VARCHAR2(100),
    event_start_date     VARCHAR2(100),
    event_end_date       VARCHAR2(100),
    event_type           VARCHAR2(100),
    venue                VARCHAR2(200),
    customer_code        VARCHAR2(100),
    customer_type        VARCHAR2(100),
    customer_district    VARCHAR2(100),
    staff_code           VARCHAR2(100),
    staff_role           VARCHAR2(100),
    item_code            VARCHAR2(100),
    item_name            VARCHAR2(200),
    category             VARCHAR2(100),
    supplier             VARCHAR2(150),
    stock_owned          VARCHAR2(100),
    quantity             VARCHAR2(100),
    daily_rate           VARCHAR2(100),
    deposit_date         VARCHAR2(100),
    deposit_amount       VARCHAR2(100),
    final_payment_date   VARCHAR2(100),
    final_payment_amount VARCHAR2(100),
    payment_method       VARCHAR2(100),
    return_date          VARCHAR2(100),
    qty_returned         VARCHAR2(100),
    qty_damaged          VARCHAR2(100),
    qty_missing          VARCHAR2(100),
    damage_charge        VARCHAR2(100),
    booking_status       VARCHAR2(100)
) TABLESPACE eventrental_data;


SELECT COUNT(*) AS raw_staging_rows FROM stg_event_rental;

-- ===================================================================
-- Name    : Kayitesi Annet
-- Student : 29077
-- Group   : B
-- Project : Event Equipment Rental and Reservation Management System
-- File    : 06_clean.sql (Phase IV - Task 8)
-- ===================================================================

-- 1. Trim leading/trailing spaces across key text fields
UPDATE stg_event_rental
SET    booking_id        = TRIM(booking_id),
       event_type        = INITCAP(TRIM(event_type)),
       venue             = TRIM(venue),
       customer_code     = UPPER(TRIM(customer_code)),
       customer_type     = INITCAP(TRIM(customer_type)),
       customer_district = INITCAP(TRIM(customer_district)),
       staff_code        = UPPER(TRIM(staff_code)),
       staff_role        = INITCAP(TRIM(staff_role)),
       item_code         = UPPER(TRIM(item_code)),
       item_name         = TRIM(item_name),
       category          = INITCAP(TRIM(category)),
       supplier          = TRIM(supplier),
       payment_method    = INITCAP(TRIM(payment_method)),
       booking_status    = INITCAP(TRIM(booking_status));

-- 2. Standardize Customer Types to match ck_customer_type ('Individual','Company','Church','School','NGO')
UPDATE stg_event_rental
SET    customer_type = 'NGO'
WHERE  UPPER(customer_type) IN ('Ngo', 'N.G.O', 'Non-Profit');

UPDATE stg_event_rental
SET    customer_type = 'Individual'
WHERE  customer_type IS NULL
   OR  customer_type NOT IN ('Individual', 'Company', 'Church', 'School', 'NGO');

-- 3. Standardize Staff Roles to match ck_staff_role ('Rental Clerk','Warehouse Staff','Manager')
UPDATE stg_event_rental
SET    staff_role = 'Rental Clerk'
WHERE  staff_role IS NULL
   OR  staff_role NOT IN ('Rental Clerk', 'Warehouse Staff', 'Manager');

-- 4. Standardize Payment Methods to match ck_payment_method ('Cash','Mobile Money','Bank')
UPDATE stg_event_rental
SET    payment_method = 'Mobile Money'
WHERE  UPPER(payment_method) IN ('MOMO', 'MTN MOMO', 'AIRTEL MONEY', 'MOBILE MONEY');

UPDATE stg_event_rental
SET    payment_method = 'Cash'
WHERE  payment_method IS NULL
   OR  payment_method NOT IN ('Cash', 'Mobile Money', 'Bank');

-- 5. Standardize Booking Status to match ck_reservation_status ('Pending','Confirmed','Issued','Closed','Cancelled')
UPDATE stg_event_rental
SET    booking_status = 'Confirmed'
WHERE  booking_status IS NULL
   OR  booking_status NOT IN ('Pending', 'Confirmed', 'Issued', 'Closed', 'Cancelled');

-- 6. Strip currency labels ('RWF') and commas from numeric columns
UPDATE stg_event_rental
SET    stock_owned          = REGEXP_REPLACE(stock_owned, '[^0-9.]', ''),
       quantity             = REGEXP_REPLACE(quantity, '[^0-9.]', ''),
       daily_rate           = REGEXP_REPLACE(daily_rate, '[^0-9.]', ''),
       deposit_amount       = REGEXP_REPLACE(deposit_amount, '[^0-9.]', ''),
       final_payment_amount = REGEXP_REPLACE(final_payment_amount, '[^0-9.]', ''),
       qty_returned         = NVL(REGEXP_REPLACE(qty_returned, '[^0-9.]', ''), '0'),
       qty_damaged          = NVL(REGEXP_REPLACE(qty_damaged, '[^0-9.]', ''), '0'),
       qty_missing          = NVL(REGEXP_REPLACE(qty_missing, '[^0-9.]', ''), '0'),
       damage_charge        = NVL(REGEXP_REPLACE(damage_charge, '[^0-9.]', ''), '0');

-- 7. Normalize common non-ISO date formats (DD/MM/YYYY -> YYYY-MM-DD)
UPDATE stg_event_rental
SET    booking_date       = TO_CHAR(TO_DATE(booking_date, 'DD/MM/YYYY'), 'YYYY-MM-DD')
WHERE  REGEXP_LIKE(booking_date, '^\d{2}/\d{2}/\d{4}$');

UPDATE stg_event_rental
SET    event_start_date   = TO_CHAR(TO_DATE(event_start_date, 'DD/MM/YYYY'), 'YYYY-MM-DD')
WHERE  REGEXP_LIKE(event_start_date, '^\d{2}/\d{2}/\d{4}$');

UPDATE stg_event_rental
SET    event_end_date     = TO_CHAR(TO_DATE(event_end_date, 'DD/MM/YYYY'), 'YYYY-MM-DD')
WHERE  REGEXP_LIKE(event_end_date, '^\d{2}/\d{2}/\d{4}$');

UPDATE stg_event_rental
SET    deposit_date       = TO_CHAR(TO_DATE(deposit_date, 'DD/MM/YYYY'), 'YYYY-MM-DD')
WHERE  REGEXP_LIKE(deposit_date, '^\d{2}/\d{2}/\d{4}$');

UPDATE stg_event_rental
SET    final_payment_date = TO_CHAR(TO_DATE(final_payment_date, 'DD/MM/YYYY'), 'YYYY-MM-DD')
WHERE  REGEXP_LIKE(final_payment_date, '^\d{2}/\d{2}/\d{4}$');

UPDATE stg_event_rental
SET    return_date        = TO_CHAR(TO_DATE(return_date, 'DD/MM/YYYY'), 'YYYY-MM-DD')
WHERE  REGEXP_LIKE(return_date, '^\d{2}/\d{2}/\d{4}$');

-- 8. Remove exact duplicate (booking_id, item_code) pairs keeping the first occurrence
DELETE FROM stg_event_rental a
WHERE  ROWID > (
    SELECT MIN(ROWID)
    FROM   stg_event_rental b
    WHERE  b.booking_id = a.booking_id
    AND    b.item_code  = a.item_code
);

COMMIT;

SELECT COUNT(*) AS clean_staging_rows FROM stg_event_rental;



-- ===================================================================
-- Name    : Kayitesi Annet
-- Student : 29077
-- Group   : B
-- Project : Event Equipment Rental and Reservation Management System
-- File    : 07_load_tables.sql (Phase IV - Task 9)
-- ===================================================================

-- 1. DISTRICT
INSERT INTO district (district_name)
SELECT DISTINCT NVL(customer_district, 'Unknown')
FROM   stg_event_rental
WHERE  NVL(customer_district, 'Unknown') NOT IN (SELECT district_name FROM district);

-- 2. EVENT_TYPE
INSERT INTO event_type (type_name)
SELECT DISTINCT NVL(event_type, 'General Event')
FROM   stg_event_rental
WHERE  NVL(event_type, 'General Event') NOT IN (SELECT type_name FROM event_type);

-- 3. STAFF
INSERT INTO staff (staff_code, staff_role)
SELECT staff_code, MIN(staff_role)
FROM   stg_event_rental
WHERE  staff_code IS NOT NULL
AND    staff_code NOT IN (SELECT staff_code FROM staff)
GROUP  BY staff_code;

-- 4. CATEGORY
INSERT INTO category (category_name)
SELECT DISTINCT NVL(category, 'General Equipment')
FROM   stg_event_rental
WHERE  NVL(category, 'General Equipment') NOT IN (SELECT category_name FROM category);

-- 5. SUPPLIER (skip blanks since blank = owned outright)
INSERT INTO supplier (supplier_name)
SELECT DISTINCT supplier
FROM   stg_event_rental
WHERE  supplier IS NOT NULL
AND    LOWER(supplier) NOT IN ('na', 'n/a', 'none', 'null', '-')
AND    supplier NOT IN (SELECT supplier_name FROM supplier);

-- 6. CUSTOMER
INSERT INTO customer (customer_code, customer_type, district_id)
SELECT s.customer_code,
       MIN(s.customer_type),
       MIN(d.district_id)
FROM   stg_event_rental s
JOIN   district d ON d.district_name = NVL(s.customer_district, 'Unknown')
WHERE  s.customer_code IS NOT NULL
AND    s.customer_code NOT IN (SELECT customer_code FROM customer)
GROUP  BY s.customer_code;

-- 7. EQUIPMENT
INSERT INTO equipment (item_code, item_name, stock_owned, standard_daily_rate, category_id, supplier_id)
SELECT s.item_code,
       MIN(s.item_name),
       MAX(TO_NUMBER(NVL(s.stock_owned, '10'))),
       MAX(TO_NUMBER(NVL(s.daily_rate, '1000'))),
       MIN(c.category_id),
       MIN(sup.supplier_id)
FROM   stg_event_rental s
JOIN   category c       ON c.category_name = NVL(s.category, 'General Equipment')
LEFT JOIN supplier sup  ON sup.supplier_name = s.supplier
WHERE  s.item_code IS NOT NULL
AND    s.item_code NOT IN (SELECT item_code FROM equipment)
GROUP  BY s.item_code;

-- 8. RESERVATION
INSERT INTO reservation (booking_ref, booking_date, event_start_date, event_end_date, venue, status, customer_id, event_type_id, staff_id)
SELECT s.booking_id,
       MIN(TO_DATE(NVL(s.booking_date, s.event_start_date), 'YYYY-MM-DD')),
       MIN(TO_DATE(s.event_start_date, 'YYYY-MM-DD')),
       MAX(TO_DATE(NVL(s.event_end_date, s.event_start_date), 'YYYY-MM-DD')),
       MIN(s.venue),
       MIN(s.booking_status),
       MIN(c.customer_id),
       MIN(et.event_type_id),
       MIN(st.staff_id)
FROM   stg_event_rental s
JOIN   customer c    ON c.customer_code = s.customer_code
JOIN   event_type et ON et.type_name = NVL(s.event_type, 'General Event')
JOIN   staff st      ON st.staff_code = s.staff_code
WHERE  s.booking_id IS NOT NULL
AND    s.booking_id NOT IN (SELECT booking_ref FROM reservation)
GROUP  BY s.booking_id;

-- 9. RESERVATION_ITEM (Junction table)
INSERT INTO reservation_item (reservation_id, equipment_id, quantity, agreed_daily_rate)
SELECT r.reservation_id,
       e.equipment_id,
       TO_NUMBER(s.quantity),
       TO_NUMBER(s.daily_rate)
FROM   stg_event_rental s
JOIN   reservation r ON r.booking_ref = s.booking_id
JOIN   equipment e   ON e.item_code = s.item_code
WHERE  TO_NUMBER(s.quantity) > 0
AND    TO_NUMBER(s.daily_rate) > 0;

-- 10A. PAYMENT (Deposit rows)
INSERT INTO payment (reservation_id, payment_type, payment_date, amount, payment_method)
SELECT DISTINCT
       r.reservation_id,
       'Deposit',
       TO_DATE(NVL(s.deposit_date, s.booking_date), 'YYYY-MM-DD'),
       TO_NUMBER(s.deposit_amount),
       s.payment_method
FROM   stg_event_rental s
JOIN   reservation r ON r.booking_ref = s.booking_id
WHERE  s.deposit_amount IS NOT NULL
AND    TO_NUMBER(s.deposit_amount) > 0;

-- 10B. PAYMENT (Final payment rows)
INSERT INTO payment (reservation_id, payment_type, payment_date, amount, payment_method)
SELECT DISTINCT
       r.reservation_id,
       'Final',
       TO_DATE(NVL(s.final_payment_date, s.event_end_date), 'YYYY-MM-DD'),
       TO_NUMBER(s.final_payment_amount),
       s.payment_method
FROM   stg_event_rental s
JOIN   reservation r ON r.booking_ref = s.booking_id
WHERE  s.final_payment_amount IS NOT NULL
AND    TO_NUMBER(s.final_payment_amount) > 0;

-- 11. RETURN_RECORD (Only rows where return_date is present)
INSERT INTO return_record (reservation_item_id, staff_id, return_date, qty_returned, qty_damaged, qty_missing, damage_charge)
SELECT ri.reservation_item_id,
       r.staff_id,
       TO_DATE(s.return_date, 'YYYY-MM-DD'),
       TO_NUMBER(NVL(s.qty_returned, '0')),
       TO_NUMBER(NVL(s.qty_damaged, '0')),
       TO_NUMBER(NVL(s.qty_missing, '0')),
       TO_NUMBER(NVL(s.damage_charge, '0'))
FROM   stg_event_rental s
JOIN   reservation r       ON r.booking_ref = s.booking_id
JOIN   equipment e         ON e.item_code = s.item_code
JOIN   reservation_item ri ON ri.reservation_id = r.reservation_id AND ri.equipment_id = e.equipment_id
WHERE  s.return_date IS NOT NULL;

COMMIT;




-- ===================================================================
-- Name    : Kayitesi Annet
-- Student : 29077
-- Group   : B
-- Project : Event Equipment Rental and Reservation Management System
-- File    : 10_validation.sql (Phase IV - Task 10)
-- ===================================================================

-- 1. Confirm PDB context and timestamp
SELECT USER AS connected_user,
       SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name,
       TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS validated_at
FROM   dual;

-- 2. Compare row counts across Staging and all 11 3NF tables
SELECT 'STG_EVENT_RENTAL' AS table_name, COUNT(*) AS row_count FROM stg_event_rental UNION ALL
SELECT 'DISTRICT',         COUNT(*) FROM district         UNION ALL
SELECT 'EVENT_TYPE',       COUNT(*) FROM event_type       UNION ALL
SELECT 'STAFF',            COUNT(*) FROM staff            UNION ALL
SELECT 'CATEGORY',         COUNT(*) FROM category         UNION ALL
SELECT 'SUPPLIER',         COUNT(*) FROM supplier         UNION ALL
SELECT 'CUSTOMER',         COUNT(*) FROM customer         UNION ALL
SELECT 'EQUIPMENT',        COUNT(*) FROM equipment        UNION ALL
SELECT 'RESERVATION',      COUNT(*) FROM reservation      UNION ALL
SELECT 'RESERVATION_ITEM', COUNT(*) FROM reservation_item UNION ALL
SELECT 'PAYMENT',          COUNT(*) FROM payment          UNION ALL
SELECT 'RETURN_RECORD',    COUNT(*) FROM return_record;

-- 3. Orphan check (every count must be 0)
SELECT (SELECT COUNT(*) FROM customer WHERE district_id NOT IN (SELECT district_id FROM district)) AS orphan_customers,
       (SELECT COUNT(*) FROM reservation WHERE customer_id NOT IN (SELECT customer_id FROM customer)) AS orphan_reservations,
       (SELECT COUNT(*) FROM reservation_item WHERE reservation_id NOT IN (SELECT reservation_id FROM reservation)) AS orphan_res_items,
       (SELECT COUNT(*) FROM payment WHERE reservation_id NOT IN (SELECT reservation_id FROM reservation)) AS orphan_payments,
       (SELECT COUNT(*) FROM return_record WHERE reservation_item_id NOT IN (SELECT reservation_item_id FROM reservation_item)) AS orphan_returns
FROM   dual;

-- 4. Confirm all project constraints are ENABLED and VALIDATED
SELECT constraint_name, constraint_type, table_name, status, validated
FROM   user_constraints
WHERE  table_name IN ('DISTRICT','EVENT_TYPE','STAFF','CATEGORY','SUPPLIER','CUSTOMER','EQUIPMENT','RESERVATION','RESERVATION_ITEM','PAYMENT','RETURN_RECORD')
ORDER  BY table_name, constraint_type;

-- 5. Test JOIN + GROUP BY: Revenue and total bookings by Rwandan District
SELECT d.district_name,
       COUNT(DISTINCT r.reservation_id) AS total_bookings,
       SUM(p.amount)                    AS total_paid_rwf
FROM   district d
JOIN   customer c    ON c.district_id = d.district_id
JOIN   reservation r ON r.customer_id = c.customer_id
JOIN   payment p     ON p.reservation_id = r.reservation_id
GROUP  BY d.district_name
ORDER  BY total_paid_rwf DESC;

-- 6. Test SUBQUERY: Equipment items priced above the average daily rate
SELECT item_code, item_name, standard_daily_rate
FROM   equipment
WHERE  standard_daily_rate > (SELECT AVG(standard_daily_rate) FROM equipment)
ORDER  BY standard_daily_rate DESC;

-- 7. Test all 3 Views
SELECT * FROM vw_reservation_details FETCH FIRST 10 ROWS ONLY;
SELECT * FROM vw_category_revenue_summary;
SELECT * FROM vw_payment_audit_readonly FETCH FIRST 10 ROWS ONLY;


-- ===================================================================
-- Name    : Kayitesi Annet
-- Student : 29077
-- Group   : B
-- Project : Event Equipment Rental and Reservation Management System
-- File    : 04_views.sql (Phase IV - Task 6)
-- ===================================================================

-- 1. REPORTING VIEW: Joins Reservation, Customer, District, Event Type, Staff, and Items
CREATE OR REPLACE VIEW vw_reservation_details AS
SELECT r.reservation_id,
       r.booking_ref,
       r.booking_date,
       r.event_start_date,
       r.event_end_date,
       et.type_name        AS event_type,
       r.venue,
       r.status,
       c.customer_code,
       c.customer_type,
       d.district_name     AS customer_district,
       s.staff_code        AS handled_by,
       e.item_code,
       e.item_name,
       ri.quantity,
       ri.agreed_daily_rate,
       (ri.quantity * ri.agreed_daily_rate * ((r.event_end_date - r.event_start_date) + 1)) AS line_total_rwf
FROM   reservation r
JOIN   customer c          ON c.customer_id = r.customer_id
JOIN   district d          ON d.district_id = c.district_id
JOIN   event_type et       ON et.event_type_id = r.event_type_id
JOIN   staff s             ON s.staff_id = r.staff_id
JOIN   reservation_item ri ON ri.reservation_id = r.reservation_id
JOIN   equipment e         ON e.equipment_id = ri.equipment_id;

-- 2. SUMMARY VIEW (GROUP BY): Total units rented and revenue generated per equipment category
CREATE OR REPLACE VIEW vw_category_revenue_summary AS
SELECT cat.category_name,
       COUNT(DISTINCT ri.reservation_id) AS total_bookings,
       SUM(ri.quantity)                  AS total_units_rented,
       SUM(ri.quantity * ri.agreed_daily_rate * ((r.event_end_date - r.event_start_date) + 1)) AS gross_revenue_rwf
FROM   category cat
JOIN   equipment e         ON e.category_id = cat.category_id
JOIN   reservation_item ri ON ri.equipment_id = e.equipment_id
JOIN   reservation r       ON r.reservation_id = ri.reservation_id
WHERE  r.status <> 'Cancelled'
GROUP  BY cat.category_name;

-- 3. PROTECTED VIEW (WITH READ ONLY): Protects financial audit totals from accidental DML edits
CREATE OR REPLACE VIEW vw_payment_audit_readonly AS
SELECT p.payment_id,
       r.booking_ref,
       c.customer_code,
       p.payment_type,
       p.payment_date,
       p.amount AS amount_rwf,
       p.payment_method
FROM   payment p
JOIN   reservation r ON r.reservation_id = p.reservation_id
JOIN   customer c    ON c.customer_id = r.customer_id
WITH READ ONLY;



-- ===================================================================
-- Name    : Kayitesi Annet
-- Student : 29077
-- Group   : B
-- Project : Event Equipment Rental and Reservation Management System
-- Phase V : Standalone Functions (01_fn_reservation_total.sql .. 04_fn_lookup_customer_id.sql)
-- Run as  : ANNET_ADMIN connected to PDB b_29077_annet_eventrental_db
-- ===================================================================

-- 1. CALCULATION FUNCTION: Total rental cost (RWF) for a reservation
CREATE OR REPLACE FUNCTION fn_reservation_total (
    p_reservation_id IN reservation.reservation_id%TYPE
) RETURN NUMBER IS
    v_days       NUMBER;
    v_items_sum  NUMBER(12,2);
    v_dummy      NUMBER;
BEGIN
    -- Verify reservation exists (raises NO_DATA_FOUND if missing)
    SELECT (event_end_date - event_start_date) + 1
    INTO   v_days
    FROM   reservation
    WHERE  reservation_id = p_reservation_id;

    SELECT NVL(SUM(quantity * agreed_daily_rate), 0)
    INTO   v_items_sum
    FROM   reservation_item
    WHERE  reservation_id = p_reservation_id;

    RETURN v_items_sum * v_days;
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(-20001, 'Reservation ID ' || p_reservation_id || ' does not exist.');
    WHEN OTHERS THEN
        RAISE_APPLICATION_ERROR(-20099, 'Error calculating reservation total: ' || SQLERRM);
END fn_reservation_total;
/

-- 2. CALCULATION FUNCTION: Remaining unpaid balance (RWF) for a reservation
CREATE OR REPLACE FUNCTION fn_reservation_balance (
    p_reservation_id IN reservation.reservation_id%TYPE
) RETURN NUMBER IS
    v_total_due  NUMBER(12,2);
    v_total_paid NUMBER(12,2);
    v_dmg_due    NUMBER(12,2);
BEGIN
    v_total_due := fn_reservation_total(p_reservation_id);

    SELECT NVL(SUM(rr.damage_charge), 0)
    INTO   v_dmg_due
    FROM   return_record rr
    JOIN   reservation_item ri ON ri.reservation_item_id = rr.reservation_item_id
    WHERE  ri.reservation_id = p_reservation_id;

    SELECT NVL(SUM(amount), 0)
    INTO   v_total_paid
    FROM   payment
    WHERE  reservation_id = p_reservation_id;

    RETURN (v_total_due + v_dmg_due) - v_total_paid;
EXCEPTION
    WHEN OTHERS THEN
        RAISE_APPLICATION_ERROR(-20002, 'Error calculating balance: ' || SQLERRM);
END fn_reservation_balance;
/

-- 3. VALIDATION FUNCTION: Checks if requested quantity is available on given dates (returns 'Y' or 'N')
CREATE OR REPLACE FUNCTION fn_is_equipment_available (
    p_equipment_id IN equipment.equipment_id%TYPE,
    p_start_date   IN reservation.event_start_date%TYPE,
    p_end_date     IN reservation.event_end_date%TYPE,
    p_qty_needed   IN reservation_item.quantity%TYPE
) RETURN VARCHAR2 IS
    v_stock_owned   equipment.stock_owned%TYPE;
    v_qty_reserved  NUMBER := 0;
BEGIN
    IF p_qty_needed <= 0 OR p_end_date < p_start_date THEN
        RETURN 'N';
    END IF;

    SELECT stock_owned
    INTO   v_stock_owned
    FROM   equipment
    WHERE  equipment_id = p_equipment_id;

    SELECT NVL(SUM(ri.quantity), 0)
    INTO   v_qty_reserved
    FROM   reservation_item ri
    JOIN   reservation r ON r.reservation_id = ri.reservation_id
    WHERE  ri.equipment_id = p_equipment_id
    AND    r.status IN ('Pending', 'Confirmed', 'Issued')
    AND    r.event_start_date <= p_end_date
    AND    r.event_end_date   >= p_start_date;

    IF (v_stock_owned - v_qty_reserved) >= p_qty_needed THEN
        RETURN 'Y';
    ELSE
        RETURN 'N';
    END IF;
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(-20003, 'Equipment ID ' || p_equipment_id || ' not found.');
    WHEN OTHERS THEN
        RAISE_APPLICATION_ERROR(-20099, 'Availability check failed: ' || SQLERRM);
END fn_is_equipment_available;
/

-- 4. LOOKUP FUNCTION: Returns customer_id from natural customer_code
CREATE OR REPLACE FUNCTION fn_lookup_customer_id (
    p_customer_code IN customer.customer_code%TYPE
) RETURN customer.customer_id%TYPE IS
    v_customer_id customer.customer_id%TYPE;
BEGIN
    SELECT customer_id
    INTO   v_customer_id
    FROM   customer
    WHERE  UPPER(customer_code) = UPPER(TRIM(p_customer_code));

    RETURN v_customer_id;
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(-20004, 'Customer code "' || p_customer_code || '" not found.');
    WHEN TOO_MANY_ROWS THEN
        RAISE_APPLICATION_ERROR(-20005, 'Duplicate customer records found for "' || p_customer_code || '".');
END fn_lookup_customer_id;
/

-- Verify all 4 functions compiled with status = VALID
SELECT object_name, object_type, status
FROM   user_objects
WHERE  object_type = 'FUNCTION'
ORDER  BY object_name;




-- ===================================================================
-- Name    : Kayitesi Annet
-- Student : 29077
-- Group   : B
-- Project : Event Equipment Rental and Reservation Management System
-- Phase V : Standalone Procedures (01_prc_create_reservation.sql .. 04_prc_process_return.sql)
-- Run as  : ANNET_ADMIN connected to PDB b_29077_annet_eventrental_db
-- ===================================================================

-- 1. PROCEDURE (IN + OUT): Creates a new reservation header and returns its generated ID
CREATE OR REPLACE PROCEDURE prc_create_reservation (
    p_booking_ref      IN  reservation.booking_ref%TYPE,
    p_booking_date     IN  reservation.booking_date%TYPE,
    p_event_start_date IN  reservation.event_start_date%TYPE,
    p_event_end_date   IN  reservation.event_end_date%TYPE,
    p_venue            IN  reservation.venue%TYPE,
    p_customer_code    IN  customer.customer_code%TYPE,
    p_event_type_id    IN  reservation.event_type_id%TYPE,
    p_staff_id         IN  reservation.staff_id%TYPE,
    p_reservation_id   OUT reservation.reservation_id%TYPE
) IS
    v_customer_id customer.customer_id%TYPE;
    e_invalid_dates EXCEPTION;
BEGIN
    IF p_event_end_date < p_event_start_date OR p_booking_date > p_event_start_date THEN
        RAISE e_invalid_dates;
    END IF;

    -- Uses Lookup Function from Step 1
    v_customer_id := fn_lookup_customer_id(p_customer_code);

    INSERT INTO reservation (
        booking_ref, booking_date, event_start_date, event_end_date,
        venue, status, customer_id, event_type_id, staff_id
    ) VALUES (
        UPPER(TRIM(p_booking_ref)), p_booking_date, p_event_start_date, p_event_end_date,
        TRIM(p_venue), 'Pending', v_customer_id, p_event_type_id, p_staff_id
    ) RETURNING reservation_id INTO p_reservation_id;

EXCEPTION
    WHEN e_invalid_dates THEN
        RAISE_APPLICATION_ERROR(-20010, 'Invalid dates: booking_date <= event_start_date <= event_end_date is required.');
    WHEN DUP_VAL_ON_INDEX THEN
        RAISE_APPLICATION_ERROR(-20011, 'Booking reference "' || p_booking_ref || '" already exists.');
    WHEN OTHERS THEN
        RAISE_APPLICATION_ERROR(-20099, 'Failed to create reservation: ' || SQLERRM);
END prc_create_reservation;
/

-- 2. PROCEDURE (IN + IN OUT + SAVEPOINT): Validates stock, adds item line, and updates running total
CREATE OR REPLACE PROCEDURE prc_add_reservation_item (
    p_reservation_id IN     reservation.reservation_id%TYPE,
    p_equipment_id   IN     equipment.equipment_id%TYPE,
    p_quantity       IN     reservation_item.quantity%TYPE,
    p_running_total  IN OUT NUMBER
) IS
    v_start_date   reservation.event_start_date%TYPE;
    v_end_date     reservation.event_end_date%TYPE;
    v_status       reservation.status%TYPE;
    v_daily_rate   equipment.standard_daily_rate%TYPE;
    v_days         NUMBER;
    e_insufficient_stock EXCEPTION;
    e_closed_booking     EXCEPTION;
BEGIN
    SAVEPOINT sp_before_add_item;

    IF p_quantity <= 0 THEN
        RAISE_APPLICATION_ERROR(-20012, 'Quantity must be greater than zero.');
    END IF;

    SELECT event_start_date, event_end_date, status
    INTO   v_start_date, v_end_date, v_status
    FROM   reservation
    WHERE  reservation_id = p_reservation_id;

    IF v_status IN ('Closed', 'Cancelled') THEN
        RAISE e_closed_booking;
    END IF;

    IF fn_is_equipment_available(p_equipment_id, v_start_date, v_end_date, p_quantity) = 'N' THEN
        RAISE e_insufficient_stock;
    END IF;

    SELECT standard_daily_rate
    INTO   v_daily_rate
    FROM   equipment
    WHERE  equipment_id = p_equipment_id;

    INSERT INTO reservation_item (reservation_id, equipment_id, quantity, agreed_daily_rate)
    VALUES (p_reservation_id, p_equipment_id, p_quantity, v_daily_rate);

    v_days := (v_end_date - v_start_date) + 1;
    p_running_total := NVL(p_running_total, 0) + (p_quantity * v_daily_rate * v_days);

EXCEPTION
    WHEN NO_DATA_FOUND THEN
        ROLLBACK TO sp_before_add_item;
        RAISE_APPLICATION_ERROR(-20013, 'Reservation ID or Equipment ID not found.');
    WHEN e_closed_booking THEN
        ROLLBACK TO sp_before_add_item;
        RAISE_APPLICATION_ERROR(-20014, 'Cannot add items to a Closed or Cancelled reservation.');
    WHEN e_insufficient_stock THEN
        ROLLBACK TO sp_before_add_item;
        RAISE_APPLICATION_ERROR(-20015, 'Insufficient available stock for Equipment ID ' || p_equipment_id || ' on those dates.');
    WHEN DUP_VAL_ON_INDEX THEN
        ROLLBACK TO sp_before_add_item;
        RAISE_APPLICATION_ERROR(-20016, 'Equipment ID ' || p_equipment_id || ' is already listed on this reservation.');
    WHEN OTHERS THEN
        ROLLBACK TO sp_before_add_item;
        RAISE_APPLICATION_ERROR(-20099, 'Error adding reservation item: ' || SQLERRM);
END prc_add_reservation_item;
/

-- 3. PROCEDURE (IN + OUT): Records a payment, prevents overpayment, and returns remaining balance
CREATE OR REPLACE PROCEDURE prc_record_payment (
    p_reservation_id    IN  payment.reservation_id%TYPE,
    p_payment_type      IN  payment.payment_type%TYPE,
    p_payment_date      IN  payment.payment_date%TYPE,
    p_amount            IN  payment.amount%TYPE,
    p_payment_method    IN  payment.payment_method%TYPE,
    p_remaining_balance OUT NUMBER
) IS
    v_balance_before NUMBER(12,2);
    v_status         reservation.status%TYPE;
    e_overpayment    EXCEPTION;
BEGIN
    SAVEPOINT sp_before_payment;

    IF p_amount <= 0 THEN
        RAISE_APPLICATION_ERROR(-20017, 'Payment amount must be greater than zero.');
    END IF;

    SELECT status INTO v_status FROM reservation WHERE reservation_id = p_reservation_id;
    v_balance_before := fn_reservation_balance(p_reservation_id);

    IF p_amount > v_balance_before THEN
        RAISE e_overpayment;
    END IF;

    INSERT INTO payment (reservation_id, payment_type, payment_date, amount, payment_method)
    VALUES (p_reservation_id, p_payment_type, p_payment_date, p_amount, p_payment_method);

    -- Automatically confirm a Pending reservation when a Deposit is paid
    IF v_status = 'Pending' AND p_payment_type = 'Deposit' THEN
        UPDATE reservation SET status = 'Confirmed' WHERE reservation_id = p_reservation_id;
    END IF;

    p_remaining_balance := fn_reservation_balance(p_reservation_id);

EXCEPTION
    WHEN NO_DATA_FOUND THEN
        ROLLBACK TO sp_before_payment;
        RAISE_APPLICATION_ERROR(-20018, 'Reservation ID ' || p_reservation_id || ' does not exist.');
    WHEN e_overpayment THEN
        ROLLBACK TO sp_before_payment;
        RAISE_APPLICATION_ERROR(-20019, 'Payment (' || p_amount || ' RWF) exceeds remaining balance (' || v_balance_before || ' RWF).');
    WHEN OTHERS THEN
        ROLLBACK TO sp_before_payment;
        RAISE_APPLICATION_ERROR(-20099, 'Payment failed: ' || SQLERRM);
END prc_record_payment;
/

-- 4. PROCEDURE (IN + OUT + SAVEPOINT): Inspects returned equipment, calculates damage fee, and updates status
CREATE OR REPLACE PROCEDURE prc_process_return (
    p_reservation_item_id IN  return_record.reservation_item_id%TYPE,
    p_staff_id            IN  return_record.staff_id%TYPE,
    p_return_date         IN  return_record.return_date%TYPE,
    p_qty_returned        IN  return_record.qty_returned%TYPE,
    p_qty_damaged         IN  return_record.qty_damaged%TYPE,
    p_qty_missing         IN  return_record.qty_missing%TYPE,
    p_damage_charge       OUT return_record.damage_charge%TYPE
) IS
    c_penalty_multiplier CONSTANT NUMBER := 2; -- Configurable penalty multiplier (2x daily rate)
    v_booked_qty         reservation_item.quantity%TYPE;
    v_daily_rate         reservation_item.agreed_daily_rate%TYPE;
    v_reservation_id     reservation_item.reservation_id%TYPE;
    v_unreturned_lines   NUMBER;
    e_qty_mismatch       EXCEPTION;
BEGIN
    SAVEPOINT sp_before_return;

    SELECT quantity, agreed_daily_rate, reservation_id
    INTO   v_booked_qty, v_daily_rate, v_reservation_id
    FROM   reservation_item
    WHERE  reservation_item_id = p_reservation_item_id;

    IF (p_qty_returned + p_qty_damaged + p_qty_missing) <> v_booked_qty THEN
        RAISE e_qty_mismatch;
    END IF;

    p_damage_charge := (p_qty_damaged + p_qty_missing) * v_daily_rate * c_penalty_multiplier;

    INSERT INTO return_record (
        reservation_item_id, staff_id, return_date,
        qty_returned, qty_damaged, qty_missing, damage_charge
    ) VALUES (
        p_reservation_item_id, p_staff_id, p_return_date,
        p_qty_returned, p_qty_damaged, p_qty_missing, p_damage_charge
    );

    -- Check if all item lines on this reservation have now been returned
    SELECT COUNT(*)
    INTO   v_unreturned_lines
    FROM   reservation_item ri
    WHERE  ri.reservation_id = v_reservation_id
    AND    NOT EXISTS (
        SELECT 1 FROM return_record rr WHERE rr.reservation_item_id = ri.reservation_item_id
    );

    IF v_unreturned_lines = 0 THEN
        UPDATE reservation SET status = 'Closed' WHERE reservation_id = v_reservation_id;
    END IF;

EXCEPTION
    WHEN NO_DATA_FOUND THEN
        ROLLBACK TO sp_before_return;
        RAISE_APPLICATION_ERROR(-20020, 'Reservation item ID ' || p_reservation_item_id || ' not found.');
    WHEN e_qty_mismatch THEN
        ROLLBACK TO sp_before_return;
        RAISE_APPLICATION_ERROR(-20021, 'Returned + damaged + missing must equal booked quantity (' || v_booked_qty || ').');
    WHEN DUP_VAL_ON_INDEX THEN
        ROLLBACK TO sp_before_return;
        RAISE_APPLICATION_ERROR(-20022, 'Return record already exists for reservation item ' || p_reservation_item_id || '.');
    WHEN OTHERS THEN
        ROLLBACK TO sp_before_return;
        RAISE_APPLICATION_ERROR(-20099, 'Error processing return: ' || SQLERRM);
END prc_process_return;
/

-- Verify all 4 procedures compiled with status = VALID
SELECT object_name, object_type, status
FROM   user_objects
WHERE  object_type = 'PROCEDURE'
ORDER  BY object_name;



-- ===================================================================
-- Name    : Kayitesi Annet
-- Student : 29077
-- Group   : B
-- Project : Event Equipment Rental and Reservation Management System
-- Phase V : Package Specification & Body (01_pkg_rental_ops_spec.sql & 02_pkg_rental_ops_body.sql)
-- Run as  : ANNET_ADMIN connected to PDB b_29077_annet_eventrental_db
-- ===================================================================

-- 1. PACKAGE SPECIFICATION (Public API)
CREATE OR REPLACE PACKAGE pkg_rental_ops AS
    -- Public constants
    c_default_deposit_pct CONSTANT NUMBER := 0.40;

    -- Public functions
    FUNCTION get_customer_total_spend (
        p_customer_id IN customer.customer_id%TYPE
    ) RETURN NUMBER;

    -- Public procedures
    PROCEDURE issue_equipment (
        p_reservation_id IN reservation.reservation_id%TYPE
    );

    PROCEDURE cancel_reservation (
        p_reservation_id IN reservation.reservation_id%TYPE
    );

    -- Explicit Cursor + BULK COLLECT + FORALL batch procedure
    PROCEDURE bulk_cancel_overdue_pending (
        p_cutoff_date    IN  DATE DEFAULT TRUNC(SYSDATE),
        p_cancelled_cnt  OUT NUMBER
    );
END pkg_rental_ops;
/

-- 2. PACKAGE BODY (Implementation + Private Subprogram)
CREATE OR REPLACE PACKAGE BODY pkg_rental_ops AS

    -- PRIVATE HELPER FUNCTION (Hidden from external users; validates allowed status transitions)
    FUNCTION fn_is_valid_transition (
        p_current_status IN reservation.status%TYPE,
        p_target_status  IN reservation.status%TYPE
    ) RETURN BOOLEAN IS
    BEGIN
        IF p_current_status = 'Pending'   AND p_target_status IN ('Confirmed', 'Cancelled') THEN
            RETURN TRUE;
        ELSIF p_current_status = 'Confirmed' AND p_target_status IN ('Issued', 'Cancelled') THEN
            RETURN TRUE;
        ELSIF p_current_status = 'Issued'    AND p_target_status = 'Closed' THEN
            RETURN TRUE;
        ELSE
            RETURN FALSE;
        END IF;
    END fn_is_valid_transition;

    -- PUBLIC FUNCTION: Total money paid by a customer across all bookings
    FUNCTION get_customer_total_spend (
        p_customer_id IN customer.customer_id%TYPE
    ) RETURN NUMBER IS
        v_total NUMBER(12,2);
    BEGIN
        SELECT NVL(SUM(p.amount), 0)
        INTO   v_total
        FROM   payment p
        JOIN   reservation r ON r.reservation_id = p.reservation_id
        WHERE  r.customer_id = p_customer_id;

        RETURN v_total;
    EXCEPTION
        WHEN OTHERS THEN
            RAISE_APPLICATION_ERROR(-20030, 'Failed to calculate customer spend: ' || SQLERRM);
    END get_customer_total_spend;

    -- PUBLIC PROCEDURE: Marks a Confirmed reservation as Issued when equipment leaves warehouse
    PROCEDURE issue_equipment (
        p_reservation_id IN reservation.reservation_id%TYPE
    ) IS
        v_status reservation.status%TYPE;
        e_bad_transition EXCEPTION;
    BEGIN
        SELECT status INTO v_status FROM reservation WHERE reservation_id = p_reservation_id;

        IF NOT fn_is_valid_transition(v_status, 'Issued') THEN
            RAISE e_bad_transition;
        END IF;

        UPDATE reservation
        SET    status = 'Issued'
        WHERE  reservation_id = p_reservation_id;

    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(-20031, 'Reservation ID ' || p_reservation_id || ' not found.');
        WHEN e_bad_transition THEN
            RAISE_APPLICATION_ERROR(-20032, 'Cannot issue equipment from status "' || v_status || '". Reservation must be Confirmed first.');
    END issue_equipment;

    -- PUBLIC PROCEDURE: Cancels a Pending or Confirmed reservation if no equipment is out
    PROCEDURE cancel_reservation (
        p_reservation_id IN reservation.reservation_id%TYPE
    ) IS
        v_status reservation.status%TYPE;
        e_cannot_cancel EXCEPTION;
    BEGIN
        SELECT status INTO v_status FROM reservation WHERE reservation_id = p_reservation_id;

        IF NOT fn_is_valid_transition(v_status, 'Cancelled') THEN
            RAISE e_cannot_cancel;
        END IF;

        UPDATE reservation
        SET    status = 'Cancelled'
        WHERE  reservation_id = p_reservation_id;

    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(-20033, 'Reservation ID ' || p_reservation_id || ' not found.');
        WHEN e_cannot_cancel THEN
            RAISE_APPLICATION_ERROR(-20034, 'Cannot cancel reservation in status "' || v_status || '".');
    END cancel_reservation;

    -- PUBLIC PROCEDURE: Explicit Cursor + BULK COLLECT + FORALL to cancel overdue Pending reservations
    PROCEDURE bulk_cancel_overdue_pending (
        p_cutoff_date   IN  DATE DEFAULT TRUNC(SYSDATE),
        p_cancelled_cnt OUT NUMBER
    ) IS
        CURSOR cur_overdue_pending IS
            SELECT reservation_id
            FROM   reservation
            WHERE  status = 'Pending'
            AND    event_start_date < p_cutoff_date;

        TYPE t_res_id_tab IS TABLE OF reservation.reservation_id%TYPE;
        v_res_ids t_res_id_tab;
    BEGIN
        SAVEPOINT sp_bulk_cancel;
        p_cancelled_cnt := 0;

        OPEN cur_overdue_pending;
        FETCH cur_overdue_pending BULK COLLECT INTO v_res_ids;
        CLOSE cur_overdue_pending;

        IF v_res_ids.COUNT > 0 THEN
            FORALL i IN 1 .. v_res_ids.COUNT
                UPDATE reservation
                SET    status = 'Cancelled'
                WHERE  reservation_id = v_res_ids(i);

            p_cancelled_cnt := SQL%ROWCOUNT;
        END IF;

    EXCEPTION
        WHEN OTHERS THEN
            IF cur_overdue_pending%ISOPEN THEN
                CLOSE cur_overdue_pending;
            END IF;
            ROLLBACK TO sp_bulk_cancel;
            RAISE_APPLICATION_ERROR(-20035, 'Bulk cancel failed: ' || SQLERRM);
    END bulk_cancel_overdue_pending;

END pkg_rental_ops;
/

-- Verify Package Spec and Body compiled with status = VALID
SELECT object_name, object_type, status
FROM   user_objects
WHERE  object_name = 'PKG_RENTAL_OPS'
ORDER  BY object_type;




-- ===================================================================
-- Name    : Kayitesi Annet
-- Student : 29077
-- Group   : B
-- Project : Event Equipment Rental and Reservation Management System
-- Phase V : Package Specification & Body (pkg_rental_ops)
-- Run as  : ANNET_ADMIN connected to PDB b_29077_annet_eventrental_db
-- ===================================================================

CREATE OR REPLACE PACKAGE pkg_rental_ops AS
    c_default_deposit_pct CONSTANT NUMBER := 0.40;

    FUNCTION get_customer_total_spend (
        p_customer_id IN customer.customer_id%TYPE
    ) RETURN NUMBER;

    PROCEDURE issue_equipment (
        p_reservation_id IN reservation.reservation_id%TYPE
    );

    PROCEDURE cancel_reservation (
        p_reservation_id IN reservation.reservation_id%TYPE
    );

    PROCEDURE bulk_cancel_overdue_pending (
        p_cutoff_date    IN  DATE DEFAULT TRUNC(SYSDATE),
        p_cancelled_cnt  OUT NUMBER
    );
END pkg_rental_ops;
/

CREATE OR REPLACE PACKAGE BODY pkg_rental_ops AS

    -- PRIVATE HELPER FUNCTION (hidden from external callers)
    FUNCTION fn_is_valid_transition (
        p_current_status IN reservation.status%TYPE,
        p_target_status  IN reservation.status%TYPE
    ) RETURN BOOLEAN IS
    BEGIN
        IF p_current_status = 'Pending'   AND p_target_status IN ('Confirmed', 'Cancelled') THEN
            RETURN TRUE;
        ELSIF p_current_status = 'Confirmed' AND p_target_status IN ('Issued', 'Cancelled') THEN
            RETURN TRUE;
        ELSIF p_current_status = 'Issued'    AND p_target_status = 'Closed' THEN
            RETURN TRUE;
        ELSE
            RETURN FALSE;
        END IF;
    END fn_is_valid_transition;

    FUNCTION get_customer_total_spend (
        p_customer_id IN customer.customer_id%TYPE
    ) RETURN NUMBER IS
        v_total NUMBER(12,2);
    BEGIN
        SELECT NVL(SUM(p.amount), 0)
        INTO   v_total
        FROM   payment p
        JOIN   reservation r ON r.reservation_id = p.reservation_id
        WHERE  r.customer_id = p_customer_id;

        RETURN v_total;
    EXCEPTION
        WHEN OTHERS THEN
            RAISE_APPLICATION_ERROR(-20030, 'Failed to calculate customer spend: ' || SQLERRM);
    END get_customer_total_spend;

    PROCEDURE issue_equipment (
        p_reservation_id IN reservation.reservation_id%TYPE
    ) IS
        v_status reservation.status%TYPE;
        e_bad_transition EXCEPTION;
    BEGIN
        SELECT status INTO v_status FROM reservation WHERE reservation_id = p_reservation_id;

        IF NOT fn_is_valid_transition(v_status, 'Issued') THEN
            RAISE e_bad_transition;
        END IF;

        UPDATE reservation
        SET    status = 'Issued'
        WHERE  reservation_id = p_reservation_id;

    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(-20031, 'Reservation ID ' || p_reservation_id || ' not found.');
        WHEN e_bad_transition THEN
            RAISE_APPLICATION_ERROR(-20032, 'Cannot issue equipment from status "' || v_status || '". Reservation must be Confirmed first.');
    END issue_equipment;

    PROCEDURE cancel_reservation (
        p_reservation_id IN reservation.reservation_id%TYPE
    ) IS
        v_status reservation.status%TYPE;
        e_cannot_cancel EXCEPTION;
    BEGIN
        SELECT status INTO v_status FROM reservation WHERE reservation_id = p_reservation_id;

        IF NOT fn_is_valid_transition(v_status, 'Cancelled') THEN
            RAISE e_cannot_cancel;
        END IF;

        UPDATE reservation
        SET    status = 'Cancelled'
        WHERE  reservation_id = p_reservation_id;

    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(-20033, 'Reservation ID ' || p_reservation_id || ' not found.');
        WHEN e_cannot_cancel THEN
            RAISE_APPLICATION_ERROR(-20034, 'Cannot cancel reservation in status "' || v_status || '".');
    END cancel_reservation;

    -- Explicit Cursor + BULK COLLECT + FORALL
    PROCEDURE bulk_cancel_overdue_pending (
        p_cutoff_date   IN  DATE DEFAULT TRUNC(SYSDATE),
        p_cancelled_cnt OUT NUMBER
    ) IS
        CURSOR cur_overdue_pending IS
            SELECT reservation_id
            FROM   reservation
            WHERE  status = 'Pending'
            AND    event_start_date < p_cutoff_date;

        TYPE t_res_id_tab IS TABLE OF reservation.reservation_id%TYPE;
        v_res_ids t_res_id_tab;
    BEGIN
        SAVEPOINT sp_bulk_cancel;
        p_cancelled_cnt := 0;

        OPEN cur_overdue_pending;
        FETCH cur_overdue_pending BULK COLLECT INTO v_res_ids;
        CLOSE cur_overdue_pending;

        IF v_res_ids.COUNT > 0 THEN
            FORALL i IN 1 .. v_res_ids.COUNT
                UPDATE reservation
                SET    status = 'Cancelled'
                WHERE  reservation_id = v_res_ids(i);

            p_cancelled_cnt := SQL%ROWCOUNT;
        END IF;

    EXCEPTION
        WHEN OTHERS THEN
            IF cur_overdue_pending%ISOPEN THEN
                CLOSE cur_overdue_pending;
            END IF;
            ROLLBACK TO sp_bulk_cancel;
            RAISE_APPLICATION_ERROR(-20035, 'Bulk cancel failed: ' || SQLERRM);
    END bulk_cancel_overdue_pending;

END pkg_rental_ops;
/

SELECT object_name, object_type, status
FROM   user_objects
WHERE  object_name = 'PKG_RENTAL_OPS'
ORDER  BY object_type;












-- 1. Run this Package Specification FIRST (press F5)






-- ===================================================================
-- Name    : Kayitesi Annet
-- Student : 29077
-- Group   : B
-- Project : Event Equipment Rental and Reservation Management System
-- Phase V : Window Function Analytics (plsql/analytics/window_analytics.sql)
-- Run as  : ANNET_ADMIN connected to PDB b_29077_annet_eventrental_db
-- ===================================================================

-- 1. RANKING (DENSE_RANK + RANK): Which equipment items generate the most rental revenue within each category?
SELECT cat.category_name,
       e.item_code,
       e.item_name,
       SUM(ri.quantity * ri.agreed_daily_rate * ((r.event_end_date - r.event_start_date) + 1)) AS total_revenue_rwf,
       DENSE_RANK() OVER (
           PARTITION BY cat.category_name
           ORDER BY SUM(ri.quantity * ri.agreed_daily_rate * ((r.event_end_date - r.event_start_date) + 1)) DESC
       ) AS category_revenue_rank,
       RANK() OVER (
           ORDER BY SUM(ri.quantity * ri.agreed_daily_rate * ((r.event_end_date - r.event_start_date) + 1)) DESC
       ) AS overall_revenue_rank
FROM   equipment e
JOIN   category cat        ON cat.category_id = e.category_id
JOIN   reservation_item ri ON ri.equipment_id = e.equipment_id
JOIN   reservation r       ON r.reservation_id = ri.reservation_id
WHERE  r.status <> 'Cancelled'
GROUP  BY cat.category_name, e.item_code, e.item_name
ORDER  BY cat.category_name, category_revenue_rank;

-- 2. PREVIOUS / NEXT ROW COMPARISON (LAG & LEAD): How does monthly payment revenue compare to the previous and next month?
WITH monthly_rev AS (
    SELECT TO_CHAR(payment_date, 'YYYY-MM') AS payment_month,
           SUM(amount) AS monthly_revenue_rwf
    FROM   payment
    GROUP  BY TO_CHAR(payment_date, 'YYYY-MM')
)
SELECT payment_month,
       monthly_revenue_rwf,
       LAG(monthly_revenue_rwf, 1, 0) OVER (ORDER BY payment_month)  AS prev_month_revenue_rwf,
       monthly_revenue_rwf - LAG(monthly_revenue_rwf, 1, 0) OVER (ORDER BY payment_month) AS month_over_month_diff,
       LEAD(monthly_revenue_rwf, 1, 0) OVER (ORDER BY payment_month) AS next_month_revenue_rwf
FROM   monthly_rev
ORDER  BY payment_month;

-- 3. RUNNING TOTAL (SUM OVER UNBOUNDED PRECEDING): Cumulative cash inflows over time by payment method
SELECT payment_method,
       payment_date,
       amount AS payment_amount_rwf,
       SUM(amount) OVER (
           PARTITION BY payment_method
           ORDER BY payment_date, payment_id
           ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
       ) AS running_total_by_method_rwf
FROM   payment
ORDER  BY payment_method, payment_date, payment_id
FETCH FIRST 25 ROWS ONLY;

-- 4. CUSTOMER SPENDING TIERS (NTILE + PERCENT_RANK): Segmenting customers by total spend to identify VIP clients
WITH cust_spend AS (
    SELECT c.customer_code,
           c.customer_type,
           d.district_name,
           SUM(p.amount) AS total_spent_rwf
    FROM   customer c
    JOIN   district d    ON d.district_id = c.district_id
    JOIN   reservation r ON r.customer_id = c.customer_id
    JOIN   payment p     ON p.reservation_id = r.reservation_id
    GROUP  BY c.customer_code, c.customer_type, d.district_name
)
SELECT customer_code,
       customer_type,
       district_name,
       total_spent_rwf,
       NTILE(4) OVER (ORDER BY total_spent_rwf DESC) AS spending_quartile,
       ROUND(PERCENT_RANK() OVER (ORDER BY total_spent_rwf) * 100, 1) AS percentile_score
FROM   cust_spend
ORDER  BY total_spent_rwf DESC
FETCH FIRST 20 ROWS ONLY;





-- ===================================================================
-- Name    : Kayitesi Annet
-- Student : 29077
-- Group   : B
-- Project : Event Equipment Rental and Reservation Management System
-- Phase V : Automated PL/SQL Test Suite (tests/test_plsql_suite.sql)
-- Run as  : ANNET_ADMIN connected to PDB b_29077_annet_eventrental_db
-- ===================================================================






-- ===================================================================
-- Name    : Kayitesi Annet
-- Student : 29077
-- Group   : B
-- Project : Event Equipment Rental and Reservation Management System
-- Phase VI: Tasks 1 & 2 (HOLIDAYS, AUDIT_LOG, Autonomous Logger & Check Function)
-- ===================================================================

-- 1. HOLIDAYS table
CREATE TABLE holidays (
    holiday_id   NUMBER(10) GENERATED BY DEFAULT AS IDENTITY PRIMARY KEY,
    holiday_date DATE NOT NULL UNIQUE,
    holiday_name VARCHAR2(100) NOT NULL
) TABLESPACE eventrental_data;

-- Sample Rwandan public holidays (including current & upcoming month for testing)
INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2026-12-25', 'Christmas Day');
INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2027-01-01', 'New Year Day');
INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2027-02-01', 'National Heroes Day');
COMMIT;

-- 2. AUDIT_LOG table
CREATE TABLE audit_log (
    audit_id      NUMBER(10) GENERATED BY DEFAULT AS IDENTITY PRIMARY KEY,
    db_user       VARCHAR2(60) NOT NULL,
    attempt_time  TIMESTAMP DEFAULT SYSTIMESTAMP NOT NULL,
    table_name    VARCHAR2(60) NOT NULL,
    operation     VARCHAR2(15) NOT NULL,
    result        VARCHAR2(10) NOT NULL CHECK (result IN ('ALLOWED', 'DENIED')),
    reason        VARCHAR2(250)
) TABLESPACE eventrental_data;

-- 3. Autonomous Audit Procedure (commits log even when main transaction rolls back)
CREATE OR REPLACE PROCEDURE prc_write_audit (
    p_table_name IN VARCHAR2,
    p_operation  IN VARCHAR2,
    p_result     IN VARCHAR2,
    p_reason     IN VARCHAR2
) IS
    PRAGMA AUTONOMOUS_TRANSACTION;
BEGIN
    INSERT INTO audit_log (db_user, attempt_time, table_name, operation, result, reason)
    VALUES (USER, SYSTIMESTAMP, UPPER(p_table_name), UPPER(p_operation), UPPER(p_result), p_reason);
    COMMIT;
END prc_write_audit;
/

-- 4. Function checking if date is a weekday (Mon-Fri) or a holiday of the upcoming month
CREATE OR REPLACE FUNCTION fn_check_dml_restricted (
    p_check_date IN DATE DEFAULT SYSDATE
) RETURN VARCHAR2 IS
    v_day_num      VARCHAR2(1);
    v_holiday_name holidays.holiday_name%TYPE;
    v_next_start   DATE := TRUNC(ADD_MONTHS(p_check_date, 1), 'MM');
    v_next_end     DATE := LAST_DAY(ADD_MONTHS(p_check_date, 1));
BEGIN
    -- '1'=Sunday, '7'=Saturday in NLS-independent check via TO_CHAR(d, 'DY', 'NLS_DATE_LANGUAGE=ENGLISH')
    IF TO_CHAR(p_check_date, 'DY', 'NLS_DATE_LANGUAGE=ENGLISH') IN ('MON', 'TUE', 'WED', 'THU', 'FRI') THEN
        RETURN 'DENIED: Employee DML is blocked on weekdays (' || TO_CHAR(p_check_date, 'Day') || ').';
    END IF;

    -- Check if today is a holiday or if a holiday exists in the upcoming month
    SELECT holiday_name
    INTO   v_holiday_name
    FROM   holidays
    WHERE  TRUNC(holiday_date) = TRUNC(p_check_date)
       OR  TRUNC(holiday_date) BETWEEN v_next_start AND v_next_end
    FETCH FIRST 1 ROWS ONLY;

    RETURN 'DENIED: Blocked due to upcoming/current public holiday (' || v_holiday_name || ').';
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RETURN 'ALLOWED';
END fn_check_dml_restricted;
/









-- ===================================================================
-- Name    : Kayitesi Annet
-- Student : 29077
-- Group   : B
-- Project : Event Equipment Rental and Reservation Management System
-- Phase VI: Tasks 3 & 4 (Context Package, Simple Triggers & Compound Trigger)
-- ===================================================================

-- Helper context so tests can simulate weekday/weekend/holiday dates cleanly
CREATE OR REPLACE PACKAGE pkg_audit_ctx AS
    g_test_date DATE := NULL; -- NULL = uses real SYSDATE
    FUNCTION get_effective_date RETURN DATE;
END pkg_audit_ctx;
/

CREATE OR REPLACE PACKAGE BODY pkg_audit_ctx AS
    FUNCTION get_effective_date RETURN DATE IS
    BEGIN
        RETURN NVL(g_test_date, SYSDATE);
    END get_effective_date;
END pkg_audit_ctx;
/

-- 1. SIMPLE TRIGGER on PAYMENT (blocks weekday/holiday DML & logs every attempt)
CREATE OR REPLACE TRIGGER trg_payment_dml_guard
BEFORE INSERT OR UPDATE OR DELETE ON payment
FOR EACH ROW
DECLARE
    v_op     VARCHAR2(10);
    v_status VARCHAR2(250);
BEGIN
    v_op := CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END;
    v_status := fn_check_dml_restricted(pkg_audit_ctx.get_effective_date);

    IF v_status <> 'ALLOWED' THEN
        prc_write_audit('PAYMENT', v_op, 'DENIED', v_status);
        RAISE_APPLICATION_ERROR(-20101, v_status);
    ELSE
        prc_write_audit('PAYMENT', v_op, 'ALLOWED', 'Permitted weekend/non-holiday operation.');
    END IF;
END;
/

-- 2. SIMPLE TRIGGER on EQUIPMENT (blocks weekday/holiday DML & logs every attempt)
CREATE OR REPLACE TRIGGER trg_equipment_dml_guard
BEFORE INSERT OR UPDATE OR DELETE ON equipment
FOR EACH ROW
DECLARE
    v_op     VARCHAR2(10);
    v_status VARCHAR2(250);
BEGIN
    v_op := CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END;
    v_status := fn_check_dml_restricted(pkg_audit_ctx.get_effective_date);

    IF v_status <> 'ALLOWED' THEN
        prc_write_audit('EQUIPMENT', v_op, 'DENIED', v_status);
        RAISE_APPLICATION_ERROR(-20102, v_status);
    ELSE
        prc_write_audit('EQUIPMENT', v_op, 'ALLOWED', 'Permitted weekend/non-holiday operation.');
    END IF;
END;
/

-- 3. COMPOUND TRIGGER on RESERVATION (handles statement-level rule check + row-level audit collection without mutating-table errors)
CREATE OR REPLACE TRIGGER trg_reservation_compound
FOR INSERT OR UPDATE OR DELETE ON reservation
COMPOUND TRIGGER

    TYPE t_audit_rec IS RECORD (
        op     VARCHAR2(10),
        result VARCHAR2(10),
        reason VARCHAR2(250)
    );
    TYPE t_audit_tab IS TABLE OF t_audit_rec INDEX BY PLS_INTEGER;
    g_logs t_audit_tab;
    g_op   VARCHAR2(10);

    BEFORE STATEMENT IS
        v_check VARCHAR2(250);
    BEGIN
        g_logs.DELETE;
        g_op := CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END;
        v_check := fn_check_dml_restricted(pkg_audit_ctx.get_effective_date);

        IF v_check <> 'ALLOWED' THEN
            prc_write_audit('RESERVATION', g_op, 'DENIED', v_check);
            RAISE_APPLICATION_ERROR(-20103, v_check);
        END IF;
    END BEFORE STATEMENT;

    AFTER EACH ROW IS
        v_idx PLS_INTEGER := g_logs.COUNT + 1;
    BEGIN
        g_logs(v_idx).op     := g_op;
        g_logs(v_idx).result := 'ALLOWED';
        g_logs(v_idx).reason := 'Reservation row allowed on ' || TO_CHAR(pkg_audit_ctx.get_effective_date, 'YYYY-MM-DD');
    END AFTER EACH ROW;

    AFTER STATEMENT IS
    BEGIN
        FOR i IN 1 .. g_logs.COUNT LOOP
            prc_write_audit('RESERVATION', g_logs(i).op, g_logs(i).result, g_logs(i).reason);
        END LOOP;
        g_logs.DELETE;
    END AFTER STATEMENT;

END trg_reservation_compound;
/






ALTER SESSION SET tracefile_identifier = 'TX1_AGGREGATION';
EXEC DBMS_MONITOR.SESSION_TRACE_ENABLE(waits => TRUE, binds => FALSE);

SELECT d.district_name, COUNT(r.reservation_id) AS bookings, SUM(p.amount) AS total_paid
FROM   district d
JOIN   customer c ON c.district_id = d.district_id
JOIN   reservation r ON r.customer_id = c.customer_id
JOIN   payment p ON p.reservation_id = r.reservation_id
GROUP  BY d.district_name;

EXEC DBMS_MONITOR.SESSION_TRACE_DISABLE;

ALTER SESSION SET tracefile_identifier = 'TX2_LOOKUP';
EXEC DBMS_MONITOR.SESSION_TRACE_ENABLE(waits => TRUE, binds => FALSE);

SELECT booking_ref, status, venue FROM reservation WHERE booking_ref = 'B0001';

EXEC DBMS_MONITOR.SESSION_TRACE_DISABLE;

SELECT value AS trace_file_path FROM v$diag_info WHERE name = 'Default Trace File';





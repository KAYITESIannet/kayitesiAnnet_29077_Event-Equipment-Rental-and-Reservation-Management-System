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

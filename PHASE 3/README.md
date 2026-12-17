# Phase III – Database (PDB) Creation

| | |
|---|---|
| **Student** | Kayitesi Annet |
| **Student ID** | 29077 |
| **Group** | B |
| **Course** | INSY 8311 – Database Development with PL/SQL |
| **Instructor** | Eric Maniraguha |
| **Project** | Event Equipment Rental and Reservation Management System |
| **Database** | Oracle Database XE 21c, SQL Developer |
| **PDB name** | `b_29077_annet_eventrental_db` (28 characters) |

## 1. Summary

| Task | What was done | Script | Evidence |
|---|---|---|---|
| 1. Pluggable database | PDB created, opened, state saved (opens after restart) | `01_create_pdb.sql` | Screenshots 1, 2 |
| 2. Admin user | `annet_admin` created with the DBA role inside the PDB | `02_create_user.sql` | Screenshots 3, 4 |
| 3. Tablespaces | Data, index and temporary tablespaces; defaults and quotas set for the admin user | `03_tablespaces.sql` | Screenshots 5, 9 |
| 4. Archive logging | Current mode checked; explanation of CDB vs PDB scope | `04_archive_log.sql` | Screenshot 6 |
| 5. EM Express | HTTPS port 5577 configured for the PDB | `06_em_express.sql` | Screenshots 10, 11 |
| 6. Verification | Queries for PDB state, user defaults, tablespaces, archive mode | `05_verify.sql` | Screenshots 7, 8, 9 |

## 2. Configuration

**PDB admin user:** `annet_admin` (DBA role). Password follows the lab convention from the brief (first name). This is for the lab only; never use a weak password on a real system.

| Tablespace | Type | Initial size | Autoextend | Maximum size |
|---|---|---|---|---|
| `eventrental_data` | Data (default tablespace of `annet_admin`) | 100M | ON NEXT 10M | 1G |
| `eventrental_idx` | Index | 50M | ON NEXT 10M | 500M |
| `eventrental_temp` | Temporary (temporary tablespace of `annet_admin`) | 50M | ON NEXT 10M | 500M |

`annet_admin` has an unlimited quota on `eventrental_data` and `eventrental_idx`.

## 3. Why archive logging cannot be enabled for one PDB
The redo logs and control files belong to the whole container database (CDB), not to a PDB. All PDBs write into the same redo stream, and archiving copies those shared redo logs, so ARCHIVELOG mode is one setting for the entire CDB (`V$DATABASE.LOG_MODE`). Changing it needs SYSDBA in `CDB$ROOT` and a restart into MOUNT state, which stops every PDB. The steps to enable it on a **local** installation are in `database/setup/04_archive_log.sql` (commented out, never to be run on the shared lab server).

## 4. Repository contents

```
PHASE 3/
├── README.md
├── database/
│   ├── phase3_all_scripts_combined.sql   (all code in one file, for reading)
│   └── setup/
│       ├── 01_create_pdb.sql
│       ├── 02_create_user.sql
│       ├── 03_tablespaces.sql
│       ├── 04_archive_log.sql
│       ├── 05_verify.sql
│       └── 06_em_express.sql
└── screenshots/
```
Every script starts with a header containing my name, student ID, group and project name.

**How to run:** connect to the CDB in SQL Developer as `SYS` (role SYSDBA), open each script and use *Run Script (F5)* in this order: 01, 02, 03, 04, 06, 05. Each script switches to the correct container itself.

## 5. Evidence (screenshots)
All screenshots are from my own PDB `b_29077_annet_eventrental_db`, taken on 13 December 2026.

**Task 1 – PDB created, open and saved**

1. PDB created, opened and state saved
   ![PDB created](screenshots/01_pdb_created.png)
2. PDB `B_29077_ANNET_EVENTRENTAL_DB` is open in READ WRITE mode
   ![PDB open](screenshots/01b_pdb_open_read_write.png)

**Task 2 – Admin user**

3. User `ANNET_ADMIN` created and granted DBA
   ![Admin user created](screenshots/02_admin_user_created.png)
4. Connected as `ANNET_ADMIN` to my PDB
   ![Connected as annet_admin](screenshots/02c_connected_as_annet_admin.png)

**Task 3 – Tablespaces**

5. Tablespaces created and admin user defaults set
   ![Tablespaces created](screenshots/03_tablespaces_created.png)

**Task 4 – Archive logging**

6. Archive log mode of the database
   ![Archive log mode](screenshots/04_archive_log_mode.png)

**Task 6 – Verification queries**

7. PDB exists, is open, and its state is saved
   ![PDB open and saved state](screenshots/05_verify_pdb_open_saved_state.png)
8. Admin user default and temporary tablespace
   ![User tablespaces](screenshots/05_verify_user_tablespaces.png)
9. Tablespace sizes, autoextend and maximum size
    ![Tablespace verification](screenshots/05_verify_tablespaces.png)

**Task 5 – Enterprise Manager Express** (`https://localhost:5577/em`, port 55 + last two digits of 29077)

10. EM Express as `ANNET_ADMIN` – PDB name, user and tablespaces page
    ![EM Express as annet_admin](screenshots/06_em_express_as_annet_admin.png)
11. EM Express tablespaces page (logged in as SYS)
    ![EM Express as SYS](screenshots/06_em_express_tablespaces_as_SYS.png)

## 6. Notes
- The tablespace sizes and limits were checked with SQL (`05_verify.sql`, queries 3 and 3b): 100 / 50 / 50 MB, autoextend YES, next 10 MB, maximum 1024 / 500 / 500 MB. EM Express displays the Max Size column as "UNLIMITED"; the SQL query shows the configured maximum of each file.
- The archive log mode was only checked on the CDB. It was not changed on any shared server.

# Event Equipment Rental and Reservation Management System Using Oracle PL/SQL

**Student:** Kayitesi Annet  
**Student ID:** 29077  
**Course:** INSY 8311 – Database Development with PL/SQL  
**Area:** Tourism and Hospitality

## Problem
Event equipment rental businesses need to manage equipment, reservations, payments and returns. Manual or disconnected records can make it difficult to know which items are available for a particular rental period, track unpaid balances, and record damaged or missing items.

## Proposed solution
Build an Oracle Database application using PL/SQL to manage equipment, customers, reservations, reservation details, payments, returns and damage records. The system will check equipment quantities across overlapping reservation dates and calculate rental charges and balances.

## Objectives
- Store equipment and customer records in a structured database.
- Record reservations and check equipment availability by rental period.
- Record payments and calculate balances.
- Record returned, damaged and missing equipment.
- Produce reports about availability, reservations, payments and returns.

## Planned tables
CUSTOMERS, EQUIPMENT_CATEGORIES, EQUIPMENT, RESERVATIONS, RESERVATION_DETAILS, PAYMENTS, EQUIPMENT_RETURNS, DAMAGE_RECORDS, AUDIT_LOG.

## Planned PL/SQL features
- Procedures: create reservations, record payments, process returns.
- Functions: calculate rental totals, balances and available quantities.
- Triggers: selected validations and audit logging.
- Constraints: protect required values and valid relationships.
- Exceptions: handle unavailable equipment and invalid operations.
- Cursors and packages: organize reporting and related operations.

## Innovation
A simple Oracle APEX application connected to the Oracle database. The interface will let staff enter and view equipment, reservations, payments and returns. PL/SQL will enforce the business rules.

## Data source
Primary, anonymised operational data will be requested from event-equipment rental businesses in Rwanda. The target is a few hundred records across equipment, reservations, payments and returns. This data has not yet been collected; permission and collection evidence must be added before claiming the dataset requirement is complete.

## Phase 0 files
- `docs/proposal/Phase_0_Project_Proposal.docx`
- `docs/research/research_log.md`
- `docs/presentation/Phase_0_Presentation.pptx`

## References

See `docs/research/research_log.md` for the research log and APA references.
See `docs/research/research_log.md` for the research log and APA references.


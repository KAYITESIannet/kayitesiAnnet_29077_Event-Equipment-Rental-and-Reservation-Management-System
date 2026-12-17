# Normalization: UNF → 1NF → 2NF → 3NF
Kayitesi Annet | ID 29077 | Event Equipment Rental and Reservation Management System

All rows below are **real rows copied from `data/raw/event_rental_raw.csv`** (no changes).

## UNF – Unnormalized form
The raw file is one wide table. One booking appears on several rows (one per equipment item), and deposit/final payment sit in repeated columns (a repeating group).

| booking_id | booking_date | event_start_date | customer_code | customer_type | customer_district | item_code | item_name | category | supplier | quantity | deposit_date | deposit_amount | final_payment_date | final_payment_amount | return_date | qty_returned | qty_damaged |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| B0001 | 2025-07-05 | 2025-07-13 | C027 | School | Gasabo | E008 | Wireless Microphone Pair | Sound | ProAudio Kigali | 2 | 2025-07-05 | 44800 | 2025-07-15 | 67200 | (blank) | (blank) | (blank) |
| B0001 | 2025-07-05 | 2025-07-13 | C027 | School | Gasabo | E006 | Rectangular Buffet Table | Tables | (blank) | 8 | 2025-07-05 | 44800 | 2025-07-15 | 67200 | (blank) | (blank) | (blank) |
| B0001 | 2025-07-05 | 2025-07-13 | C027 | School | Gasabo | E005 | Round Banquet Table | Tables | Kigali Events Supply | 10 | 2025-07-05 | 44800 | 2025-07-15 | 67200 | (blank) | (blank) | (blank) |
| B0002 | 2025-08-29 | 2025-09-08 | C041 | Individual | gasabo | E001 | Plastic Chair | Seating | (blank) | 21 | 2025-08-29 | 36200 | (blank) | (blank) | (blank) | (blank) | (blank) |
| B0002 | 2025-08-29 | 2025-09-08 | C041 | Individual | gasabo | E003 | 100-Seater Marquee Tent | Tents | Rwanda Tent Makers | 1 | 2025-08-29 | 36200 | (blank) | (blank) | (blank) | (blank) | (blank) |

## 1NF – First Normal Form
**Dependency removed: repeating group.** Paired columns `deposit_*` and `final_payment_*` repeat payment attributes in a single row, so payments move to a separate PAYMENT table and every cell holds one atomic value.

## 2NF – Second Normal Form
**Dependency removed: partial dependency.** In a booking line with composite key (`booking_id`, `item_code`), booking headers depend only on `booking_id` (moving to RESERVATION) and equipment attributes depend only on `item_code` (moving to EQUIPMENT).

## 3NF – Third Normal Form
**Dependency removed: transitive dependency.** `customer_type` and `customer_district` depend on `customer_code`, `staff_role` depends on `staff_code`, and repeating text attributes move into lookup tables: DISTRICT, CUSTOMER, STAFF, EVENT_TYPE, CATEGORY, SUPPLIER, EQUIPMENT, RESERVATION, RESERVATION_ITEM, PAYMENT, and RETURN_RECORD.

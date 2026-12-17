# Field mapping and cleaning checklist (Task 5)
Every raw column goes to a target table and column. Nothing is dropped. The last column becomes the Phase IV cleaning checklist.

| # | Raw field | Target table.column | Conversion / cleaning note for Phase IV |
|---|---|---|---|
| 1 | booking_id | RESERVATION.booking_ref | keep as text; check one booking_id has one set of header values |
| 2 | booking_date | RESERVATION.booking_date | text to DATE |
| 3 | event_start_date | RESERVATION.event_start_date | text to DATE |
| 4 | event_end_date | RESERVATION.event_end_date | text to DATE; must not be before start date |
| 5 | event_type | EVENT_TYPE.type_name (and RESERVATION.event_type_id) | unify spellings and case; one row per distinct type |
| 6 | venue | RESERVATION.venue | trim spaces |
| 7 | customer_code | CUSTOMER.customer_code (and RESERVATION.customer_id) | must already be anonymised |
| 8 | customer_type | CUSTOMER.customer_type | unify spellings and case |
| 9 | customer_district | DISTRICT.district_name (and CUSTOMER.district_id) | unify spellings and case; one row per district |
| 10 | staff_code | STAFF.staff_code (and RESERVATION.staff_id) | must already be anonymised |
| 11 | staff_role | STAFF.staff_role | unify spellings |
| 12 | item_code | EQUIPMENT.item_code (and RESERVATION_ITEM.equipment_id) | trim; one row per distinct item |
| 13 | item_name | EQUIPMENT.item_name | one name per item_code; fix variants |
| 14 | category | CATEGORY.category_name (and EQUIPMENT.category_id) | unify spellings |
| 15 | supplier | SUPPLIER.supplier_name (and EQUIPMENT.supplier_id) | blank means owned by the business: leave supplier_id empty |
| 16 | stock_owned | EQUIPMENT.stock_owned | text to NUMBER |
| 17 | quantity | RESERVATION_ITEM.quantity | text to NUMBER; must be greater than 0 |
| 18 | daily_rate | RESERVATION_ITEM.agreed_daily_rate; also EQUIPMENT.standard_daily_rate (most common rate per item) | remove 'RWF', commas; text to NUMBER |
| 19 | deposit_date | PAYMENT.payment_date (payment_type = Deposit) | text to DATE; split into a PAYMENT row |
| 20 | deposit_amount | PAYMENT.amount (payment_type = Deposit) | text to NUMBER |
| 21 | final_payment_date | PAYMENT.payment_date (payment_type = Final) | text to DATE; split into a PAYMENT row |
| 22 | final_payment_amount | PAYMENT.amount (payment_type = Final) | text to NUMBER |
| 23 | payment_method | PAYMENT.payment_method | unify spellings |
| 24 | return_date | RETURN_RECORD.return_date | text to DATE; blank means not returned yet, so no return row |
| 25 | qty_returned | RETURN_RECORD.qty_returned | text to NUMBER |
| 26 | qty_damaged | RETURN_RECORD.qty_damaged | text to NUMBER; blank becomes 0 |
| 27 | qty_missing | RETURN_RECORD.qty_missing | text to NUMBER; blank becomes 0 |
| 28 | damage_charge | RETURN_RECORD.damage_charge | text to NUMBER |
| 29 | booking_status | RESERVATION.status | unify spellings to the allowed list |

**Not in the raw data (created later):** primary key ids (`*_id`), `RETURN_RECORD.staff_id` (warehouse inspector; use the booking's staff code or add a column to the raw sheet), and `reservation_item_id`.
If your real file has different columns, change this table to match it.
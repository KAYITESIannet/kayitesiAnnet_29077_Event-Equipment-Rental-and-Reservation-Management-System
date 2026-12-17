# 5-minute class demo: follow one record

Pick one booking from your raw file (a booking with 2–3 item rows is best). Say, in this order:

1. "This is raw row [..] in `data/raw/event_rental_raw.csv`: booking B0__, customer C0__, item E__, quantity __."
2. **RESERVATION:** booking_id, dates, venue, status go to RESERVATION (one row for the whole booking).
3. **CUSTOMER and DISTRICT:** customer_code and customer_type go to CUSTOMER; the district name goes to DISTRICT and CUSTOMER keeps only district_id.
4. **STAFF and EVENT_TYPE:** staff_code/role and event type go to their own tables; RESERVATION keeps the ids.
5. **EQUIPMENT, CATEGORY, SUPPLIER:** item name and stock go to EQUIPMENT; category and supplier go to lookup tables.
6. **RESERVATION_ITEM:** quantity and agreed rate go here (the junction between reservation and equipment).
7. **PAYMENT:** the deposit columns become one PAYMENT row, the final-payment columns become another.
8. **RETURN_RECORD:** return date, returned/damaged/missing quantities go here.

Be ready to explain: why a junction table? (many reservations rent many items) · what is the repeating group? (deposit and final payment columns) · what is a transitive dependency? (district depends on customer, not on the booking).

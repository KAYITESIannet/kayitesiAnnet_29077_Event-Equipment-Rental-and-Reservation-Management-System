## Data quality results (counted, nothing fixed yet)
Checked file: `data/raw/event_rental_raw.csv`

### Size and duplicates
- Total rows: **531** (one row = one equipment line of one booking)
- Distinct bookings (`booking_id`): **146**
- Distinct equipment items (`item_code`): **10**
- Fully duplicated rows: **8**
- Repeated (booking_id, item_code) pairs: **8**
- **MEETS** the 500-record minimum

### Missing or blank values

| column | missing / blank values | % of rows |
|---|---|---|
| booking_date | 47 | 8.9% |
| venue | 96 | 18.1% |
| supplier | 229 | 43.1% |
| final_payment_date | 178 | 33.5% |
| final_payment_amount | 178 | 33.5% |
| return_date | 381 | 71.8% |
| qty_returned | 381 | 71.8% |
| qty_damaged | 381 | 71.8% |
| qty_missing | 381 | 71.8% |
| damage_charge | 381 | 71.8% |

### Dates (stored as text)

| date column | values not in YYYY-MM-DD form (text to convert) |
|---|---|
| booking_date | 49 |
| event_start_date | 54 |
| event_end_date | 54 |
| deposit_date | 49 |
| final_payment_date | 0 |
| return_date | 0 |

### Numbers (stored as text or invalid)

| number column | values that are not plain numbers (e.g. 'RWF 500', '1,200') | negative values |
|---|---|---|
| stock_owned | 0 | 0 |
| quantity | 0 | 0 |
| daily_rate | 0 | 0 |
| deposit_amount | 44 | 0 |
| final_payment_amount | 0 | 0 |
| qty_returned | 0 | 0 |
| qty_damaged | 0 | 0 |
| qty_missing | 0 | 0 |
| damage_charge | 0 | 0 |

### Spelling and case variants

| column | distinct raw values | distinct after ignoring case/spaces/punctuation | extra spellings |
|---|---|---|---|
| customer_type | 7 | 5 | 2 |
| customer_district | 8 | 6 | 2 |
| event_type | 7 | 6 | 1 |
| category | 6 | 6 | 0 |
| supplier | 4 | 4 | 0 |
| payment_method | 5 | 4 | 1 |
| booking_status | 6 | 5 | 1 |
| staff_role | 3 | 3 | 0 |
| item_name | 10 | 10 | 0 |

_None of these problems were fixed. Cleaning is done in Phase IV._

# Dataset card – Event Equipment Rental raw data
(Rename this file to `dataset_card.md` and fill every [ ] field.)

| Item | Value |
|---|---|
| File | `data/raw/event_rental_raw.csv` |
| Source | [Which business(es) or survey, described without naming private people. Add the link if it is a public dataset] |
| Licence / permission | [e.g. "Owner of ___ gave written permission on [date] to use anonymised records for this course". Or the dataset licence] |
| Format | CSV, UTF-8, 29 columns, one header row |
| Size | [rows] rows, [bookings] bookings, [items] equipment items |
| Date collected | [dd Month 2026] |
| Date range covered | [first booking date] to [last booking date] |
| What one record represents | One equipment line of one booking (e.g. booking B017, 40 chairs) |
| Anonymisation | Customers and staff replaced by codes. No names, phone numbers or ID numbers are stored. |
| Raw file edited? | No. It is stored exactly as collected. |

## Columns
See `docs/design/field_mapping.md` for all 29 columns and their target tables.

## Data quality (counts)
[Paste the contents of `data/quality_report.md` here after running `scripts/analyze_raw.py`.]

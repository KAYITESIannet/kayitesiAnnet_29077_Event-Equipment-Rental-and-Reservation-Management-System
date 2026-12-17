# How to get your real raw data (500+ rows)

Phase II needs **real data, at least 500 records, anonymised, saved once and never edited**.
**Do not invent the rows.** Made-up data presented as real is academic dishonesty. If you cannot get real data, ask Eric in writing first, and if he approves test data, say clearly in the dataset card that it is synthetic.

## What counts as one record
One row = one **equipment line of one booking** (for example: booking B017, 40 chairs). A booking with 4 items makes 4 rows.
So you need about **150 bookings × 3–4 items each = 500+ rows**.

## Where to get it
1. Visit 2–3 event rental businesses (tents, chairs, sound, decoration). Ask the owner for past bookings from their booking book, receipts, WhatsApp orders or Excel sheets.
2. Ask permission in writing (a WhatsApp message or short email is fine). Keep it. It is your evidence of the "licence" (permission to use for education).
3. Type or copy the data into `collection_template.csv` (29 columns, same headers). Keep one file.

## Anonymise while you type (Rule: no personal data)
- Customers: write a code (`C001`, `C002`). Never write a name, phone number, ID number or email. Same customer = same code.
- Staff: write a code (`S01`). Business names of suppliers are OK.
- Venue: write the area (for example "Kigali Convention area") or leave blank. Do not write a private home address.
- Keep the district name (for example Gasabo). Keep real prices and quantities.

## Typing tips
- Do **not** tidy the data. Write what the records say (even odd spellings or blank cells). The cleaning is Phase IV. Phase II must report the problems as counts.
- Dates: write them the way they appear in the record; the quality check will count the ones not in YYYY-MM-DD form.
- Leave a cell empty if the record does not have it. Do not guess.

## Save and protect it
1. Save as `data/raw/event_rental_raw.csv` (UTF-8 CSV).
2. Never open and save it again. Work on copies if you need to.
3. Run the script (from the repo root):
   `python scripts/analyze_raw.py data/raw/event_rental_raw.csv`
   It writes `data/quality_report.md` (paste into the dataset card) and `docs/design/normalization.md` (with your real rows).

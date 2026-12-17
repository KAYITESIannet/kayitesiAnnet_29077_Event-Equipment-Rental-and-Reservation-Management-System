## Phase II – Data Sourcing, Normalization and Logical Design

- **Raw data:** `data/raw/event_rental_raw.csv` – [rows] real, anonymised records ([source]). Described in [data/dataset_card.md](data/dataset_card.md), with quality counts.
- **Normalization (UNF → 1NF → 2NF → 3NF):** [docs/design/normalization.md](docs/design/normalization.md)
- **Field mapping and cleaning checklist:** [docs/design/field_mapping.md](docs/design/field_mapping.md)
- **Logical ERD (crow's-foot):** [docs/design/erd.png](docs/design/erd.png)
- **Data dictionary:** [docs/design/data_dictionary.md](docs/design/data_dictionary.md)
- **Result:** 11 tables in 3NF: DISTRICT, CUSTOMER, EVENT_TYPE, STAFF, CATEGORY, SUPPLIER, EQUIPMENT, RESERVATION, RESERVATION_ITEM (junction), PAYMENT, RETURN_RECORD.

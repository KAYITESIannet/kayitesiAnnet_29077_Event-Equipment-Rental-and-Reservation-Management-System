"""
Phase II helper: reads your REAL raw CSV (never edits it) and writes
  1) data/quality_report.md      -> paste into data/dataset_card.md (Task 2)
  2) docs/design/normalization.md -> UNF > 1NF > 2NF > 3NF with your real rows (Task 4)

Usage (from the repo root):
    python scripts/analyze_raw.py data/raw/event_rental_raw.csv
"""
import sys, re
import pandas as pd

if len(sys.argv) < 2:
    sys.exit("Usage: python scripts/analyze_raw.py data/raw/<your_file>.csv")
path = sys.argv[1]
raw = pd.read_csv(path, dtype=str, keep_default_na=False)   # read everything as text; file is not changed
raw = raw.apply(lambda s: s.str.strip() if s.dtype == object else s)
n = len(raw)

EXPECTED = ["booking_id","booking_date","event_start_date","event_end_date","event_type","venue",
 "customer_code","customer_type","customer_district","staff_code","staff_role","item_code","item_name",
 "category","supplier","stock_owned","quantity","daily_rate","deposit_date","deposit_amount",
 "final_payment_date","final_payment_amount","payment_method","return_date","qty_returned",
 "qty_damaged","qty_missing","damage_charge","booking_status"]
missing_cols = [c for c in EXPECTED if c not in raw.columns]
if missing_cols:
    sys.exit(f"Your file is missing these columns: {missing_cols}\nRename your headers to match the template.")

DATE_COLS = ["booking_date","event_start_date","event_end_date","deposit_date","final_payment_date","return_date"]
NUM_COLS  = ["stock_owned","quantity","daily_rate","deposit_amount","final_payment_amount",
             "qty_returned","qty_damaged","qty_missing","damage_charge"]
CODE_TEXT = ["customer_type","customer_district","event_type","category","supplier","payment_method","booking_status","staff_role","item_name"]

def is_blank(s): return s.eq("") | s.str.lower().isin(["na","n/a","null","none","nan","-"])
def md(df):
    if df.empty: return "_(no rows)_"
    cols = list(df.columns)
    out = ["| " + " | ".join(cols) + " |", "|" + "|".join(["---"]*len(cols)) + "|"]
    for _, r in df.iterrows(): out.append("| " + " | ".join(str(r[c]) if str(r[c]) != "" else "(blank)" for c in cols) + " |")
    return "\n".join(out)

# ---------------- QUALITY REPORT ----------------
q = []
q.append(f"- Total rows: **{n}** (one row = one equipment line of one booking)")
q.append(f"- Distinct bookings (`booking_id`): **{raw['booking_id'].nunique()}**")
q.append(f"- Distinct equipment items (`item_code`): **{raw['item_code'].nunique()}**")
q.append(f"- Fully duplicated rows: **{int(raw.duplicated().sum())}**")
q.append(f"- Repeated (booking_id, item_code) pairs: **{int(raw.duplicated(['booking_id','item_code']).sum())}**")
q.append(f"- {'MEETS' if n >= 500 else 'DOES NOT MEET'} the 500-record minimum")
mrows = [(c, int(is_blank(raw[c]).sum())) for c in EXPECTED]
mdf = pd.DataFrame([(c,k,f"{k/n*100:.1f}%") for c,k in mrows if k>0], columns=["column","missing / blank values","% of rows"])
iso = re.compile(r"^\d{4}-\d{2}-\d{2}$")
drows = []
for c in DATE_COLS:
    nb = raw[c][~is_blank(raw[c])]
    bad = nb[~nb.map(lambda v: bool(iso.match(v)))]
    parsed = pd.to_datetime(nb, errors="coerce", format="%Y-%m-%d")
    drows.append((c, len(bad), int(parsed.isna().sum() - len(bad)) if len(bad)==0 else int(parsed.isna().sum())))
ddf = pd.DataFrame([(c,b) for c,b,_ in drows], columns=["date column","values not in YYYY-MM-DD form (text to convert)"])
nrows = []
for c in NUM_COLS:
    nb = raw[c][~is_blank(raw[c])]
    bad = nb[~nb.map(lambda v: bool(re.match(r"^-?\d+(\.\d+)?$", v)))]
    neg = pd.to_numeric(nb, errors="coerce") < 0
    nrows.append((c, len(bad), int(neg.sum())))
ndf = pd.DataFrame(nrows, columns=["number column","values that are not plain numbers (e.g. 'RWF 500', '1,200')","negative values"])
vrows = []
for c in CODE_TEXT + ["customer_code","item_code","staff_code"]:
    s = raw[c][~is_blank(raw[c])]
    distinct = s.nunique()
    clean = s.str.lower().str.replace(r"[^a-z0-9]","",regex=True).nunique()
    vrows.append((c, distinct, clean, distinct-clean))
vdf = pd.DataFrame(vrows, columns=["column","distinct raw values","distinct after ignoring case/spaces/punctuation","extra spellings"])
logic = []
sd = pd.to_datetime(raw["event_start_date"], errors="coerce"); ed = pd.to_datetime(raw["event_end_date"], errors="coerce")
logic.append(("event_end_date earlier than event_start_date", int((ed < sd).sum())))
bd = pd.to_datetime(raw["booking_date"], errors="coerce")
logic.append(("booking_date later than event_start_date", int((bd > sd).sum())))
qn = pd.to_numeric(raw["quantity"], errors="coerce")
tot = pd.to_numeric(raw["qty_returned"], errors="coerce").fillna(0)+pd.to_numeric(raw["qty_damaged"], errors="coerce").fillna(0)+pd.to_numeric(raw["qty_missing"], errors="coerce").fillna(0)
returned = ~is_blank(raw["return_date"])
logic.append(("returned rows where returned+damaged+missing is not equal to quantity", int(((tot != qn) & returned).sum())))
logic.append(("quantity of zero or less", int((qn <= 0).sum())))
inc = raw.groupby("booking_id")[["event_start_date","customer_code"]].nunique()
logic.append(("bookings whose rows disagree on start date or customer", int(((inc>1).any(axis=1)).sum())))
ldf = pd.DataFrame(logic, columns=["logic check","rows / bookings affected"])

quality_md = f"""## Data quality results (counted, nothing fixed yet)
Checked file: `{path}` (generated by scripts/analyze_raw.py)

### Size and duplicates
{chr(10).join(q)}

### Missing or blank values
{md(mdf)}

### Dates (stored as text)
{md(ddf)}

### Numbers (stored as text or invalid)
{md(ndf)}

### Spelling and case variants
{md(vdf)}

### Logic checks
{md(ldf)}

_None of these problems were fixed. Cleaning is done in Phase IV._
"""
open("data/quality_report.md","w").write(quality_md)

# ---------------- NORMALIZATION DOCUMENT ----------------
# take a small group of real bookings that have 2+ item lines
sample_ids = raw.groupby("booking_id").size()
sample_ids = list(sample_ids[sample_ids >= 2].index[:2]) or list(raw["booking_id"].unique()[:2])
S = raw[raw["booking_id"].isin(sample_ids)].head(5).copy()
if len(S) < 3: S = raw.head(4).copy()

unf_cols = ["booking_id","booking_date","event_start_date","customer_code","customer_type","customer_district",
            "item_code","item_name","category","supplier","quantity","deposit_date","deposit_amount",
            "final_payment_date","final_payment_amount","return_date","qty_returned","qty_damaged"]
one_line_cols = ["booking_id","item_code","booking_date","event_start_date","event_end_date","event_type","venue",
            "customer_code","customer_type","customer_district","staff_code","staff_role","item_name","category",
            "supplier","stock_owned","quantity","daily_rate","return_date","qty_returned","qty_damaged","qty_missing","damage_charge","booking_status"]
pay = []
for _, r in S.drop_duplicates("booking_id").iterrows():
    pay.append([r["booking_id"],"Deposit",r["deposit_date"],r["deposit_amount"],r["payment_method"]])
    pay.append([r["booking_id"],"Final",r["final_payment_date"],r["final_payment_amount"],r["payment_method"]])
PAY1 = pd.DataFrame(pay, columns=["booking_id","payment_type","payment_date","amount","payment_method"])

# 2NF tables
RES2 = S[["booking_id","booking_date","event_start_date","event_end_date","event_type","venue","customer_code","customer_type","customer_district","staff_code","staff_role","booking_status"]].drop_duplicates("booking_id")
EQ2  = S[["item_code","item_name","category","supplier","stock_owned"]].drop_duplicates("item_code")
RI2  = S[["booking_id","item_code","quantity","daily_rate","return_date","qty_returned","qty_damaged","qty_missing","damage_charge"]]

# 3NF tables (ids made from the sample only, for illustration; Phase IV will create all ids)
def ids(df, col): return {v:i+1 for i,v in enumerate(df[col].drop_duplicates())}
dist_id = ids(S,"customer_district"); et_id = ids(S,"event_type"); cat_id = ids(S,"category"); sup_id = ids(S,"supplier")
cust_id = ids(S,"customer_code"); staff_id = ids(S,"staff_code"); eq_id = ids(S,"item_code"); res_id = ids(S,"booking_id")
DIST3 = pd.DataFrame([(v,k) for k,v in dist_id.items()], columns=["district_id","district_name"])
CUST3 = S[["customer_code","customer_type","customer_district"]].drop_duplicates("customer_code").assign(
        customer_id=lambda d: d["customer_code"].map(cust_id), district_id=lambda d: d["customer_district"].map(dist_id))[["customer_id","customer_code","customer_type","district_id"]]
STAFF3 = S[["staff_code","staff_role"]].drop_duplicates("staff_code").assign(staff_id=lambda d: d["staff_code"].map(staff_id))[["staff_id","staff_code","staff_role"]]
CAT3 = pd.DataFrame([(v,k) for k,v in cat_id.items()], columns=["category_id","category_name"])
SUP3 = pd.DataFrame([(v,k) for k,v in sup_id.items() if k!=""], columns=["supplier_id","supplier_name"])
EQ3 = EQ2.assign(equipment_id=lambda d: d["item_code"].map(eq_id), category_id=lambda d: d["category"].map(cat_id),
        supplier_id=lambda d: d["supplier"].map(lambda v: sup_id.get(v,"")))[["equipment_id","item_code","item_name","stock_owned","category_id","supplier_id"]]
RES3 = RES2.assign(reservation_id=lambda d: d["booking_id"].map(res_id), customer_id=lambda d: d["customer_code"].map(cust_id),
        event_type_id=lambda d: d["event_type"].map(et_id), staff_id=lambda d: d["staff_code"].map(staff_id))[
        ["reservation_id","booking_id","booking_date","event_start_date","event_end_date","venue","booking_status","customer_id","event_type_id","staff_id"]].rename(columns={"booking_id":"booking_ref","booking_status":"status"})
ET3 = pd.DataFrame([(v,k) for k,v in et_id.items()], columns=["event_type_id","type_name"])
RI3 = RI2.assign(reservation_id=lambda d: d["booking_id"].map(res_id), equipment_id=lambda d: d["item_code"].map(eq_id))[["reservation_id","equipment_id","quantity","daily_rate"]].rename(columns={"daily_rate":"agreed_daily_rate"})
RET3 = RI2.assign(reservation_id=lambda d: d["booking_id"].map(res_id), equipment_id=lambda d: d["item_code"].map(eq_id))[["reservation_id","equipment_id","return_date","qty_returned","qty_damaged","qty_missing","damage_charge"]]
PAY3 = PAY1.assign(reservation_id=lambda d: d["booking_id"].map(res_id))[["reservation_id","payment_type","payment_date","amount","payment_method"]]

norm = f"""# Normalization: UNF → 1NF → 2NF → 3NF
Kayitesi Annet | ID 29077 | Event Equipment Rental and Reservation Management System

All rows below are **real rows copied from `{path}`** (no changes). Rows shown are a small sample of bookings
`{', '.join(sample_ids)}`.

## UNF – Unnormalized form
The raw file is one wide table. One booking appears on several rows (one per equipment item), and the booking, customer,
item and payment details are repeated on every row. Deposit and final payment sit in repeated columns (a repeating group).

{md(S[unf_cols])}

## 1NF – First Normal Form
**Dependency removed: repeating group.** The paired columns `deposit_*` and `final_payment_*` repeat the same kind of value in one row, so each
payment becomes its own row in a PAYMENT table. Every column now holds one value. Keys: booking line = (`booking_id`, `item_code`);
payment = (`booking_id`, `payment_type`).

**BOOKING_LINE (1NF)**

{md(S[one_line_cols])}

**PAYMENT (1NF)**

{md(PAY1)}

## 2NF – Second Normal Form
**Dependency removed: partial dependency.** In BOOKING_LINE the key is (`booking_id`, `item_code`), but booking details
(dates, event type, venue, customer, staff, status) depend only on `booking_id`, and item details (name, category, supplier, stock) depend only on `item_code`.
They move out. Only facts about the booking-and-item pair (quantity, agreed rate, return details) stay.

**RESERVATION (key: booking_id)**

{md(RES2)}

**EQUIPMENT (key: item_code)**

{md(EQ2)}

**RESERVATION_ITEM (key: booking_id + item_code)**

{md(RI2)}

## 3NF – Third Normal Form
**Dependency removed: transitive dependency.** Each split below removes a column that depends on another non-key column, not on the key itself.

- `customer_type` and `customer_district` depend on `customer_code`, which itself depends on `booking_id` → transitive dependency removed into a new **CUSTOMER** table.
- `customer_district` is a repeated text value (and may be spelled in several ways) → district names move to **DISTRICT**, so each name is stored once.
- `staff_role` depends on `staff_code`, not on the booking → new **STAFF** table.
- `category` and `supplier` are repeated text values that describe their own things, not the equipment item → **CATEGORY** and **SUPPLIER** lookup tables.
- `event_type` is a repeated value with its own meaning → **EVENT_TYPE** lookup table.
- Return details depend on the booking-item pair and are a separate event (they happen later and may not exist) → **RETURN_RECORD**.
- The junction **RESERVATION_ITEM** resolves the many-to-many relationship between RESERVATION and EQUIPMENT.

**DISTRICT**

{md(DIST3)}

**CUSTOMER**

{md(CUST3)}

**STAFF**

{md(STAFF3)}

**EVENT_TYPE**

{md(ET3)}

**CATEGORY**

{md(CAT3)}

**SUPPLIER**

{md(SUP3)}

**EQUIPMENT**

{md(EQ3)}

**RESERVATION**

{md(RES3)}

**RESERVATION_ITEM** (junction)

{md(RI3)}

**PAYMENT**

{md(PAY3)}

**RETURN_RECORD** (linked to the reservation item by reservation_id + equipment_id; becomes `reservation_item_id` in the ERD)

{md(RET3)}

## Result
Eleven tables, each with one fact per row: DISTRICT, CUSTOMER, EVENT_TYPE, STAFF, CATEGORY, SUPPLIER, EQUIPMENT,
RESERVATION, RESERVATION_ITEM, PAYMENT, RETURN_RECORD. See `erd.png` and `data_dictionary.md`.
"""
open("docs/design/normalization.md","w").write(norm)
print(quality_md[:1500]); print("\nWrote data/quality_report.md and docs/design/normalization.md")

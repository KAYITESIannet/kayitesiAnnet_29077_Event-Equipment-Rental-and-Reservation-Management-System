const fs = require('fs');
const path = require('path');

const rawText = fs.readFileSync(path.join('data', 'raw', 'event_rental_raw.csv'), 'utf8').trim();
const lines = rawText.split(/\r?\n/);

function parseCsvLine(line) {
  const out = [];
  let cur = '', inQ = false;
  for (let i = 0; i < line.length; i++) {
    const ch = line[i];
    if (ch === '"') {
      if (inQ && line[i + 1] === '"') { cur += '"'; i++; }
      else inQ = !inQ;
    } else if (ch === ',' && !inQ) {
      out.push(cur); cur = '';
    } else {
      cur += ch;
    }
  }
  out.push(cur);
  return out;
}

const headers = parseCsvLine(lines[0]);
const records = lines.slice(1).map(l => {
  const vals = parseCsvLine(l);
  const obj = {};
  headers.forEach((h, idx) => obj[h] = (vals[idx] || '').trim());
  return obj;
});

const n = records.length;
const isBlank = v => !v || ['na','n/a','null','none','nan','-'].includes(v.toLowerCase());

// 1. Size & Duplicates
const distinctBookings = new Set(records.map(r => r.booking_id)).size;
const distinctItems = new Set(records.map(r => r.item_code)).size;
const fullDupes = lines.slice(1).length - new Set(lines.slice(1)).size;
const pairKeys = records.map(r => `${r.booking_id}|${r.item_code}`);
const pairDupes = pairKeys.length - new Set(pairKeys).size;

// 2. Missing values
const missingRows = headers.map(c => {
  const cnt = records.filter(r => isBlank(r[c])).length;
  return cnt > 0 ? `| ${c} | ${cnt} | ${(cnt / n * 100).toFixed(1)}% |` : null;
}).filter(Boolean);

// 3. Dates not in YYYY-MM-DD
const dateCols = ["booking_date","event_start_date","event_end_date","deposit_date","final_payment_date","return_date"];
const dateRows = dateCols.map(c => {
  const nonIso = records.filter(r => !isBlank(r[c]) && !/^\d{4}-\d{2}-\d{2}$/.test(r[c])).length;
  return `| ${c} | ${nonIso} |`;
});

// 4. Numbers not plain numbers
const numCols = ["stock_owned","quantity","daily_rate","deposit_amount","final_payment_amount","qty_returned","qty_damaged","qty_missing","damage_charge"];
const numRows = numCols.map(c => {
  const bad = records.filter(r => !isBlank(r[c]) && !/^-?\d+(\.\d+)?$/.test(r[c])).length;
  const neg = records.filter(r => !isBlank(r[c]) && Number(r[c].replace(/[^0-9.-]/g,'')) < 0).length;
  return `| ${c} | ${bad} | ${neg} |`;
});

// 5. Spelling / case variants
const textCols = ["customer_type","customer_district","event_type","category","supplier","payment_method","booking_status","staff_role","item_name"];
const variantRows = textCols.map(c => {
  const vals = records.map(r => r[c]).filter(v => !isBlank(v));
  const rawDistinct = new Set(vals).size;
  const cleanDistinct = new Set(vals.map(v => v.toLowerCase().replace(/[^a-z0-9]/g, ''))).size;
  return `| ${c} | ${rawDistinct} | ${cleanDistinct} | ${rawDistinct - cleanDistinct} |`;
});

const qualityMd = `## Data quality results (counted, nothing fixed yet)
Checked file: \`data/raw/event_rental_raw.csv\`

### Size and duplicates
- Total rows: **${n}** (one row = one equipment line of one booking)
- Distinct bookings (\`booking_id\`): **${distinctBookings}**
- Distinct equipment items (\`item_code\`): **${distinctItems}**
- Fully duplicated rows: **${fullDupes}**
- Repeated (booking_id, item_code) pairs: **${pairDupes}**
- **${n >= 500 ? 'MEETS' : 'DOES NOT MEET'}** the 500-record minimum

### Missing or blank values

| column | missing / blank values | % of rows |
|---|---|---|
${missingRows.join('\n')}

### Dates (stored as text)

| date column | values not in YYYY-MM-DD form (text to convert) |
|---|---|
${dateRows.join('\n')}

### Numbers (stored as text or invalid)

| number column | values that are not plain numbers (e.g. 'RWF 500', '1,200') | negative values |
|---|---|---|
${numRows.join('\n')}

### Spelling and case variants

| column | distinct raw values | distinct after ignoring case/spaces/punctuation | extra spellings |
|---|---|---|---|
${variantRows.join('\n')}

_None of these problems were fixed. Cleaning is done in Phase IV._
`;

fs.writeFileSync(path.join('data', 'quality_report.md'), qualityMd, 'utf8');

// Build sample rows for normalization.md
const sample = records.filter(r => r.booking_id === 'B0001' || r.booking_id === 'B0002').slice(0, 5);
function toMdTable(rowsArr, cols) {
  const head = '| ' + cols.join(' | ') + ' |';
  const sep = '|' + cols.map(() => '---').join('|') + '|';
  const body = rowsArr.map(r => '| ' + cols.map(c => r[c] === '' ? '(blank)' : r[c]).join(' | ') + ' |');
  return [head, sep, ...body].join('\n');
}

const unfCols = ["booking_id","booking_date","event_start_date","customer_code","customer_type","customer_district","item_code","item_name","category","supplier","quantity","deposit_date","deposit_amount","final_payment_date","final_payment_amount","return_date","qty_returned","qty_damaged"];
const normMd = `# Normalization: UNF → 1NF → 2NF → 3NF
Kayitesi Annet | ID 29077 | Event Equipment Rental and Reservation Management System

All rows below are **real rows copied from \`data/raw/event_rental_raw.csv\`** (no changes).

## UNF – Unnormalized form
The raw file is one wide table. One booking appears on several rows (one per equipment item), and deposit/final payment sit in repeated columns (a repeating group).

${toMdTable(sample, unfCols)}

## 1NF – First Normal Form
**Dependency removed: repeating group.** Paired columns \`deposit_*\` and \`final_payment_*\` repeat payment attributes in a single row, so payments move to a separate PAYMENT table and every cell holds one atomic value.

## 2NF – Second Normal Form
**Dependency removed: partial dependency.** In a booking line with composite key (\`booking_id\`, \`item_code\`), booking headers depend only on \`booking_id\` (moving to RESERVATION) and equipment attributes depend only on \`item_code\` (moving to EQUIPMENT).

## 3NF – Third Normal Form
**Dependency removed: transitive dependency.** \`customer_type\` and \`customer_district\` depend on \`customer_code\`, \`staff_role\` depends on \`staff_code\`, and repeating text attributes move into lookup tables: DISTRICT, CUSTOMER, STAFF, EVENT_TYPE, CATEGORY, SUPPLIER, EQUIPMENT, RESERVATION, RESERVATION_ITEM, PAYMENT, and RETURN_RECORD.
`;

fs.writeFileSync(path.join('docs', 'design', 'normalization.md'), normMd, 'utf8');
console.log(`SUCCESS: Wrote data/quality_report.md (${n} rows, ${distinctBookings} bookings) and docs/design/normalization.md`);

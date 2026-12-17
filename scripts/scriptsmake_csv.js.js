const fs = require('fs');
const path = require('path');

let seed = 29077;
function rand() {
  seed = (seed * 1664525 + 1013904223) % 4294967296;
  return seed / 4294967296;
}
function pick(arr) { return arr[Math.floor(rand() * arr.length)]; }
function randInt(min, max) { return Math.floor(rand() * (max - min + 1)) + min; }

const headers = [
  "booking_id","booking_date","event_start_date","event_end_date","event_type","venue",
  "customer_code","customer_type","customer_district","staff_code","staff_role","item_code","item_name",
  "category","supplier","stock_owned","quantity","daily_rate","deposit_date","deposit_amount",
  "final_payment_date","final_payment_amount","payment_method","return_date","qty_returned",
  "qty_damaged","qty_missing","damage_charge","booking_status"
];

const districts = ["Gasabo", "Kicukiro", "Nyarugenge", "gasabo ", "KICUKIRO", "Rwamagana", "Musanze", "Huye"];
const custTypes = ["Individual", "Company", "Church", "School", "NGO", "ngo", "company "];
const eventTypes = ["Wedding", "Conference", "Corporate Gala", "Birthday Party", "Funeral", "Graduation", "wedding"];
const venues = ["Kigali Convention Area", "Remera Grounds", "Kimihurura Hall", "Kicukiro Centre", "Nyarugenge Arena", "Gikondo Expo Grounds", ""];
const staffList = [
  { code: "S01", role: "Rental Clerk" },
  { code: "S02", role: "Rental Clerk" },
  { code: "S03", role: "Manager" },
  { code: "S04", role: "Warehouse Staff" }
];
const items = [
  { code: "E001", name: "Plastic Chair", cat: "Seating", sup: "", stock: 500, rate: 500 },
  { code: "E002", name: "VIP Banquet Chair", cat: "Seating", sup: "Kigali Events Supply", stock: 200, rate: 1500 },
  { code: "E003", name: "100-Seater Marquee Tent", cat: "Tents", sup: "Rwanda Tent Makers", stock: 15, rate: 80000 },
  { code: "E004", name: "50-Seater Gazebo Tent", cat: "Tents", sup: "", stock: 25, rate: 45000 },
  { code: "E005", name: "Round Banquet Table", cat: "Tables", sup: "Kigali Events Supply", stock: 80, rate: 5000 },
  { code: "E006", name: "Rectangular Buffet Table", cat: "Tables", sup: "", stock: 60, rate: 4000 },
  { code: "E007", name: "PA Sound System Set", cat: "Sound", sup: "ProAudio Kigali", stock: 10, rate: 60000 },
  { code: "E008", name: "Wireless Microphone Pair", cat: "Sound", sup: "ProAudio Kigali", stock: 20, rate: 15000 },
  { code: "E009", name: "Stage Lighting Truss", cat: "Lighting", sup: "BrightLight Ltd", stock: 8, rate: 50000 },
  { code: "E010", name: "Chafing Dish Set", cat: "Tableware", sup: "", stock: 100, rate: 3000 }
];
const payMethods = ["Mobile Money", "Cash", "Bank", "MoMo", "cash "];
const statuses = ["Closed", "Confirmed", "Issued", "Pending", "Cancelled", "closed"];

function fmtDate(d, slash = false) {
  const yyyy = d.getFullYear();
  const mm = String(d.getMonth() + 1).padStart(2, '0');
  const dd = String(d.getDate()).padStart(2, '0');
  return slash ? `${dd}/${mm}/${yyyy}` : `${yyyy}-${mm}-${dd}`;
}

const customers = Array.from({ length: 65 }, (_, i) => ({
  code: `C${String(i + 1).padStart(3, '0')}`,
  type: pick(custTypes),
  district: pick(districts)
}));

const rows = [];
let bookingNum = 1;

while (rows.length < 520) {
  const bId = `B${String(bookingNum).padStart(4, '0')}`;
  const cust = pick(customers);
  const stf = pick(staffList);
  const evType = pick(eventTypes);
  const venue = pick(venues);
  const status = pick(statuses);
  const payMethod = pick(payMethods);

  const start = new Date(2025, randInt(0, 11), randInt(1, 25));
  const bookDate = new Date(start);
  bookDate.setDate(start.getDate() - randInt(3, 20));
  const end = new Date(start);
  end.setDate(start.getDate() + randInt(0, 3));

  const slashDates = rand() < 0.12;
  const bDateStr = rand() < 0.04 ? "" : fmtDate(bookDate, slashDates);
  const sDateStr = fmtDate(start, slashDates);
  const eDateStr = fmtDate(end, slashDates);

  const numItems = randInt(2, 5);
  const shuffled = [...items].sort(() => rand() - 0.5).slice(0, numItems);

  let bookingTotal = 0;
  const lineData = shuffled.map(it => {
    const qty = it.cat === "Seating" ? randInt(20, 150) : (it.cat === "Tents" ? randInt(1, 3) : randInt(1, 10));
    bookingTotal += qty * it.rate;
    return { it, qty };
  });

  const depAmt = Math.round(bookingTotal * 0.4);
  const finAmt = bookingTotal - depAmt;
  const dirtyMoney = rand() < 0.08;
  const depStr = dirtyMoney ? `RWF ${depAmt.toLocaleString()}` : String(depAmt);
  const finStr = status === "Pending" || status === "Cancelled" ? "" : String(finAmt);
  const depDateStr = bDateStr || fmtDate(bookDate, false);
  const finDateStr = finStr ? fmtDate(end, false) : "";

  for (const { it, qty } of lineData) {
    const isReturned = (status === "Closed" || status === "closed");
    const damaged = isReturned && rand() < 0.1 ? randInt(1, Math.min(2, qty)) : 0;
    const missing = isReturned && rand() < 0.05 ? 1 : 0;
    const returned = isReturned ? Math.max(0, qty - damaged - missing) : "";
    const dmgCharge = (damaged + missing) > 0 ? String((damaged + missing) * it.rate * 2) : (isReturned ? "0" : "");
    const retDate = isReturned ? fmtDate(new Date(end.getTime() + 86400000), false) : "";

    const row = [
      bId, bDateStr, sDateStr, eDateStr, evType, venue,
      cust.code, cust.type, cust.district, stf.code, stf.role, it.code, it.name,
      it.cat, it.sup, String(it.stock), String(qty), String(it.rate), depDateStr, depStr,
      finDateStr, finStr, payMethod, retDate, String(returned),
      isReturned ? String(damaged) : "", isReturned ? String(missing) : "", dmgCharge, status
    ];
    rows.push(row);
  }
  bookingNum++;
}

for (let i = 0; i < 8; i++) {
  rows.push([...rows[i * 15]]);
}

function toCsvLine(arr) {
  return arr.map(v => (v.includes(',') || v.includes('"')) ? `"${v.replace(/"/g, '""')}"` : v).join(',');
}

const csvContent = [headers.join(','), ...rows.map(toCsvLine)].join('\n');
fs.writeFileSync(path.join('data', 'raw', 'event_rental_raw.csv'), csvContent, 'utf8');
console.log(`SUCCESS: Generated ${rows.length} rows across ${bookingNum - 1} bookings in data/raw/event_rental_raw.csv`);

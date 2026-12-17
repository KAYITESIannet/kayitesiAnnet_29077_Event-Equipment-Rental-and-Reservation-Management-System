# Data dictionary (logical design)
Kayitesi Annet | ID 29077 | Event Equipment Rental and Reservation Management System

Oracle data types and sizes are left out on purpose; they are added in Phase IV. PK = primary key, FK = foreign key.

## Relationships (crow's-foot, see `erd.png`)
| Parent (one) | Child (many) | Meaning | Child side optionality |
|---|---|---|---|
| DISTRICT | CUSTOMER | A district has zero or many customers | each customer must have a district |
| CUSTOMER | RESERVATION | A customer makes zero or many reservations | each reservation must have a customer |
| EVENT_TYPE | RESERVATION | An event type classifies zero or many reservations | mandatory |
| STAFF | RESERVATION | A staff member handles zero or many reservations | mandatory |
| RESERVATION | RESERVATION_ITEM | A reservation contains one or many items | each reservation must have at least one line |
| EQUIPMENT | RESERVATION_ITEM | An item is rented on zero or many lines | mandatory |
| CATEGORY | EQUIPMENT | A category groups zero or many items | mandatory |
| SUPPLIER | EQUIPMENT | A supplier supplies zero or many items | optional (owned items have none) |
| RESERVATION | PAYMENT | A reservation has zero or many payments | mandatory |
| RESERVATION_ITEM | RETURN_RECORD | A line has zero or one return record (one to one, optional) | mandatory |
| STAFF | RETURN_RECORD | A staff member inspects zero or many returns | mandatory |

RESERVATION and EQUIPMENT have a many-to-many relationship, resolved by the junction table RESERVATION_ITEM.

## DISTRICT
Rwandan districts where customers are located.

| Column | Meaning | Key / rule |
|---|---|---|
| district_id | Unique number for the district | PK, required, unique |
| district_name | Name of the district | required, unique |

## CUSTOMER
Customers who rent equipment (anonymous code only, no names or phone numbers).

| Column | Meaning | Key / rule |
|---|---|---|
| customer_id | Unique number for the customer | PK, required, unique |
| customer_code | Anonymous code that replaces the customer's identity (e.g. C017) | required, unique |
| customer_type | Kind of customer: individual, company, church, school, NGO | required |
| district_id | District where the customer is based | FK to DISTRICT, required |

## EVENT_TYPE
Kinds of events that equipment is rented for.

| Column | Meaning | Key / rule |
|---|---|---|
| event_type_id | Unique number for the event type | PK, required, unique |
| type_name | Name, e.g. Wedding, Conference, Funeral | required, unique |

## STAFF
Employees who record bookings and inspect returns (anonymous code only).

| Column | Meaning | Key / rule |
|---|---|---|
| staff_id | Unique number for the staff member | PK, required, unique |
| staff_code | Anonymous staff code (e.g. S02) | required, unique |
| staff_role | Role: Rental Clerk, Warehouse Staff or Manager | required |

## CATEGORY
Groups of equipment.

| Column | Meaning | Key / rule |
|---|---|---|
| category_id | Unique number for the category | PK, required, unique |
| category_name | Name, e.g. Seating, Tents, Sound, Tableware | required, unique |

## SUPPLIER
Outside companies that supply equipment (not every item has one).

| Column | Meaning | Key / rule |
|---|---|---|
| supplier_id | Unique number for the supplier | PK, required, unique |
| supplier_name | Supplier business name | required, unique |

## EQUIPMENT
Each type of equipment the business owns and rents.

| Column | Meaning | Key / rule |
|---|---|---|
| equipment_id | Unique number for the equipment item | PK, required, unique |
| item_code | Business code for the item | required, unique |
| item_name | Description, e.g. Plastic chair | required |
| stock_owned | Total units the business owns | required |
| standard_daily_rate | Normal rental price per unit per day | required |
| category_id | Category of the item | FK to CATEGORY, required |
| supplier_id | Supplier, if the item is not owned outright | FK to SUPPLIER, optional |

## RESERVATION
One booking by one customer for one event (the booking header).

| Column | Meaning | Key / rule |
|---|---|---|
| reservation_id | Unique number for the reservation | PK, required, unique |
| booking_ref | Booking number from the raw data (booking_id) | required, unique |
| booking_date | Date the booking was made | required |
| event_start_date | First day equipment is needed | required |
| event_end_date | Last day equipment is needed | required |
| venue | Place where the event happens | optional |
| status | Pending, Confirmed, Issued, Closed or Cancelled | required |
| customer_id | Customer who booked | FK to CUSTOMER, required |
| event_type_id | Type of event | FK to EVENT_TYPE, required |
| staff_id | Clerk who handled the booking | FK to STAFF, required |

## RESERVATION_ITEM
Junction table: which equipment, and how many, is on which reservation.

| Column | Meaning | Key / rule |
|---|---|---|
| reservation_item_id | Unique number for the line | PK, required, unique |
| reservation_id | Reservation the line belongs to | FK to RESERVATION, required |
| equipment_id | Equipment item rented | FK to EQUIPMENT, required (reservation_id + equipment_id is unique) |
| quantity | Units rented | required |
| agreed_daily_rate | Price per unit per day agreed for this booking | required |

## PAYMENT
Money received for a reservation (deposit and final payment).

| Column | Meaning | Key / rule |
|---|---|---|
| payment_id | Unique number for the payment | PK, required, unique |
| reservation_id | Reservation being paid | FK to RESERVATION, required |
| payment_type | Deposit, Final or Damage charge | required |
| payment_date | Date money was received | required |
| amount | Amount received in RWF | required |
| payment_method | Cash, mobile money or bank | required |

## RETURN_RECORD
Result of inspecting one rented line when it is returned.

| Column | Meaning | Key / rule |
|---|---|---|
| return_id | Unique number for the return record | PK, required, unique |
| reservation_item_id | The rented line being returned | FK to RESERVATION_ITEM, required, unique (one return per line) |
| staff_id | Warehouse staff who inspected | FK to STAFF, required |
| return_date | Date items came back | required |
| qty_returned | Units returned in good condition | required |
| qty_damaged | Units returned damaged | required (0 if none) |
| qty_missing | Units not returned | required (0 if none) |
| damage_charge | Charge for damaged or missing units, in RWF | optional (blank or 0 if none) |

## Business rules for later phases
- Total booked quantity of an item on overlapping dates must not exceed `stock_owned` (enforced by PL/SQL in Phase V/VI).
- Every create or update will also be written to an audit log (AUDIT_LOG, designed in Phase VI).
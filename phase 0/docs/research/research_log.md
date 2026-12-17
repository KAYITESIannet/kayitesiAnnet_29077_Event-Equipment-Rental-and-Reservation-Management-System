# Phase 0 Research Log
**Project:** Event Equipment Rental and Reservation Management System Using Oracle PL/SQL  
**Student:** Kayitesi Annet | **Student ID:** 29077  
**Course:** INSY 8311 – Database Development with PL/SQL  
**Research date:** 26 November 2026

> Read the sources before final submission. The notes below are a research starting point based on the published abstracts, official report summaries, and product/technical pages reviewed. Do not claim that a source was fully read if you only reviewed its abstract or summary.

## Research log

| # | Source (APA) | Type | Link | Key finding | Gap / use in this project |
|---|---|---|---|---|---|
| 1 | Firouz, M., Li, L., & Keskin, B. B. (2022). Managing equipment rentals: Unreliable fleet, impatient customers, and finite commitment capacity. *Production and Operations Management, 31*(11), 3963–3981. | Research paper | https://doi.org/10.1111/poms.13796 | Rental equipment availability depends on fleet size, returns, breakdowns and the firm's ability to commit equipment to rentals. | Supports tracking availability by rental period and recording equipment condition. It is an operations model, not an event-rental database design. |
| 2 | Anandarao, H., & Ramli, A. A. (2025). Moxsha Equipment Rental and Decoration Services Management System. *Applied Information Technology and Computer Science, 6*(2), 1624–1643. | Research paper | https://periodical.uthm.edu.my/index.php/aitcs/article/view/20433 | The study reports manual booking and administrative problems at an event rental/decor business, including double bookings, scheduling issues and miscommunication. It describes a mobile customer app and web admin system with availability and payment features. | Directly related to event equipment rental. The proposed project differs by implementing the database and business rules with Oracle PL/SQL. |
| 3 | Rwanda Development Board. (2025). *Rwanda Development Board annual report 2024*. | Report/statistics | https://rdb.rw/ar/Annual-report-2024.pdf | The report states that Rwanda hosted 115 events and welcomed 52,315 delegates in 2024; MICE revenue was USD 84.8 million. | Shows the local events/MICE sector is economically relevant. It does not measure rental booking errors or equipment losses. |
| 4 | Rentman. (n.d.). *Event rental software*. | Existing system | https://rentman.io/event-rental | Rentman describes inventory, bookings, quotes, payments, returns, real-time availability and conflict warnings for event rental teams. | Shows that commercial integrated systems already exist. This project is a focused academic Oracle PL/SQL prototype, not a claim that no existing system exists. |
| 5 | Primary data to be collected from event-equipment rental businesses in Rwanda (dataset not yet collected). | Dataset – planned primary collection | Permission and collection evidence to be added | The system needs records for equipment, reservations, reservation line items, payments and returns. | **Not complete yet.** Obtain permission and collect at least a few hundred anonymised records, or ask the instructor to approve an alternative. Do not use fabricated data as real data. |
| 6 | Oracle. (2025). *Database PL/SQL Language Reference: PL/SQL triggers*. | Technical source | https://docs.oracle.com/en/database/oracle/oracle-database/21/lnpls/plsql-triggers.html | Oracle explains that triggers are PL/SQL units invoked automatically when specified database events occur. | Supports using triggers for selected validation and audit tasks. Procedures, constraints and transaction-safe logic must also be designed. |

## Research questions
1. What inventory and scheduling problems do event equipment rental businesses face?
2. How can a database check equipment availability across overlapping reservation dates?
3. How should payments, deposits, balances and returns be recorded?
4. How do existing event rental systems manage inventory and bookings?
5. Which Oracle PL/SQL features can enforce the business rules?
6. What real, permission-based dataset can be collected for development and testing?

## Problem understanding
Event rental businesses need to know what equipment they own, how many units are usable, which units are reserved for each date, what has been paid, and what has been returned. A system should not only compare a requested quantity with the total quantity owned. It should also account for other confirmed reservations that overlap the requested rental period, plus damaged, missing or unavailable items.

## Research summary
The research supports the importance of availability, equipment condition, reservation scheduling and payment records in rental operations. The Rwanda Development Board report gives local context for the events sector. Rentman demonstrates that integrated event-rental software is already available. The proposed project will focus on a small, locally adaptable database prototype using Oracle Database and PL/SQL.

## Research gaps
- The sources reviewed do not quantify how often Rwandan event-equipment rental businesses experience double bookings, damaged items or unpaid balances.
- The Moxsha study is closely related to event equipment rental, but its technology stack differs from the Oracle PL/SQL approach planned here.
- No verified public dataset containing event equipment rental transactions was identified in this research.
- Local interviews or a short survey are needed to confirm the real workflow and requirements.

## Dataset collection plan (required work)
Ask 2–5 event-equipment rental businesses whether they can provide anonymised historical records or allow a short interview. Explain that the data is for an AUCA academic project. Collect only fields needed for the database; do not collect customer names, phone numbers, addresses or other personal identifiers.

Suggested record groups:
- Equipment: item code, category, item description, quantity owned, rental rate, condition.
- Reservations: reservation code, event start date, event end date, reservation status.
- Reservation details: reservation code, item code, quantity requested, agreed rate.
- Payments: payment reference, reservation code, amount, date, payment method, status.
- Returns: reservation code, item code, quantity returned, quantity damaged, quantity missing, inspection date.

Target at least a few hundred records as required by the course brief. Record permission, date range, source, format, row count, fields and any cleaning. If businesses cannot provide records, ask the lecturer whether a survey-based dataset or a clearly labelled test dataset is acceptable. Never describe generated test records as real business data.

## APA references
1. Firouz, M., Li, L., & Keskin, B. B. (2022). Managing equipment rentals: Unreliable fleet, impatient customers, and finite commitment capacity. *Production and Operations Management, 31*(11), 3963–3981. https://doi.org/10.1111/poms.13796
2. Anandarao, H., & Ramli, A. A. (2025). Moxsha Equipment Rental and Decoration Services Management System. *Applied Information Technology and Computer Science, 6*(2), 1624–1643. https://periodical.uthm.edu.my/index.php/aitcs/article/view/20433
3. Rwanda Development Board. (2025). *Rwanda Development Board annual report 2024*. https://rdb.rw/ar/Annual-report-2024.pdf
4. Rentman. (n.d.). *Event rental software*. https://rentman.io/event-rental
5. Oracle. (2025). *Database PL/SQL Language Reference: PL/SQL triggers*. https://docs.oracle.com/en/database/oracle/oracle-database/21/lnpls/plsql-triggers.html

## Status
- [x] Two research papers identified.
- [x] One Rwanda report/statistical source identified.
- [x] One existing system reviewed.
- [ ] Dataset collected and documented – outstanding.
- [x] One Oracle technical source identified.
- [ ] Local business interviews / requirements confirmation – outstanding.

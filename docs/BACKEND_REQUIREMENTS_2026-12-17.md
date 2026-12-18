# DaalSetu: backend changes needed for the app bugs (17 Dec 2026)

The app side of these bugs is already fixed. Each item below lists what the server must do,
and how the app team will test it once it is live. The ticket links are in ClickUp, list "Dalsetu App".

---

## 1. Create Offer by Admin fails (Urgent): `POST /api/products/`
Ticket: "Admin - Unable to create a new offer in the Admin App".

Since 9 Dec the app can send a **price unit smaller than the quantity unit**, for example
`quantity_unit: "ton"` with `amount_unit: "qtl"` (the price is per quintal).

Please confirm or fix:
- The endpoint accepts `amount_unit` different from `quantity_unit` (kg ≤ qtl ≤ ton).
- It accepts `visible_branch_ids` (a list of ints), `delivery_from`, `delivery_to` and `deal_expiry_datetime` (`YYYY-MM-DDTHH:MM`).
- On success it returns **201** with the new offer's `id`, either at the top or under `data`.
- On a validation error it returns **400** with `{"errors": {"<field>": ["<reason>"]}}`. The app now shows this reason on screen.

**How we test:** Admin > Create Offer > quantity 10 TON, price 4000 per QTL, one branch > Create. The offer must appear in Offers. A wrong field must show the server's reason on screen.

## 2. Transport bids: live updates and speed
Tickets: "Transport Bids sheet slow and no auto-refresh" (and the shared bidding tickets).

1. **New socket event `transport_bid.updated`** on `/ws/realtime/`, sent when a bid is placed, countered, accepted, rejected or withdrawn:
   `{"event": "transport_bid.updated", "event_id": "<uuid>", "entity_id": "<contract id>", "data": {"bid_id": 12, "status": "accepted"}}`
   It goes to the Admin / Sub Admin of the contract and to the transporter. Until it exists, the app reloads the sheet every 10 seconds.
2. **Speed of `GET /api/transport-bids/?contract_id=<id>`**: it should answer in under 1 second. Please check for N+1 queries (`select_related` / `prefetch_related` on transporter, company and negotiation history).
3. **Admin notifications** when a transporter places, accepts or rejects a bid. `redirect_url` should be `/consignments/?contract_id=<id>`.
4. **Stale counter-offer**: a counter on a bid that is already accepted, or on a contract that already has an accepted bid, must be refused with **409** and `{"detail": "This bid was already accepted."}`.

**How we test:** open Contract Details > Transport Bids as Admin. From a transporter phone, place a bid. It must show on the Admin's sheet within a few seconds, without closing the sheet.

## 3. "Consignment Ready" notification
Ticket: "Consignment Ready notification opens the Negotiation page".

- `type`: `"consignment"` (or a title that contains "Consignment").
- `redirect_url`: `/consignments/?contract_id=<id>`. **Not** a `/products/<id>/interests/<id>/negotiation/` link.
- `reference_id`: the contract id.

The app already routes on the title / type. The link above makes it certain.

**How we test:** a seller marks a consignment ready. The Admin taps the notification, from the list and from the push, and it opens Consignment Management.

## 4. Branch Reports: `GET /api/admin/dashboard/?period=<slug>`
Ticket: "Something went wrong popup twice on Branch Reports".

The app sends `period`, `timeframe` and `range`, each set to one of `today`, `this_week` or `month_mtd`. For All Time it sends no parameter.

- Always return `branch_performance` (an empty list `[]` when there is no data), with status 200.
- The endpoint is slow, and the app waits at most 15 s. Please make it faster, or add a small endpoint that returns only `branch_performance`.

**How we test:** open Branch Reports and switch Today / This Week / Month / All Time. The data shows with no error popup.

## 5. Brokerage bill details: period and rate unit
Tickets: "Period shows — — —" and "Line brokerage rate has no unit".

- The bill detail and the list must return `period_from` and `period_to` (`YYYY-MM-DD` or null) for **draft** bills too.
- Confirm what `per_quantity` means: is it ₹ per quintal always, or ₹ per the challan's `quantity_unit`? The app shows "₹ / <challan unit>". If it is always per quintal, please say so.
- Optional: send a `unit` label with each entry in `commission_types` (for example `{"value": "per_quantity", "label": "Per quantity", "unit": "₹/qtl"}`).

**How we test:** create a draft bill with Period From and To. The details must show `14/12/2026 - 20/12/2026`.

## 6. Admin dashboard "Branches" card
Ticket: "Branches card shows 1, but the Branches screen is empty".

The count comes from `/api/admin/dashboard/` (`branches`), but for a non-Super Admin the list comes from `/api/seller/branches/`.

Please tell us which endpoint lists **the same branches the count counts**. Alternatively, make `/api/admin/branches/` return the Admin's own branches.

## 7. Web panel only (Django templates / data)
- **Logout confirmation** on every web panel (Buyer, Seller, Transporter, Admin): a popup with Confirm / Cancel before logging out. The app already has this.
- **Terms & Conditions**: the link exists, but the page says "not published yet". The content must be added in Admin > Policy Pages.

---

Please reply with the server version or date when each item is live, so the app team can test it the same day.

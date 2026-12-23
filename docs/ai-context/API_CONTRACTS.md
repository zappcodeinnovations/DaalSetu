# Verified API Contracts & Endpoints

## Base URL
- Production: `https://www.daall-setu.com`
- Auth Header: `Authorization: Bearer <access_token>`

---

## 1. Authentication
- `POST /api/token/`: Obtain JWT access and refresh token.
- `POST /api/token/refresh/`: Refresh expired JWT access token.
- `POST /api/auth/login/`: User login returning user role, id, and tokens.
- `POST /api/auth/register/`: User registration.

---

## 2. User Management
- `GET /api/users/`: Retrieve paginated user list.
  - Query params: `page`, `page_size`, `role` (buyer, seller, transporter, admin, salesman), `search`.
  - Response: `{"count": int, "next": string?, "previous": string?, "results": [UserModel]}`.
- `POST /api/adduser/`: Create a new user.
  - Multipart/form-data: `mobile`, `email`, `first_name`, `last_name`, `role`, `password`, `pan_number`, `gst_number`, `gender`, `dob`, `pan_image`, `gst_image`, `tag_id`.
  - Response: `{"status": "success", "message": string, "user_id": int}`.
- `DELETE /api/users/{id}/`: Delete a user.
- `PATCH /api/users/{id}/status/`: Update user account or KYC status.

---

## 3. Brand Master & Catalog
- `GET /api/brands/`: Retrieve brands catalog.
  - Query params: `page`, `page_size`, `search`, `status` (`pending`, `active`, `inactive`, `rejected`).
  - Response: `{"count": int, "results": [AdminRecord]}`.
- `POST /api/brands/`: Create new brand.
- `PATCH /api/brands/{id}/`: Update brand details or approve (`status: 'active'`).
- `DELETE /api/brands/{id}/`: Delete brand.

---

## 4. Negotiations
- `GET /api/negotiations/{id}/`: Get negotiation history and current counter-offer.
- `POST /api/negotiations/submit/`: Submit counter-offer.
  - Payload:
    ```json
    {
      "interest_id": int,
      "price": double,
      "quantity": int,
      "packing_weight": double,
      "notes": string?
    }
    ```
  - Response: `{"status": "success", "data": {...}}`.
- `POST /api/negotiations/accept/`: Accept current terms.
- `POST /api/negotiations/reject/`: Reject counter-offer.

---

## 5. Offers
- `POST /api/offers/create/`: Create an offer (Seller, and Admin for a seller). Not `POST /api/products/`, which wants a `title`.
  - Source: backend team's correction document (Dec 2026).
  - Required: `seller_id` (Admin only; KYC-approved, in a branch), `category_id`, `amount` (whole number), `amount_unit`, `quantity` (whole number, whole bags), `quantity_unit`, `packing_weight_kg`, `loading_from`, `loading_to`.
  - Optional: `seller_company_id`, `brand_id`, `visible_branch_ids`, `tag_ids`, `delivery_from`, `delivery_to`, `deal_expiry_datetime`, `loading_location`, `description`, `remark`.
  - Units: `kg`, `qtl`, `ton`; the price unit is never larger than the quantity unit.
  - With media: multipart/form-data, `product_image` (up to 10, first is the cover), `product_video` (1), lists comma-separated (`1,2`).
  - Response: `{"success": true, "message": string, "product": {"id": int, ...}}`; error: `{"success": false, "message": string, "field": string?}`.

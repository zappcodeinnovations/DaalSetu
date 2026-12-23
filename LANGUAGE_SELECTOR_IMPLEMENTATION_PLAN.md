# DaalSetu — Language Selector Implementation Plan (Seller & Transporter)

## 1. Existing Localization Architecture (Already Built for Buyer)
The app already has a working GetX localization pipeline supporting **English (`en`)**, **Hindi (`hi`)**, **Marathi (`mr`)**, and **Gujarati (`gu`)**:

- **`lib/l10n/app_translations.dart`**:
  - `AppTranslations` (`Translations` subclass) with `fallbackLocale = Locale('en', 'US')` and `supportedLanguages`.
  - `AppTranslations.setLanguage(code)` persists the selection via `AppPreferences.setLanguageCode(...)` and calls `Get.updateLocale(option.locale)`.
  - `AppTranslations.localizeDigits(input)` converts ASCII digits `0-9` to Devanagari (`०-९`) or Gujarati (`૦-૯`) when needed.
- **`lib/widgets/language_picker_sheet.dart`**:
  - Reusable bottom sheet `showLanguagePickerSheet(context)` already wired in:
    - `lib/modules/buyer/dashboard/view/buyer_dashboard_view.dart`
    - `lib/modules/admin_catalog/view/admin_drawer.dart`
    - `lib/modules/settings/view/settings_page.dart`
- **`lib/l10n/buyer_translations.dart`**:
  - Contains `BuyerTranslations.en`, `.hi`, `.mr`, `.gu`.

---

## 2. Core Setup Changes

### Step 1: Add Language Picker Entry Points
- **`lib/modules/seller/dashboard/view/seller_dashboard_view.dart`**
  - Add the language `IconButton` in `_buildAppBar` trailing actions calling `showLanguagePickerSheet(context)` (matching `buyer_dashboard_view.dart`).
- **`lib/modules/transporter/dashboard/view/transporter_dashboard_view.dart`**
  - Add the language `IconButton` in `_buildAppBar` trailing actions calling `showLanguagePickerSheet(context)`.
- **Navigation Drawers (`lib/widgets/app_shell.dart` / `lib/modules/admin_catalog/view/admin_drawer.dart`)**
  - Ensure **App Language** is accessible from both Seller and Transporter side drawers.

### Step 2: Create Role Translation Files
- **`lib/l10n/seller_translations.dart`**: `SellerTranslations.en`, `.hi`, `.mr`, `.gu`
- **`lib/l10n/transporter_translations.dart`**: `TransporterTranslations.en`, `.hi`, `.mr`, `.gu`
- *(Optional)* **`lib/l10n/shared_translations.dart`**: Common keys shared across KYC, Profile, Contracts, Negotiation Chat, and Settings.

### Step 3: Merge Maps in `lib/l10n/app_translations.dart`
```dart
@override
Map<String, Map<String, String>> get keys => {
  'en_US': {...BuyerTranslations.en, ...SellerTranslations.en, ...TransporterTranslations.en},
  'hi_IN': {...BuyerTranslations.hi, ...SellerTranslations.hi, ...TransporterTranslations.hi},
  'mr_IN': {...BuyerTranslations.mr, ...SellerTranslations.mr, ...TransporterTranslations.mr},
  'gu_IN': {...BuyerTranslations.gu, ...SellerTranslations.gu, ...TransporterTranslations.gu},
};
```

---

## 3. Screen-by-Screen Implementation Checklist

### A. Shared Chrome, Navigation & Common Screens
- [ ] `lib/modules/nav_bar/view/nav_page.dart` — Bottom navigation labels (`Dashboard`, `Products`, `Deals`, `Shipments`, `Drivers`, `Vehicles`, `Settings`)
- [ ] `lib/widgets/dashboard_today.dart` — `DashboardQuickActions` and `DashboardTodayBoard` ("To do", tab labels, empty states, action buttons)
- [ ] `lib/widgets/account_status_card.dart` — KYC / Company / Branch pending & action banners
- [ ] `lib/widgets/dashboard_period_bar.dart` — Period selector (`All time`, `Change`, date range sheet)
- [ ] `lib/utils/kyc_lock.dart` — `KycLock.explain` modal (`KYC approval pending`, `Register your company`, `Close`, `Do KYC`, `Register Company`)
- [ ] `lib/modules/settings/view/settings_page.dart` — Settings tiles & App Language row
- [ ] `lib/modules/kyc/view/my_kyc_view.dart` & `lib/modules/kyc/view/kyc_document_tile.dart` — My KYC status, Admin's Remarks, sections A/B/C, document upload/resubmit
- [ ] `lib/modules/profile/view/profile_page.dart` & `lib/modules/profile/view/edit_profile_page.dart` — Profile details & Edit Profile form
- [ ] `lib/modules/shared/view/offer_interest_negotiation_chat_view.dart` — Deal summary, counter-offer sheet, Accept/Reject confirmation modals
- [ ] `lib/modules/contracts/view/contract_view.dart`, `contract_details_view.dart`, `contract_edit_view.dart` — Contract list, Bill Company selector, Ready for Loading, PDF download

### B. Seller Panel Screens (`lib/modules/seller/`)
#### Dashboard & Analytics
- [ ] `lib/modules/seller/dashboard/view/seller_dashboard_view.dart` — AppBar, hero card, KPI cards, empty states, "Overview KPIs" & "Business summary"
- [ ] `lib/modules/seller/dashboard/view/seller_analytics_cards.dart` — Pipeline by stage, Commodity Mix, chart legends & empty states

#### Products & Offers
- [ ] `lib/modules/seller/products/view/seller_product_view.dart` — My Products list, status badges, Interests/Stock action buttons
- [ ] `lib/modules/seller/products/view/add_product_view.dart` — Create Offer form, Category & Brand, Product Tags, Pricing & Packaging, Loading & Validity, Offer Media
- [ ] `lib/modules/seller/products/view/edit_offer_view.dart` — Edit Offer form & validation messages
- [ ] `lib/modules/seller/products/view/offer_form_style.dart` — Shared form field labels & hints
- [ ] `lib/modules/seller/products/view/offer_stock_history_view.dart` — Stock history entries
- [ ] `lib/modules/seller/products/view/seller_stock_update_dialog.dart` — Stock update popup
- [ ] `lib/modules/seller/products/view/seller_offer_interests_view.dart` — Buyer interests list per offer
- [ ] `lib/modules/seller/products/view/seller_interest_thread_view.dart` — Interest thread wrapper
- [ ] `lib/modules/seller/products/view/seller_counter_offer_dialog.dart` — Counter offer popup
- [ ] `lib/modules/seller/products/view/seller_media_gallery_view.dart` — Product photos & videos gallery

#### Categories & Masters
- [ ] `lib/modules/seller/categories/view/seller_category_view.dart` — Categories list, Add/Edit Category modal, Create Brand modal, image picker row
- [ ] `lib/modules/seller/masters/view/seller_master_management_view.dart` — Master Data (Brands & Quality Tags tabs)
- [ ] `lib/modules/seller/masters/view/seller_add_brand_dialog.dart` — Add Pulse Brand dialog
- [ ] `lib/modules/seller/masters/view/seller_add_tag_dialog.dart` — Add Quality Tag dialog

#### Buyer Requirements (RFQs)
- [ ] `lib/modules/seller/rfq/view/seller_rfq_list_view.dart` — Buyer Requirements list, search & status tabs (`All`, `Open`, `Negotiation`, `Fulfilled`)
- [ ] `lib/modules/seller/rfq/view/seller_rfq_detail_view.dart` — Requirement Details, Target Price, Your Response (`Accept Requirement`, `Negotiate`)
- [ ] `lib/modules/seller/rfq/view/seller_submit_quote_dialog.dart` — Submit quote popup
- [ ] `lib/modules/seller/rfq/view/seller_negotiation_chat_view.dart` — RFQ negotiation chat

#### Contracts, Consignments, Challans, Company, Branches & Notifications
- [ ] `lib/modules/seller/contracts/view/seller_contracts_view.dart`, `seller_contract_view.dart`, `seller_contract_detail_view.dart`
- [ ] `lib/modules/seller/consignments/view/seller_consignments_view.dart`
- [ ] `lib/modules/seller/challans/view/seller_delivery_challan_view.dart`
- [ ] `lib/modules/seller/delivery/view/seller_delivery_view.dart`, `seller_challan_details_view.dart`
- [ ] `lib/modules/seller/company/view/seller_company_view.dart`, `add_company_view.dart`
- [ ] `lib/modules/seller/branches/view/seller_branches_view.dart`, `seller_branch_view.dart`, `seller_create_branch_dialog.dart`, `seller_join_branch_dialog.dart`
- [ ] `lib/modules/seller/notifications/view/seller_notification_view.dart`
- [ ] `lib/modules/seller/common/seller_ui.dart` — Shared `SellerUi.confirm`, `SellerUi.statusChip`, snackbar titles

### C. Transporter Panel Screens (`lib/modules/transporter/`)
#### Dashboard
- [ ] `lib/modules/transporter/dashboard/view/transporter_dashboard_view.dart` — AppBar, hero card, KPI grid, Earnings & Shipments Trend, Delivery Status, Transport Types, Top Routes, SLA drivers

#### Shipments & Bidding
- [ ] `lib/modules/transporter/bidding/view/transporter_bidding_view.dart` — Active Shipment Offers tab, My Deals tab, Bid modal, Assign Vehicle & Driver modal (`Search driver by phone`, `Driver`, `Vehicle`), Delivery Challan & Bill upload

#### Drivers & Vehicles
- [ ] `lib/modules/transporter/drivers/view/transporter_drivers_view.dart`, `transporter_driver_detail.dart`, `transporter_driver_form.dart`
- [ ] `lib/modules/transporter/vehicles/view/transporter_vehicles_view.dart`, `transporter_vehicle_detail.dart`, `transporter_vehicle_form.dart`, `create_driver_sheet.dart`

#### Company, Branches, Contracts & Other Transporter Views
- [ ] `lib/modules/transporter/company/view/transporter_company_view.dart`, `transporter_company_detail.dart`, `transporter_company_form.dart`
- [ ] `lib/modules/transporter/branch/view/transporter_branch_view.dart`
- [ ] `lib/modules/transporter/contracts/view/transporter_contracts_view.dart`
- [ ] `lib/modules/transporter/kyc/view/transporter_kyc_view.dart`
- [ ] `lib/modules/transporter/notifications/view/transporter_notifications_view.dart`
- [ ] `lib/modules/transporter/offers/view/transporter_offers_view.dart`
- [ ] `lib/modules/transporter/products/view/transporter_products_view.dart`
- [ ] `lib/modules/transporter/rfq/view/transporter_rfq_view.dart`
- [ ] `lib/modules/transporter/brands/view/transporter_brands_view.dart`
- [ ] `lib/modules/transporter/categories/view/transporter_category_view.dart`
- [ ] `lib/modules/transporter/users/view/transporter_users_view.dart`

---

## 4. Implementation Rules & Best Practices
1. **Static Strings:** Replace `'Text'` with `'Text'.tr` (remove `const` where `.tr` is used).
2. **Dynamic Strings:** Use GetX named parameters: `'Hello, @name'.trParams({'name': userName})`.
3. **Avoid Long-Text Overflow:** Hindi, Marathi, and Gujarati strings are often 15–30% wider than English—use `Flexible`, `maxLines: 1`, `TextOverflow.ellipsis`, or `FittedBox(fit: BoxFit.scaleDown)` inside pill buttons, tabs, and dialog action buttons.
4. **Do Not Translate API Values / IDs:** Keep branch codes (`PUNE01`), RFQ/Contract IDs (`RFQ-...`, `JBC...`), currency symbols (`₹`), and backend status enums untouched when sending payloads to the server; translate only display labels.

---

## 5. Testing & Verification Checklist
1. **Unit Test (`test/translations_parity_test.dart`):**
   - Assert `en_US`, `hi_IN`, `mr_IN`, and `gu_IN` contain the exact same translation keys with no empty values.
2. **Widget Tests:**
   - Test language icon tap on `SellerDashboardView` and `TransporterDashboardView` opens `showLanguagePickerSheet`.
   - Test selecting `hi`, `mr`, `gu` updates `Get.locale` and persists via `AppPreferences.getLanguageCode()`.
3. **Manual Device QA:**
   - Switch language across all 4 locales on Seller and Transporter panels; verify zero RenderFlex overflow on small viewports (360dp width).

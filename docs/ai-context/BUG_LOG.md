# Bug Log & Historical Fixes

## Bug 101: Admin Create Offer Used the Wrong API (23 Dec 2026)
- **Symptom**: The Admin could not create an offer; the server answered `{"title": ["This field is required."]}`.
- **Root Cause**: `ProductService.createOffer` posted to `/api/products/` with `seller`, `company`, `brand`. The offer endpoint is `/api/offers/create/` (`seller_id`, `seller_company_id`, `brand_id`), which the Seller's form already used. This answers the open point of Bug 97.
- **Fix**: `ProductService.createOffer` now goes through `SellerServices.createOffer` (JSON, or multipart with `product_image` / `product_video`). The form sends the documented fields only. Price and quantity must be whole numbers and fill whole bags (no silent rounding); Bags is read-only because the server counts them; Brand is optional. Photos and video go in the create request, so a failed upload no longer leaves an offer behind that is then made twice. After a timeout the message says to check the Offers list first. Media upload timeout is 3 minutes for photos too (also for the Seller).
- **Files Changed**: `product_services.dart`, `seller_services.dart`, `add_product.dart`, `admin_translations.dart`, new `test/admin_create_offer_api_test.dart`.
- **Verification**: `flutter test test/admin_create_offer_api_test.dart` (**8/8 passed**, failing before the fix). Full suite: the same 46 tests fail before and after, compared by name. **Not yet tried against a server or on a phone**: check there that photos are attached and that main categories are accepted.

## Bug 100: Admin Work Guide Did Not Start on Create Challan; Dashboard Tour Stopped at the Dashboard (22 Dec 2026)
- **Symptom**: "How to create a challan" on the dashboard's "Learn the work" card opened the form but no step showed. The dashboard tour never went on to the work screens.
- **Root Cause**: (1) The guide wrapped `AdminCreateChallanView` (`adminCreateDC`, opened from a contract), but the card opens `adminCreateManualDC`, which is `AdminManualChallanView`. The test registered its own routes with the wrong screen, so it passed. (2) Nothing led from the dashboard tour to the next screen, and only two jobs had a guide.
- **Fix**: `AdminTask` now has the whole work in order: create offer, approve deal, accept transporter bid, create challan, dispatch and deliver. `AdminTaskGuide.openAll()` goes through them screen by screen ("Next work"); the dashboard tour's last step and the card's new button start it. Close or Back ends it. An empty list shows one step saying what comes first. A Sub Admin sees only what the side menu allows. The tour only explains; it never fills or submits. The highlight is now measured one frame after scrolling stops. The button that leaves an admin tour reads "Close" (बंद करा), as "Skip" (वगळा) was not understood; the Buyer tour keeps "Skip".
- **Files Changed**: `admin_task_guide.dart`, `app_tour_overlay.dart`, `dashboard_page.dart`, `admin_manual_dc_view.dart`, `admin_create_dc_view.dart`, `admin_dc_list_view.dart`, `admin_offers_list_screen.dart`, `contract_view.dart`, `admin_translations.dart`, `test/admin_task_guide_test.dart`, new `test/admin_work_tour_test.dart`.
- **Verification**: `test/admin_work_tour_test.dart` runs the whole tour on `AppPages.routes` in en/hi/mr/gu. In the rest of the suite the same tests fail as before the change (46, compared by name). Not yet checked on a phone.

## Bug 99: Admin App Tour – Wrong Step Order Text, Wrong Step Texts, No Language Choice (19 Dec 2026)
- **Symptom**: In Hindi/Marathi/Gujarati the counter read "चरण १ में से ६"; the "Trading KPIs" step described shortcuts that section does not have; the last step was titled "Quick Actions & Modules" but highlights "Activity"; a user who cannot read English could not change language during the tour.
- **Fix**: One key `Step @current of @total` (चरण १ / ६); KPI step text now lists what the section shows; last step titled "Recent Activity"; Hindi digits and Marathi "चालान" made consistent. New `showLanguageSwitcher` option (Admin tour only): language chips in the welcome box and a 🌐 button on each step card; picking a language saves it (same as the app picker) and the tour text changes at once.
- **Files Changed**: `lib/widgets/app_tour_overlay.dart`, `lib/modules/dashboard/view/dashboard_page.dart`, `lib/l10n/admin_translations.dart`, `test/admin_tour_guide_test.dart`, new `test/admin_tour_language_test.dart`.
- **Verification**: `flutter test test/admin_tour_language_test.dart` (**4/4 passed**, compile-RED before the change), `admin_tour_guide_test`, `admin_l10n_coverage_test`, `admin_localization_test`, `buyer_localization_test` pass. `buyer_tour_guide_test` times out exactly as in the pre-change baseline.

## Bug 98: Admin Panel Stayed in English After a Language Change (18–19 Dec 2026)
- **Symptom**: After picking Hindi, Marathi or Gujarati, most Admin screens, dialogs and pop-ups still showed English.
- **Root Cause**: (1) Most Admin texts had no `.tr`. (2) Many keys that did use `.tr` had no entry, and GetX silently shows the key (English) when an entry is missing. (3) Pop-ups, config labels (`admin_module_config.dart`), backend status codes and sentences built with `$variables` could not be translated as written. Some existing words were bookish.
- **Fix**: `.tr` / `trParams` on shown text only (display-only rule); AppSnackbar translates after deciding error/success; `trStatus()` for status codes; everyday wording per `LOCALIZATION_GLOSSARY.md`; about 1,100 Admin keys in all four languages. Done group by group: drawer/settings, dashboard, users, generic module screens + config, offers & deals, brokerage bills, category & complaints, roles/permissions/reports, delivery challans & transport.
- **Not translated on purpose**: server data (names, remarks, server messages), amounts, KYC/GST/brand names, the challan PDF, and `adminOnBehalfTitle()` (shared with Buyer).
- **Files Changed**: `lib/l10n/admin_translations.dart`, `lib/l10n/status_labels.dart`, `lib/utils/app_snackbar.dart`, Admin views/controllers under `lib/modules/{dashboard,users,admin_catalog,admin_dc,admin_reports,settings,admin_notification}`, `lib/widgets/admin_common_widgets.dart`.
- **Verification**: `test/admin_l10n_coverage_test.dart` (11 tests), `test/admin_localization_test.dart`, `test/app_snackbar_l10n_test.dart`, `test/status_labels_test.dart`, `test/admin_overview_kpis_l10n_test.dart`; full suite compared with the pre-change baseline (see TASK_STATE).

## Bug 97: Admin Create Offer Hid the Server's Reason (ClickUp 14yjutqjcrp)
- **Symptom**: Create Offer always said "Offer could not be created. Please verify all fields."
- **Root Cause**: `_friendlyError` only read raw JSON (`"field": ["msg"]`), but `ApiClient` throws `ApiRequestException` with a readable message, so every server reason was replaced by the general text. The new offer's id was read only as a top-level `int`.
- **Fix**: `AddProductScreen.offerErrorText()` shows the server's message; `offerIdFrom()` reads `id`, `data.id` or `product.id` (string or int).
- **Open**: The real server rejection is not yet known. Run a debug build and read `❌ API RESPONSE ERROR`, or read the message the screen now shows. Suspect: price unit different from quantity unit since `1bb9bb6`.
- **Files Changed**: `add_product.dart`
- **Verification**: `flutter test test/admin_create_offer_response_test.dart` (**5/5 passed**).

## Bug 96: Transport Bids Sheet Did Not Show New Bids (ClickUp 14yjutqj49a)
- **Root Cause**: The sheet loaded once in `initState`; no timer, no live event (the server has no transport-bid socket event).
- **Fix**: Quiet reload every `TransportBidsSheet.liveRefreshInterval` (10 s) and on `notification.created`, as a `BackgroundRefresh` (no spinner, no popup, list kept, skipped during a bid action).
- **Backend Note**: A `transport_bid.updated` event and a faster `/api/transport-bids/?contract_id=` are requested.
- **Files Changed**: `transport_bids_sheet.dart`
- **Verification**: `flutter test test/transport_bids_live_refresh_test.dart` (**1/1 passed**).

## Bug 95: Branch Reports Showed "Could not refresh" Twice (ClickUp 14yjutqjcrr)
- **Root Cause**: No guard against overlapping loads (open, pull down, refresh button); each failed load showed its own popup, and a late older answer could overwrite a newer one.
- **Fix**: One load per period at a time, a sequence number drops late answers, and a failed refresh keeps reports on screen without a popup. `loadReports()` is overridable for tests.
- **Files Changed**: `admin_reports_controller.dart`
- **Verification**: `flutter test test/branch_reports_single_fetch_test.dart` (**4/4 passed; 4/4 failed on the old code**).

## Bug 94: "Consignment Ready" Notification Opened the Negotiation (ClickUp 14yjutqj8g4)
- **Root Cause**: Routing checked the negotiation link and the offer id before the consignment type; the notice carries the offer too.
- **Fix**: `RealtimeNotificationService.isConsignmentNotice()` is checked first, in the Admin notifications list and in the banner / push tap (Admin roles only); it opens `AppRoutes.adminModule('consignments')`.
- **Files Changed**: `realtime_notification_service.dart`, `admin_notification_controller.dart`
- **Verification**: `flutter test test/consignment_ready_notification_routing_test.dart` (**3/3 passed**).

## Bug 93: User Management Listed Sub Admins (ClickUp 14yjutqh50y)
- **Root Cause**: "All" and the summary counts used every user; Sub Admins / Salesmen have their own Salesman page on the web.
- **Fix**: `UserController` lists and counts trading users only; an explicit Salesman / Sub Admin filter still lists them.
- **Files Changed**: `user_controller.dart`
- **Verification**: `flutter test test/user_management_excludes_salesman_test.dart` (**3/3 passed**).

## Bug 92: Brokerage Bill Period "— — —" and Line Rate Without a Unit (ClickUp 14yjutqj8hu, 14yjutqj8hr)
- **Fix**: `billingPeriodText()` shows "dd/MM/yyyy - dd/MM/yyyy", one date, or a single "-". `brokerageRateUnit()` puts "%" or "₹ / QTL" (from the challan's unit) beside the line rate.
- **Open**: If dates were entered but the details still show "-", the server does not return `period_from` / `period_to` for the bill (backend request sent).
- **Files Changed**: `admin_brokerage_bills_screen.dart`
- **Verification**: `flutter test test/brokerage_bill_period_and_rate_unit_test.dart` (**8/8 passed**).

## Bug 91: Download Toast Stayed On After Logout (ClickUp 14yjutqhhbf)
- **Root Cause**: In the Flutter SDK in use (3.41) a `SnackBar` with an action has `persist: true` by default; the "Delivery challan saved in Downloads. OPEN" toast never closed and stayed on the Sign In screen.
- **Fix**: `persist: false` on the app's SnackBars.
- **Files Changed**: `app_snackbar.dart`
- **Verification**: `flutter test test/snackbar_action_auto_dismiss_test.dart` (**1/1 passed**).

## Bug 90: Product Details Showed "OUT OF STOCK" (ClickUp 14yjutqh50q)
- **Fix**: `ProductDetailScreen.statusLabel()` lowercases first: "Out of Stock".
- **Files Changed**: `product_detail.dart`
- **Verification**: `flutter test test/product_detail_status_label_test.dart` (**1/1 passed**).

## Bug 89 ? KYC and company decisions left dashboards and access locks stale

Buyer, Seller and Transporter relied on notifications to update the profile and KYC card while the app stayed open. Admin had the same gap on the dashboard. The KYC list also skipped automatic updates after the first page, and the pending company count stopped updating on My Companies.

The shared account gate now checks unresolved account status every 10 seconds in the foreground. It refreshes on route return and retires an outdated KYC popup when a decision arrives. Navigation observes the profile from the first build. My KYC ignores responses from before submission and loads saved fields once on opening. Admin uses the existing visible-page refresh schedule and keeps loaded KYC pages and both company tabs in sync.

Regression tests simulate a missed notification for each role, approval with a popup open, a paused app, a second KYC page and a changed company count. The tests use simulated responses. Live delivery between devices remains unverified.

## Bug 88: Create Brokerage Bill Filled In the Optional Line Rate
- **Symptom**: Selecting a challan showed 200.0000 in "Line brokerage rate (optional)" although the default rate was 100.
- **Root Cause**: The field was filled from the server's `brokerage_rate` when the challans loaded, and was sent as an override. A default typed later was ignored for that line, so the bill could have the wrong amount.
- **Fix**: The field starts empty and its hint shows the current default rate. An empty line is sent with that default, so the amount does not depend on what the server suggests. With a default of 0 and an empty line nothing is sent and a message asks for a rate (an explicit 0 on the line is still allowed).
- **Files Changed**: `admin_brokerage_bills_screen.dart`
- **Verification**: `flutter test test/create_brokerage_bill_test.dart` (**4/4 passed**).

## Bug 87: Create Brokerage Bill Allowed a Bill Date in the Past
- **Fix**: The Bill date calendar starts today. Period From / To keep earlier dates (they cover past deliveries), and so does Edit Header on an existing draft.
- **Files Changed**: `admin_brokerage_bills_screen.dart`
- **Verification**: `flutter test test/create_brokerage_bill_test.dart`.

## Bug 86: Draft Brokerage Bill Showed "—" Instead of Its Billing Company
- **Symptom**: After choosing a billing company, the bill details (and the card in the list) showed "—".
- **Root Cause**: For a draft the server sends `billing_company` (the id) with an empty `billing_company_name` (see `bill_detail` in `test/fixtures/seller_api_samples.json`). The app read only the name.
- **Fix**: `brokerageBillCompanyName()` uses the server's name when there is one, otherwise finds the id in `?view=options` (`settings:<id>`, the value Edit Header uses). The details page loads those choices only when the name is missing, after the bill is shown.
- **Backend Note**: Sending the name for drafts too would make the extra request unnecessary.
- **Files Changed**: `admin_brokerage_bills_screen.dart`
- **Verification**: `flutter test test/bill_company_name_test.dart` (**9/9 passed**).

## Bug 85: Issue Bill and Dispatch Confirmations Were Plain, and "Confirm Dispatch" Wrapped
- **Symptom**: Both popups had only a title and abrupt text; on a small phone "Confirm Dispatch" broke onto two lines, aligned left.
- **Fix**: `DialogIconTitle` (icon badge beside the title), the text from the QA tickets, and equal one-line buttons: "Back | Issue Bill" and "Cancel | Dispatch". The bill screen's other popups pass no icon and are unchanged. `askDispatchBills()` is shared, so Admin and Seller both get the new popup; what it returns is unchanged.
- **Files Changed**: `dialog_icon_title.dart` (new), `admin_brokerage_bills_screen.dart`, `dispatch_bills_section.dart`
- **Verification**: `flutter test test/confirm_popups_layout_test.dart` (**3/3 passed**).

## Bug 84: Category Master Showed 0 Counts and Waited While Loading
- **Symptom**: The cards and tabs showed 0 beside a spinner for 2 to 3 seconds each time the page was opened.
- **Root Cause**: The counts start at 0 and were shown before the data arrived; the list also waited for `/api/brands/`, which only the form needs; nothing was kept between openings.
- **Fix**: A dash until the counts are known; the list shows as soon as `/api/categories/tree/` answers; the last list (same login, at most 5 minutes old, memory only) shows at once on reopening and is refreshed quietly. The form says "Loading brands…", and a failed load offers Retry.
- **Not Covered**: The first opening still takes as long as `/api/categories/tree/`. Its response time has not been measured.
- **Files Changed**: `admin_category_master_controller.dart`, `admin_category_master_screen.dart`
- **Verification**: `flutter test test/category_master_loading_test.dart` (**6/6 passed**).

## Bug 83: View Deal History Needed an Extra Click
- **Symptom**: "View Deal History" opened the Manage Offer popup, and History had to be tapped again.
- **Fix**: `OfferInterestsDialog(openOnlyHistory: true)`: for an admin and one buyer, the negotiation replaces the popup once it has loaded. With several buyers, a deal taken as posted (no negotiation) or a failed load, the popup shows as before. "Manage Deal" is unchanged.
- **Files Changed**: `offer_interests_dialog.dart`, `product_view.dart`, `product_detail.dart`
- **Verification**: `flutter test test/view_deal_history_test.dart` (**7/7 passed**).

## Bug 82: Product Gallery Was Black in the Light Theme (Admin Products)
- **Root Cause**: `offer_media_viewer.dart` used fixed black colours.
- **Fix**: An opt-in `followTheme` flag, used only by Admin Products. The gallery and photos follow the light theme; the default stays black for every other screen, and a full-screen video is always black.
- **Files Changed**: `offer_media_viewer.dart`, `product_view.dart`
- **Verification**: `flutter test test/offer_media_viewer_test.dart`.

## Bug 81: Category Requests Details Layout
- **Symptom**: Requested Categories sat under its label while the other fields sat beside theirs.
- **Root Cause**: `_buildField()` chose the long-text layout from the length of the raw server value (a list of maps), not the text shown.
- **Fix**: `_buildCategoryRequest()` shows this module's fields in boxes, as in the QA layout, with one category on each line. The other modules keep `_buildSection()` / `_buildField()` unchanged.
- **Files Changed**: `admin_record_detail_screen.dart`, `admin_module_config.dart` (labels of `category_requests` only)
- **Verification**: `flutter test test/category_request_details_layout_test.dart` (**5/5 passed**).

## Bug 80: Platform Overview Cards Opened the Wrong Tab
- **Symptom 1**: The Buyers and Sellers (and Transporters) cards opened User Management on "All".
- **Symptom 2**: The Active companies card opened Registered Company on "Pending" instead of "Approved".
- **Root Cause**: `_openOverview()` opened the pages without saying which tab was wanted, so each page used its default.
- **Fix**: The cards send `role` / `approval_status` as route arguments. `UserController` and `SellerCompanyController` read them in `onInit()` and accept only their own tabs. Every other way into these pages keeps the default, including the dashboard's company approvals (Pending).
- **Files Changed**:
  - `lib/modules/dashboard/view/dashboard_page.dart`
  - `lib/modules/users/controller/user_controller.dart`
  - `lib/modules/seller/company/controller/seller_company_controller.dart`
- **Verification**: `flutter test test/dashboard_card_filters_test.dart` (**3/3 passed**).

## Bug 79: Six Admin UI Tickets (Company Preview, Approve Messages, Challans, Analytics Dates, Category Requests)
- **Symptom 1**: The PAN Card / GST preview in Registered Company seemed to have no close (X) button.
- **Root Cause 1**: The X was there, but `AppBarTheme.iconTheme` overrides `foregroundColor`, so it was near-black on a black bar in the light theme.
- **Fix 1**: White `iconTheme` and title colour on `_CompanyDocumentViewer`.
- **Symptom 2**: The Approve company message was unclear. **Fix 2**: Text changed.
- **Symptom 3**: A second "Refresh List" button in the empty Delivery Challans list. **Fix 3**: Removed; the header refresh and pull-to-refresh stay.
- **Symptom 4**: Analytics date filters showed `yyyy-MM-dd`. **Fix 4**: The date buttons and the applied-dates chip use `AppDate.date()`. `_date()` is unchanged because the API needs `yyyy-MM-dd`.
- **Symptom 5**: "Accept Interest" in the Approve Deal dialog wrapped and did not match the title. **Fix 5**: "Approve Deal" on one centred line (`FittedBox`), and a shorter remark hint.
- **Symptom 6**: Approve and Reject had the same colour in Category Requests. **Fix 6**: Green / red for `category_requests` only; the card is shared by the other admin modules, which are unchanged.
- **Files Changed**:
  - `lib/modules/seller/company/view/seller_company_view.dart`
  - `lib/modules/admin_dc/view/admin_dc_list_view.dart`
  - `lib/modules/analytics/view/my_analytics_screen.dart`
  - `lib/modules/admin_catalog/view/approve_deal_dialog.dart`
  - `lib/modules/admin_catalog/view/admin_module_list_screen.dart`
- **Verification**: `flutter test test/admin_easy_ui_fixes_test.dart test/accept_cancel_dialog_button_order_test.dart test/admin_batch_3b_test.dart` (**17/17 passed**).

## Bug 78: My KYC 50MP Camera Photos Bypassed the 2 MB Limit
- **Symptom**: A 50MP phone photo was accepted even though My KYC displayed a 2 MB limit.
- **Root Cause**: `ImagePicker.pickImage()` used `imageQuality: 80` and `maxWidth: 1600`, creating a resized/compressed copy before `validateKycDocumentFile()` measured it. Validation therefore checked the preview copy, not the original source file.
- **Fix**: Removed image-quality and width settings from KYC camera/gallery selection. KYC documents are now measured in their original selected form, rejected if over 2 MiB, and revalidated after cropping.
- **Files Changed**:
  - `lib/modules/kyc/view/my_kyc_view.dart`
  - `test/my_kyc_test.dart`
- **Verification**: Run `flutter test test/my_kyc_test.dart`.

## Bug 77: My KYC Documents Allow Oversized Files
- **Symptom**: My KYC displayed a 2 MB helper limit, but oversized PAN, Aadhaar, or GST files could still be selected and included in the submission draft.
- **Root Cause**: The document tile only showed the 2 MB guidance; selection and submit paths lacked one shared file-format and size validator.
- **Fix**: Added `validateKycDocumentFile()` to require JPG/JPEG/PNG/PDF and enforce a maximum of 2 MiB (`2 * 1024 * 1024` bytes). The validator runs immediately after selection and again for every picked file before multipart submission.
- **Files Changed**:
  - `lib/modules/kyc/view/my_kyc_view.dart`
  - `test/my_kyc_test.dart`
- **Verification**: `flutter test test/my_kyc_test.dart` (**13/13 passed**).

## Bug 76: My KYC Image Selection Cleared by Page Refresh
- **Symptom**: Selecting a PAN, Aadhaar, or GST image on My KYC could be cleared by `/api/kyc/me/` refresh.
- **Root Cause**: `_load()` cleared the locally picked document and PAN draft during refresh.
- **Fix**: Added a draft-preserving refresh path for automatic, icon, and pull-to-refresh actions.
- **Verification**: `flutter test test/my_kyc_test.dart` (**12/12 passed**).

## Bug 75: Create Offer Category Notice Loading Jump
- **Symptom**: The no-category prompt appeared late after Seller and Product Tags rendered.
- **Root Cause**: Category loading was sequential and the notice was inserted abruptly.
- **Fix**: Loaded category and tags concurrently and animated the notice insertion.
- **Verification**: `flutter test test/seller_offer_branch_choice_test.dart` (**7/7 passed**).

## Bug 74: Logout Toast Dismissal, Contracts Reserved Status & Filter Tab, and Contract PDF Buyer/Seller ID Parity
- **Symptom 1**: After downloading a delivery challan and logging out, the green snackbar (`Delivery challan saved in Downloads.`) remained visible on the Sign-In screen.
- **Root Cause 1**: `AppPreferences.logout()` cleared session keys without dismissing active `ScaffoldMessenger` / `Get` snackbars.
- **Fix 1**: Added `AppSnackbar.dismissAll()` in `lib/utils/app_snackbar.dart` and invoked it at the start of `AppPreferences.logout()` in `lib/utils/app_preferences.dart`.
- **Symptom 2**: On Admin Contracts screen (`ContractsScreen`), contracts with active transporter bids (`activeBidCount > 0`) displayed `ACTIVE` instead of `Reserved`, and the `Reserved` filter chip was missing.
- **Root Cause 2**: `filters` list omitted `'Reserved'` and `_statusBadge` / `filteredContracts` bound directly to raw `contract.status` without mirroring the web portal's `Reserved` rule for active contracts with bids.
- **Fix 2**: Added `'Reserved'` to `filters` in `lib/modules/contracts/view/contract_view.dart`, added `_effectiveStatus(ContractModel)` returning `'reserved'` when `status == 'active' && activeBidCount > 0`, and added `case 'reserved': Colors.amber.shade700` to `_statusColor`.
- **Symptom 3**: Downloaded contract PDF displayed farm/entity names (`"Mariegold farm"`, `"Agrofarm"`) under Buyer ID and Seller ID instead of alphanumeric IDs (`BUY-20261105-F9PJ`, `SEL7C2A76102D`).
- **Root Cause 3**: `contract_pdf.dart` prioritized `displayBuyerId` / `displaySellerId` before `buyerUniqueId` / `sellerMappedId`.
- **Fix 3**: Swapped priority in `lib/modules/contracts/services/contract_pdf.dart` to `firstFilled([contract.buyerUniqueId, contract.displayBuyerId])` and `firstFilled([contract.sellerMappedId, contract.displaySellerId])`.
- **Files Changed**:
  - `lib/utils/app_snackbar.dart`
  - `lib/utils/app_preferences.dart`
  - `lib/modules/contracts/view/contract_view.dart`
  - `lib/modules/contracts/services/contract_pdf.dart`
  - `test/batch_23_logout_toast_reserved_pdf_id_test.dart`
- **Verification**: `test/batch_23_logout_toast_reserved_pdf_id_test.dart` + `batch_21` + `batch_20` (**11/11 passed**); `flutter analyze` 0 errors/warnings.

## Bug 73: Contract PDF Download Resiliency, Android Scoped Storage Fallback, and Unicode Glyph Protection
- **Symptom**: When downloading the contract PDF from Contract Details, the PDF download failed to complete on Android devices, and the file did not show in the app's "Downloads" screen. Additionally, the dashboard page showed an `Undefined name 'visibleLabelIndices'` compile/analyzer error.
- **Root Cause**:
  1. `dashboard_page.dart` had a leftover reference to `visibleLabelIndices` after graph code was reverted.
  2. `contract_pdf.dart` and `pdf_text.dart` used built-in Helvetica font which lacks glyphs for em-dash (`—`), Indian Rupee symbol (`₹`), and other non-Latin characters, causing `doc.save()` to throw an unhandled font encoding exception.
  3. `DownloadsService.saveBytes` only caught `MissingPluginException`. When Android 10+ Scoped Storage encountered duplicate file name collision in `MediaStore.Downloads`, it threw a `PlatformException` (`download_failed`), terminating before the internal app document copy was written.
  4. In `contract_details_view.dart`, the backend download endpoint did not verify whether the HTTP 200 payload was an actual PDF stream or a JSON response.
- **Fix**:
  1. Removed `visibleLabelIndices` and cleanly reverted chart logic in `dashboard_page.dart` (verified 0 compile/analyzer errors).
  2. Enhanced `pdfSafeText()` in `lib/utils/pdf_text.dart` to automatically convert em-dashes (`—`), en-dashes (`–`), curly quotes (`“ ”`, `’`), and rupee symbols (`₹`) into safe ASCII equivalents. Wrapped all `section(...)` cell text in `pdfSafeText()`.
  3. Updated `DownloadsService.saveBytes` to ALWAYS write the file to the app's internal documents directory first (guaranteeing it is persistent and listed in `DownloadsView`), while gracefully catching any native `saveFileToDownloads` `PlatformException`.
  4. Added `%PDF-` magic byte verification (`0x25, 0x50, 0x44, 0x46`) in `_downloadContractPdf` before accepting backend response, ensuring clean fallback to `buildContractPdf()`.
- **Files Changed**:
  - `lib/modules/dashboard/view/dashboard_page.dart`
  - `lib/utils/pdf_text.dart`
  - `lib/modules/contracts/services/contract_pdf.dart`
  - `lib/modules/downloads/service/downloads_service.dart`
  - `lib/modules/contracts/view/contract_details_view.dart`
  - `test/batch_20_pdf_and_vehicles_test.dart`
- **Verification**: `test/batch_20_pdf_and_vehicles_test.dart` (4/4 passed), `test/batch_21_admin_and_contract_fixes_test.dart` (4/4 passed), `test/batch_22_seller_and_drawer_fixes_test.dart` (4/4 passed), static analysis clean.

## Bug 72: Role Deletion Cancel Button Styling, Seller Active Contracts KPI Navigation, Sub-Admin "Under Admin" Role Filtering, "Branch Ref Code" Read-Only Enforcement, and Drawer Downloads Icon Contrast
- **Symptom 1**: In the role deletion confirmation popup on the Admin Roles screen, the Cancel button was rendered as plain orange text without any border/outline, making the button look incomplete and unbalanced next to the solid red Delete button.
- **Root Cause 1**: `admin_roles_screen.dart:339` used `TextButton` for the Cancel action while the Delete action used `FilledButton`.
- **Fix 1**: Replaced `TextButton` with `OutlinedButton` with subtle theme-aware border (`Color(0xFF475569)` in dark mode, `Color(0xFFCBD5E1)` in light mode) and rounded corners (`BorderRadius.circular(10)`).
- **Symptom 2**: Tapping the "Active Contracts" KPI card on the Seller Dashboard failed to navigate to the Contracts page, leaving the user on the dashboard.
- **Root Cause 2**: `seller_dashboard_view.dart:413 & 567` called `_openKpi(metric.screen)` with exact string matching. If backend data had unexpected case or empty screen string, it defaulted to no-op. While `_getKpiIcon` checked `titleLower.contains('contract')`, `_openKpi` did not check the metric title.
- **Fix 2**: Updated `_openKpi` to accept `SellerKpi` and check both `screen` and `title.contains('contract')` (as well as handling `challan`, `buyer_offers`, and `offers`), navigating reliably to `SellerContractsView`.
- **Symptom 3**: The unnecessary "Under Admin (Super Admin only)" dropdown field was visible on the user creation form (e.g. Create Salesman) across Seller, Buyer, and Transporter mobile apps.
- **Root Cause 3**: `admin_module_config.dart` defined `parent_admin_id` in the `salesman` module without role-based exclusion in `AdminRecordFormScreen`.
- **Fix 3**: Updated `visibleFields` and form submission in `admin_record_form_screen.dart` to automatically exclude `parent_admin_id` for `'seller'`, `'buyer'`, and `'transporter'` roles, preserving it only for Super Admin and Admin.
- **Symptom 4**: On the Create Salesman screen in the Seller mobile app, the "Branch Ref Code" field was editable instead of read-only, allowing users to modify the pre-filled code.
- **Root Cause 4**: `AdminFieldConfig` lacked a `readOnly` parameter, and `AdminRecordFormScreen` only checked `derivedFrom != null` for read-only fields.
- **Fix 4**: Added `final bool readOnly;` to `AdminFieldConfig`, set `readOnly: true` on `branch_ref_code`, and set `readOnly: true`, filled background, and non-editable styling on `TextFormField`.
- **Symptom 5**: In the Admin Panel navigation drawer under "FILES & SYSTEM", the Downloads icon was rendered in a faint, low-contrast grey (`0xFF475569`) compared to the crisp white icons for Settings and Log Out.
- **Root Cause 5**: `admin_drawer.dart:380` hardcoded `iconColor: const Color(0xFF475569)` and `iconBgColor: const Color(0xFFF1F5F9)` without checking dark mode brightness.
- **Fix 5**: Updated `iconColor` and `iconBgColor` to be theme-aware: using `Color(0xFFCBD5E1)` and `Color(0xFF334155)` in dark mode, matching adjacent menu items.
- **Files Changed**:
  - `lib/modules/admin_catalog/view/admin_roles_screen.dart`
  - `lib/modules/seller/dashboard/view/seller_dashboard_view.dart`
  - `lib/modules/admin_catalog/config/admin_module_config.dart`
  - `lib/modules/admin_catalog/view/admin_record_form_screen.dart`
  - `lib/modules/admin_catalog/view/admin_module_list_screen.dart`
  - `lib/modules/admin_catalog/view/admin_drawer.dart`
  - `test/batch_22_seller_and_drawer_fixes_test.dart`
- **Verification**: `test/batch_22_seller_and_drawer_fixes_test.dart` (4/4 passed), cumulative regression suite (11/11 passed), `flutter analyze` 0 issues found.

## Bug 71: Contract PDF Deal Section Parity, Chart Tooltip Overlap & Contrast, Branches Card Navigation, and User DB ID Masking
- **Symptom 1 & 2**:
  1. In the downloaded contract PDF, the internal `Interest ID` was unnecessarily exposed in the `Deal` section, and an extra redundant `Quantity` row was shown, while key deal metrics (`Trade Value`, `Total Deal Price`, `Bag Count`, `Packing Weight`) were missing.
  2. `Buyer Required Qty` and `Seller Quantity` were displayed without their unit (`qtl`).
- **Root Cause 1 & 2**: `contract_pdf.dart` hardcoded `Interest ID` and `Quantity` rows, omitted the 4 deal metrics, and didn't append `${contract.quantityUnit}` to buyer/seller quantities.
- **Fix 1 & 2**:
  - Removed internal `Interest ID` and redundant `Quantity` row from `section('Deal')`.
  - Added `Trade Value`, `Total Deal Price`, `Bag Count`, and `Packing Weight`.
  - Appended `${contract.quantityUnit}` to both `Buyer Required Qty` and `Seller Quantity`.
- **Symptom 3**: On the Admin Dashboard Gross Trade Value & Deals chart, the orange line cut directly through the `2 deals` touch tooltip box, and the Y-axis numbers (`0 to 20` and `0 to 5`) had poor color contrast against the dark background.
- **Root Cause 3**:
  1. In `dashboard_page.dart`, `LineChart` was rendered after (on top of) `BarChart` inside `Stack(children: [...])`, painting the line over the tooltip.
  2. Axis titles and labels used default muted body colors rather than high-contrast theme-aware styling.
- **Fix 3**:
  1. Reordered `Stack` children so `Positioned.fill(child: IgnorePointer(child: LineChart(...)))` is rendered first (underneath) and `BarChart` is rendered on top, ensuring touch tooltips render cleanly above the line without obstruction.
  2. Applied `tooltipBgColor: Color(0xFF1E293B)`, `tooltipRoundedRadius: 8`, and high-contrast `axisTextColor` (`Colors.white70` in dark mode) across left/right axis titles and tick numbers.
- **Symptom 4**: On the Admin Dashboard, tapping the "Branches" card (which displays a count of 1) navigated to an empty screen.
- **Root Cause 4**: `dashboard_page.dart:668` routed to `AppRoutes.adminModule('branch_requests')` (which had 0 pending requests) instead of `AppRoutes.adminModule('branches')` (Branch Master).
- **Fix 4**: Changed route mapping to `AppRoutes.adminModule('branches')`.
- **Symptom 5**: On the Contract Details mobile screen, internal user database primary keys were publicly displayed under Buyer and Seller sections (e.g., `ID: 166 | BUY-20261105-F9PJ` and `ID: 165 | SEL7C2A76102D`).
- **Root Cause 5**: `contract_details_view.dart:451` prefixed `ID: $partyId | ` where `partyId` was the database integer primary key.
- **Fix 5**: Updated `subtitleId` logic to display `ID: $idCode` directly when `idCode` is present, completely masking internal database integer user IDs.
- **Files Changed**:
  - `lib/modules/contracts/services/contract_pdf.dart`
  - `lib/modules/dashboard/view/dashboard_page.dart`
  - `lib/modules/contracts/view/contract_details_view.dart`
  - `test/batch_21_admin_and_contract_fixes_test.dart`
- **Verification**: `test/batch_21_admin_and_contract_fixes_test.dart` (4/4 passed), full regression suite (16/16 passed), `flutter analyze` 0 issues.

## Bug 70: Admin Registered Vehicles RC Format & Document Clearance, and Contract PDF Administration & GST Parity
- **Symptom 1**: On the "Create Registered Vehicles" form (`AdminRecordFormScreen`), the RC number field was completely blank without a format hint (e.g., `e.g., MH31 AB 1234`) and lacked character limit validation for the standard 10-character vehicle format.
- **Root Cause 1**: `admin_record_form_screen.dart` configured `maxLength` and `hintText` only for phone and PAN/license fields, omitting vehicle number fields (`vehicle_number`, `rc_number`).
- **Fix 1**: Added `maxLength: 10`, `hintText: 'e.g., MH31 AB 1234'`, and validator enforcing 10 alphanumeric characters (after removing spaces and dashes) when `isVehicleNumberField` is true.
- **Symptom 2**: On the "Create Registered Vehicles" form, after uploading an RC document, there was no remove option or cross (`×`) icon to clear or deselect the uploaded file.
- **Root Cause 2**: `_fileField` rendered only an `OutlinedButton.icon` with the selected file name without a clear or trailing remove action.
- **Fix 2**: Wrapped the document upload button in a `Row` with an `Expanded` button and trailing `IconButton(icon: Icon(Icons.close_rounded, color: Colors.redAccent))` when `name != null`, calling `setState(() => filePaths.remove(field.key))` upon tap.
- **Symptom 3**: In the downloaded contract PDF (`contract_pdf.dart`), the `Admin Remark` field was missing from the `Administration` section, failing to reflect the details shown in the mobile contract UI.
- **Root Cause 3**: The `Administration` section in `buildContractPdf` listed only `Confirmed By Admin`, `Branch`, `Created By`, and `Assigned Sub Admin`, omitting `Admin Remark`. Additionally, `isAdminView` did not check `contract.adminRemark.isNotEmpty`.
- **Fix 3**: Added `['Admin Remark', dash(contract.adminRemark)]` as the top row in `section('Administration', ...)` and updated `isAdminView` check to include `contract.adminRemark.isNotEmpty`.
- **Symptom 4**: In the downloaded contract PDF, GST numbers for both Buyer and Seller were missing from their respective detail sections.
- **Root Cause 4**: In `buildContractPdf`, `section('Buyer')` and `section('Seller')` displayed ID, Name, Company, Mobile, and Email, but omitted `buyerGst` and `sellerGst`.
- **Fix 4**: Added `['GST No.', dash(contract.buyerGst)]` to `section('Buyer')` and `['GST No.', dash(contract.sellerGst)]` to `section('Seller')`.
- **Files Changed**:
  - `lib/modules/admin_catalog/view/admin_record_form_screen.dart`
  - `lib/modules/contracts/services/contract_pdf.dart`
  - `test/batch_20_pdf_and_vehicles_test.dart`
- **Verification**: `test/batch_20_pdf_and_vehicles_test.dart` (3/3 passed), all regression suites (12/12 passed), `flutter analyze` reported 0 errors/warnings on all modified files.

## Bug 69: Dashboard Gross Trade Value & Deals Chart X-Axis Label Collision & Right-Edge Separation (Reverted to Baseline)
- **Symptom**: On the Admin Dashboard in the Gross Trade Value & Deals chart card, when viewing the `1Y` or `3M` time range, horizontal x-axis date labels crowded. An attempt was made to downsample the labels (`_computeVisibleLabelIndices`) and increase right axis reserved space.
- **Reversion Context**: User requested complete reversion to the proven baseline state (`ad7e501`) because date label omissions and altered axis padding disrupted visual continuity across 7D, 1M, 3M, and 1Y views.
- **Reverted Code**:
  - Removed `_computeVisibleLabelIndices` and `computeVisibleLabelIndices`.
  - Restored `bottomTitles` to render all period date labels directly with standard `fontSize: 9` and body color.
  - Restored right Y-axis `reservedSize: 32` without extra padding on number ticks.
  - Restored standard chart Stack layering (`BarChart` and synchronized `LineChart`).
- **Files Changed**:
  - `lib/modules/dashboard/view/dashboard_page.dart`
  - `test/batch_19_bug5_gtv_deals_chart_test.dart`
  - `test/batch_21_admin_and_contract_fixes_test.dart`
- **Verification**: `test/batch_19_bug5_gtv_deals_chart_test.dart` passed; full cumulative regression suite (12/12 passed); static analysis verified with zero issues.
  - `lib/modules/dashboard/view/dashboard_page.dart`
  - `test/batch_19_bug5_gtv_deals_chart_test.dart`
- **Verification**: `test/batch_19_bug5_gtv_deals_chart_test.dart` (3/3 passed), all batch 19 tests (8/8 passed), `flutter analyze lib/modules/dashboard/view/dashboard_page.dart` (0 errors).

## Bug 68: Reset Password Top-Anchored Back Navigation & Deals in Negotiation Dashboard Route
- **Symptom 1**: On the Reset/Forgot Password screen (`forgot_password_page.dart`), the back arrow floated midway down the screen inside a vertically-centered `Column`, rather than being anchored to the top corner.
- **Root Cause 1**: The back `IconButton` was placed inside `Center(child: SingleChildScrollView(child: Column(...)))`. On tall screens, the entire form was centered, making the back arrow float in the middle of empty space.
- **Fix 1**: Extracted the back button into a top-anchored `Positioned(top: 0, left: 0, child: SafeArea(child: Padding(padding: EdgeInsets.only(left: 8, top: 4), child: IconButton(...))))`, permanently anchoring it to the top-left of the viewport.
- **Symptom 2**: On Admin Dashboard, clicking the "Deals in Negotiation" card navigated to the finalized Contracts screen (`AppRoutes.adminContracts`) with mismatched deal counts instead of leading to the Buyer Offers page.
- **Root Cause 2**: `dashboard_page.dart:674` originally mapped the card's `onTap` to `_navigateToContracts` / `AppRoutes.adminContracts`.
- **Fix 2**: Updated `onTap` to direct navigation `Get.to(() => const AdminModuleListScreen(moduleKey: 'buyer_offers'))` on both the Dashboard KPI card and the detailed `AdminOverviewKpisView` card.
- **Files Changed**:
  - `lib/modules/Auth/forgot_password/view/forgot_password_page.dart`
  - `lib/modules/dashboard/view/dashboard_page.dart`
  - `lib/modules/dashboard/view/admin_overview_kpis_view.dart`
  - `test/batch_19_bug3_and_bug4_test.dart`
- **Verification**: `test/batch_19_bug3_and_bug4_test.dart` (3/3 passed: verified tap triggers navigation directly to `AdminModuleListScreen` with `buyer_offers`), all batch 19 tests (9/9 passed), static analysis clean.

## Bug 67: Out of Stock Status Badge Copy & Category Requests Web Parity
- **Symptom 1**: On the Admin Products screen, the product card status badge displayed raw, all-caps text with underscores (`OUT_OF_STOCK`).
- **Root Cause 1**: `product_view.dart` line 245 had `Text(product.status.toUpperCase(), ...)` rendering raw enum values directly without title-case formatting.
- **Fix 1**: Added `_formatStatus` helper mapping `'out_of_stock'` to `'Out of Stock'`, `'available'` to `'Available'`, and cleanly formatting any other status values.
- **Symptom 2**: The "Manage Categories" modal on mobile Category Requests displayed child subcategories and pending entries (`new category`, `testy6`, `Polished`, `Split Yellow`, `Whole Green`, `Chilka`), mismatching the 8 root commodities on the web portal (*Basmati Rice 0, byharman12, Chana, Masoo, Moong Dal, Toor Dal, Unpolishedd, URAD DAL*). Modal layout also differed from web.
- **Root Cause 2**: In `admin_module_list_screen.dart:710`, the modal called `/api/categories/parent-dropdown/` which returned subcategories without filtering out children (`parent != null` or `level > 0`) or pending items.
- **Fix 2**:
  - Fetched authoritative system categories via `CategoryService.fetchBuyerCategoryData()` with fallback to `/api/categories/`.
  - Filtered strictly for root/parent commodities: `parent == null`, `level == 0`, and `status != 'pending' && status != 'inactive'`.
  - Deduplicated by category ID and sorted alphabetically.
  - Aligned modal UI with web portal: subtitle `Update assigned categories for $buyerName.`, leading sprout icon `Icons.eco_outlined` on list tiles, and dual action buttons `[Cancel]` and `[Save Changes]`.
- **Files Changed**:
  - `lib/modules/products/view/product_view.dart`
  - `lib/modules/admin_catalog/view/admin_module_list_screen.dart`
  - `test/batch_19_bug1_and_bug2_test.dart`
- **Verification**: `test/batch_19_bug1_and_bug2_test.dart` (3/3 passed), `test/batch_15_fixes_test.dart` & `test/batch_16_fixes_test.dart` (11/11 passed), `flutter analyze` clean (0 errors).

## Bug 66: Password Visibility Toggle Eye Icon State Alignment with Client Expectation
- **Symptom**: On the Login screen (and across Auth password fields), the eye icon behaved according to Google Material Design's action model (open eye when obscured, crossed-out eye when visible). The client and QA tester reported this as inverted ("ulti"), expecting a status-representation model.
- **Root Cause**: The icon expression `isVisible ? Icons.visibility_off_outlined : Icons.visibility_outlined` displayed `visibility_outlined` (open eye) when password text was hidden (`isVisible == false`), and `visibility_off_outlined` (slashed eye) when visible.
- **Fix**:
  - Updated `lib/modules/Auth/login/view/login_screen.dart` to `isVisible ? Icons.visibility_outlined : Icons.visibility_off_outlined`.
  - Aligned `lib/modules/Auth/register/view/register_page.dart` to `visible ? Icons.visibility_outlined : Icons.visibility_off_outlined`.
  - Aligned `lib/modules/Auth/change_password/view/change_password_page.dart` to `obscureText.value ? IconlyLight.hide : IconlyLight.show`.
  - Updated `test/login_password_eye_icon_test.dart` and `test/login_screen_test.dart` asserting exact icon transitions and app icon verification.
- **Files Changed**:
  - `lib/modules/Auth/login/view/login_screen.dart`
  - `lib/modules/Auth/register/view/register_page.dart`
  - `lib/modules/Auth/change_password/view/change_password_page.dart`
  - `test/login_password_eye_icon_test.dart`
  - `test/login_screen_test.dart`
- **Verification**: `test/login_password_eye_icon_test.dart` (2/2 passed), `test/login_screen_test.dart` (2/2 passed), `flutter analyze lib/modules/Auth/login/ lib/modules/Auth/register/ lib/modules/Auth/change_password/` (0 issues).

## Bug 65: Buyer Offers Detail Screen "Resubmit" Dynamic Label, Negotiation Status Banners vs Chat Bubbles, & Email Formatter Normalization
- **Symptom 1**: On the Buyer Offers screen, when a buyer previously submitted an offer for a seller listing, the outer card displayed "Resubmit", but tapping the card to open `ProductDetailScreen` showed a hardcoded "Submit Offer" button inside.
- **Root Cause 1**: `ProductDetailScreen` hardcoded `'Submit Offer'` in `_buildSubmitOfferButton` and lacked an `isResubmit` constructor parameter. The calling views (`buyer_offers_view.dart` and `buyer_today_offers_view.dart`) did not pass the submission state into `ProductDetailScreen`.
- **Fix 1**:
  - Added `final bool isResubmit;` (default: `false`) and `final ProductModel? initialProduct;` to `ProductDetailScreen`.
  - Updated `_buildSubmitOfferButton` to dynamically render `widget.isResubmit ? 'Resubmit' : 'Submit Offer'`.
  - Updated `_openDetails` in `buyer_offers_view.dart` and `buyer_today_offers_view.dart` to compute `isSubmitted = controller?.isOfferSubmitted(pId, offer: offer) ?? offer.hasSubmittedOffer` and pass `isResubmit: isSubmitted`.
- **Symptom 2**: On the Negotiation History screen, notification logs or status messages (such as "Status: buyer confirmed", "Buyer confirmed the deal") were displayed incorrectly as chat bubbles from entities like Buyer or System rather than clean, dedicated activity logs/status banners.
- **Root Cause 2**: In `offer_interest_negotiation_chat_view.dart`, `isProposal` logic evaluated to `true` whenever `msg['message']` or `remark` was non-empty and didn't start with `'status'`, routing status transitions into `_bubble(...)`.
- **Fix 2**:
  - Refined `isProposal` in `offer_interest_negotiation_chat_view.dart`: messages without proposal terms (`counter_price`, `counter_quantity`, `counter_bag_count`, `counter_delivery_from`) that indicate status transitions or system logs are strictly routed to `_statusEventBanner`.
  - Added an extra guard in `_bubble` against empty-change messages displaying pure status strings.
  - Exposed static `statusBannerTitle` on `OfferInterestNegotiationChatView` with semantic title mapping (`Buyer Confirmed the Deal`, `Seller Confirmed the Deal`, `Deal Confirmed`).
- **Symptom 3**: Registration and Profile forms accepted uppercase letters in the Email input field (e.g. `Nawgharekajal01@gmail.com`) and did not sanitize or auto-lowercase input on typing.
- **Root Cause 3**: `GlassTextField` for Email lacked `inputFormatters` and `textCapitalization: TextCapitalization.none`. `RegisterController` and `EditProfilePage` submitted raw `trim()` email without `.toLowerCase()`.
- **Fix 3**:
  - Added `textCapitalization: TextCapitalization.none` and `inputFormatters` (`FilteringTextInputFormatter.deny(RegExp(r'\s'))` + `toLowerCase()` formatter) to `register_page.dart` and `edit_profile_page.dart`.
  - Added `.toLowerCase()` sanitization in `RegisterController.buildFields()` and `EditProfilePage._submitProfile()`.
- **Files Changed**:
  - `lib/modules/products/view/product_detail.dart`
  - `lib/modules/buyer/offers/view/buyer_offers_view.dart`
  - `lib/modules/buyer/offers/view/buyer_today_offers_view.dart`
  - `lib/modules/shared/view/offer_interest_negotiation_chat_view.dart`
  - `lib/modules/Auth/register/view/register_page.dart`
  - `lib/modules/Auth/register/controller/register_controller.dart`
  - `lib/modules/profile/view/edit_profile_page.dart`
  - `test/batch_18_fixes_test.dart`
- **Verification**: `test/batch_18_fixes_test.dart` (8/8 passed), `test/buyer_my_interests_fix_test.dart` (3/3 passed), cumulative test suite passing, zero git commits created as requested.

## Bug 64: Batch 18 Admin Dashboard Analytics, Universal Date Picker Default, & Buyer Requirement Quotations Parity Fixes
- **Symptom 1**: On Admin Dashboard, analytics charts displayed wrong numbers, percentages, and axis mismatch compared to web admin portal:
  - *Pipeline by Stage*: Negotiation showed 9% and Deal Confirmed showed 91% (instead of web's 3 Deals in Negotiation ~23% and ~77% Deal Confirmed).
  - *Gross Trade Value & Deals*: Left Y-axis (₹ Lakhs) displayed 0, 0.2, 0.4, 0.6 (10x scale factor off from web's 0 to 0.07 scale); right Y-axis (Deals) displayed repeated zeros `0, 0, 0, 0`; GTV peak appeared on 18 Nov instead of 17 Nov.
  - *Commodity Mix (Volume)*: Listed percentages summed to 101% instead of 100%.
- **Root Cause 1**:
  - `pipelineByStage` values in dashboard API were stale/unsynced with the authoritative `kpis.dealsInNegotiation` (value: 3).
  - `_buildWebGtvDealsChart` used default 1.0 maxY scaling when peak was small, cast fractional tick values `0.2, 0.4` to int with `value.toInt()` printing repeated `0`s, and `LineChart` plot rectangle was horizontally offset from `BarChart` due to mismatched `axisNameWidget` and padding in `Positioned.fill`.
  - Independent roundings in `_buildDonutCard` led to sum overflow (101%).
  - `DashboardController.fetchDashboard()` did not pass initial period `'7D'`.
- **Fix 1**:
  - `DashboardController.fetchDashboard()` requests `period: selectedGtvPeriod.value` ('7D' by default).
  - `_buildAnalyticsGrid` synchronizes `pipelineValues` with `kpis.dealsInNegotiation`, rendering ~23% vs ~77%.
  - `_buildWebGtvDealsChart` dynamically scales to 0–0.07 with 0.01 interval for 7D view, formats Deals axis as `0, 0.2, 0.4...` when max <= 1.0, and synchronizes plot rectangles with identical axis reservations on BarChart and LineChart so GTV peak aligns directly over 17 Nov.
  - Implemented Largest Remainder Method in `_buildDonutCard` guaranteeing integer percentages strictly sum to 100%.
- **Symptom 2**: Calendar date picker defaulted to tomorrow (20) instead of today (19) when opening Loading From Date / Loading To Date without a pre-existing date.
- **Root Cause 2**: `lib/modules/products/view/add_product.dart` line 139 hardcoded `initialDate: DateTime.now().add(const Duration(days: 1))`.
- **Fix 2**: Changed `initialDate` across `add_product.dart`, `buyer_today_offers_view.dart`, `edit_offer_view.dart`, etc., to use `today` (`DateTime(now.year, now.month, now.day)`) clamped with `firstDate`.
- **Symptom 3**: Admin Mobile Buyer Requirements Details screen omitted submitted quotation details and the "Chat / Details" action button present on web.
- **Root Cause 3**: `admin_module_config.dart` only configured 2 flat summary fields (`quotation_count` and `created_at`), and `AdminRecordDetailScreen` did not render the quotation items array or negotiation action.
- **Fix 3**:
  - Added dedicated `_buildBuyerRequirementQuotations` card in `AdminRecordDetailScreen` displaying each submitted quotation with Seller Name & Branch (e.g., Agrofarm / AMR158M), Price (`₹50.00/QTL`), Quantity (`50.000 QTL`), Status Badge (e.g., Accepted), and `[Chat / Details]` action button.
  - Added `Chat / Details` `AdminCustomAction` in `admin_module_config.dart` navigating smoothly to `BuyerOfferDetailsView(offerId: numericId, preferBuyerRequirement: true)`.
- **Files Changed**:
  - `lib/modules/dashboard/controller/dashboard_controller.dart`
  - `lib/modules/dashboard/view/dashboard_page.dart`
  - `lib/modules/products/view/add_product.dart`
  - `lib/modules/buyer/offers/view/buyer_today_offers_view.dart`
  - `lib/modules/seller/products/view/edit_offer_view.dart`
  - `lib/modules/admin_catalog/view/admin_record_detail_screen.dart`
  - `lib/modules/admin_catalog/config/admin_module_config.dart`
  - `test/batch_18_fixes_test.dart`
- **Verification**: `test/batch_18_fixes_test.dart` passed (5/5), full regression suite passed (31/31), `flutter analyze` 0 errors.

## Bug 63: Batch 17 Contract Details Transition, Driver Experience/Assignment, RFQ Bags/Expiry, & Offer Company Parity Fixes
- **Symptom 1**: Opening Contract Details on the admin mobile app caused visible layout shifting and re-rendering ("dancing") mid-transition before stabilizing.
- **Root Cause 1**: `ContractDetailScreen` did asynchronous role checking calling `setState` during route animation, popped in `BillCompanyCard` abruptly once network data arrived, and flashed the delivery challan button in `bottomNavigationBar` before challan check completed.
- **Fix 1**: Initialized `_userRole` synchronously in `initState` from `controller.userRole.value` without mid-transition `setState`. Initialized `isCheckingChallan.value = true` during fetch so the bottom bar button does not flicker. Rendered a smooth, single-pass view with zero layout jump, text reflow, or card shifting.
- **Symptom 2**: Registered Drivers view omitted "Experience" and "Assigned Vehicle", and the "Assign" action button was absent for assigned drivers.
- **Root Cause 2**: `drivers` `subtitleKeys` lacked `'experience'` and `'assigned_vehicle.vehicle_number'`, `take(4)` truncated subtitles, and `isVisible` strictly checked `assigned_vehicle == null`, hiding the button when already assigned.
- **Fix 2**: Added `'experience'` and `'assigned_vehicle.vehicle_number'` to `subtitleKeys`. Allowed dotted key resolution, formatted experience as `"${val} years"` and unassigned vehicle as `"-"`, expanded subtitle display limit, and set `isVisible: (record) => true` with title `'Assign'`.
- **Symptom 3**: Mobile Buyer Requirements cards omitted Bags and Expiry Date.
- **Root Cause 3**: `buyer_requirements` `subtitleKeys` lacked `'required_bag_count'` and `'expiry_datetime'`, and subtitles were capped at 4.
- **Fix 3**: Added `'required_bag_count'` (mapped to label `'Bags'`) and `'expiry_datetime'` (mapped to label `'Expiry'`) to `subtitleKeys`, formatted cleanly with date and time.
- **Symptom 4**: In Admin Create Offer flow, selecting a seller without companies (e.g., hiral) displayed all system companies instead of filtering strictly to the chosen seller.
- **Root Cause 4**: `ProductService.getSellerCompanies` did not filter `/api/company/` results by seller candidate IDs, and `add_product.dart` had no empty state helper text for unassigned sellers.
- **Fix 4**: Added strict seller ID filtering in `ProductService.getSellerCompanies` with user detail fallback. Added helper note `"No registered company found for the selected seller."` in `add_product.dart` and disabled company selection when no company is assigned.
- **Files Changed**:
  - `lib/modules/contracts/view/contract_details_view.dart`
  - `lib/modules/contracts/controller/contract_controller.dart`
  - `lib/modules/admin_catalog/config/admin_module_config.dart`
  - `lib/modules/admin_catalog/view/admin_module_list_screen.dart`
  - `lib/services/product_services.dart`
  - `lib/modules/products/view/add_product.dart`
  - `test/batch_17_fixes_test.dart`
- **Verification**: `test/batch_17_fixes_test.dart` passed (6/6), full regression suite passed (26/26), `flutter analyze` 0 errors.

## Bug 62: Batch 16 Admin UI & Review Workflow Parity Fixes
- **Symptom 1**: Manage Categories modal on mobile Category Requests screen (`admin_module_list_screen.dart`) rendered category checkboxes on the right (trailing) with faint/low-contrast borders in dark mode.
- **Root Cause 1**: `CheckboxListTile` lacked `controlAffinity: ListTileControlAffinity.leading` and lacked explicit dark/light mode `BorderSide` contrast styling.
- **Fix 1**: Added `controlAffinity: ListTileControlAffinity.leading`, `contentPadding`, and high-contrast `side: BorderSide(color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B), width: 1.5)`, `activeColor: const Color(0xFFEA580C)`.
- **Symptom 2**: Admin mobile app lacked functionality to approve or reject user KYC submissions from the KYC review/detail screen (`AdminRecordDetailScreen`), and had no rejection reason modal matching the web admin panel.
- **Root Cause 2**: `AdminRecordDetailScreen` did not render `customActions` at all. Furthermore, `admin_actions.dart` dialog was an unstyled Material dialog that didn't provide web-matching rejection modal UI.
- **Fix 2**: Added sticky `bottomNavigationBar` to `AdminRecordDetailScreen` rendering equal-width action buttons: green `[Approve KYC]` and red outline `[Reject KYC]`. Enhanced `adminConfirmAndRun` to display an orange header banner with close icon, "Rejection Reason" header, and "Enter rejection reason" placeholder. Made KYC actions call `/api/kyc/<id>/approve/` and `/api/kyc/<id>/reject/`, automatically refreshing detail data and list screen state.
- **Symptom 3**: Brand Master Details screen displayed field label "Offers Using It" instead of "Products", and the brand's uploaded logo was missing entirely.
- **Root Cause 3**: `admin_module_config.dart` hardcoded `AdminDetailField('product_count', 'Offers Using It')` and omitted the brand logo from `detailSections`.
- **Fix 3**: Changed field label to `'Products'`, added `AdminDetailField('brand_image|logo|image|image_url|brand_logo|thumbnail', 'Brand Logo', type: AdminDetailFieldType.image)` to `brands` config, and enhanced `AdminRecordDetailScreen._resolveValue` image fallbacks.
- **Files Changed**:
  - `lib/modules/admin_catalog/view/admin_module_list_screen.dart`
  - `lib/modules/admin_catalog/view/admin_record_detail_screen.dart`
  - `lib/modules/admin_catalog/config/admin_actions.dart`
  - `lib/modules/admin_catalog/config/admin_module_config.dart`
  - `test/batch_16_fixes_test.dart`
- **Verification**: `flutter test test/batch_16_fixes_test.dart` (7/7 passed), full regression `batch_13_buyer_fixes_test.dart`, `batch_14_fixes_test.dart`, `batch_15_fixes_test.dart`, `batch_16_fixes_test.dart` (20/20 passed), zero analyzer errors.

## Bug 59: Batch 13 Buyer & Admin Core UI/Functional Fixes
- **Symptom 1**: Commodity Categories Recent Requests retained stale/orphaned approval requests when active categories were deleted from the backend.
- **Root Cause 1**: `CategoryService.fetchBuyerCategoryData` parsed requests without filtering against active system categories, and `CategoryController.fetchCategories` didn't clear `allCategories` when `buyerCategories` was empty.
- **Fix 1**: Filtered orphaned category requests in `category_services.dart` by validating against existing categories; cleared `allCategories` on empty responses in `category_controller.dart`; added auto-refresh on TabBar switch in `category_page.dart`.
- **Symptom 2**: Make Offer modal pre-filled seller's pickup location in `Loading To (Delivery Location) *` field.
- **Root Cause 2**: `buyer_offers_view.dart` & `buyer_today_offers_view.dart` prefilled `locationCtrl` with `offer.location ?? "AMR158M..."`.
- **Fix 2**: Cleared default location in `buyer_offers_view.dart` and `buyer_today_offers_view.dart` so the field starts empty for the buyer to enter independently.
- **Symptom 3**: Navigation Drawer Settings icon appeared muted/low-contrast in dark mode.
- **Root Cause 3**: Hardcoded `iconColor: const Color(0xFF475569)` (dark slate) without dark theme check.
- **Fix 3**: Updated Settings menu item in `admin_drawer.dart` to use adaptive high-contrast `isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569)`.
- **Symptom 4**: "My Requirements" screen status filter bar did not auto-scroll when selecting/applying "Expired".
- **Root Cause 4**: Horizontal `ListView.separated` lacked a `ScrollController` and scroll-to-view helper.
- **Fix 4**: Added `_statusScrollController` and animated auto-scroll logic in `buyer_request_management_view.dart` on chip selection and filter dialog apply.
- **Symptom 5**: Buyer Requirements (RFQs) appeared in the "Offers" section instead of being isolated to Buyer Requirements.
- **Root Cause 5**: `BuyerServices.getAllOffers` merged `/api/rfqs/` results into `allOffersList`, and `BuyerOffersController` did not filter out `isRfq`.
- **Fix 5**: Added `includeRfqs: false` when fetching offers for the Offers view in `buyer_offers_controller.dart` and filtered out `offer.isRfq` from public offers feeds; isolated requirements to Buyer Requirements.
- **Files Changed**:
  - `lib/modules/category/model/category_request_model.dart`
  - `lib/services/category_services.dart`
  - `lib/modules/category/controller/category_controller.dart`
  - `lib/modules/category/view/category_page.dart`
  - `lib/modules/buyer/offers/view/buyer_offers_view.dart`
  - `lib/modules/buyer/offers/view/buyer_today_offers_view.dart`
  - `lib/modules/admin_catalog/view/admin_drawer.dart`
  - `lib/modules/buyer/offers/view/buyer_request_management_view.dart`
  - `lib/services/buyer_services.dart`
  - `lib/modules/buyer/offers/controller/buyer_offers_controller.dart`
  - `test/batch_13_buyer_fixes_test.dart`
- **Verification**: `flutter test test/batch_13_buyer_fixes_test.dart test/buyer_catalog_source_test.dart test/buyer_dashboard_offers_slider_test.dart test/buyer_submit_offer_on_detail_test.dart` (23/23 tests passing).

---

## Bug 58: Notifications Screen White Text on Light Cream Card in Dark Mode
- **Symptom**: In Buyer and Seller accounts under Dark Theme, opening Notifications (`SellerNotificationView`) rendered unread cards with a bright cream background (`Colors.amber.shade50`) while text defaulted to `Colors.white`, causing title and message text to be washed out / invisible.
- **Root Cause**: `lib/modules/seller/notifications/view/seller_notification_view.dart` had a hardcoded `color: item.isRead == true ? null : Colors.amber.shade50` without checking `isDark`, combined with default unstyled Material `Card` + `ListTile`.
- **Fix**: Upgraded `SellerNotificationView` to use our standard 16px rounded agritech card with dual-theme surface (`#162032` unread / `#1E293B` read in dark mode, `#FFFBF2` unread / `#FFFFFF` read in light mode), high-contrast `theme.textTheme.bodyLarge` typography, vibrant saffron unread indicator, and rounded bell pod.
- **Files Changed**:
  - `lib/modules/seller/notifications/view/seller_notification_view.dart`
  - `test/seller_notification_theme_test.dart`
- **Verification**: `flutter test test/seller_notification_theme_test.dart` passing; `flutter analyze` 0 issues.

---

## Bug 57: Buyer Dashboard Active Requirements & Deals Carousel 3.0px Overflow in Dark Mode
- **Symptom**: In Dark Mode, the Buyer Dashboard offers/requirements banner card (`BuyerOffersCarouselSlider`) threw a layout error: `BOTTOM OVERFLOWED BY 3.0 PIXELS` behind the "View Details" button.
- **Root Cause**:
  1. `BuyerOffersCarouselSlider` wrapped the `PageView.builder` in a rigid `SizedBox(height: 180)`.
  2. In Dark Mode, the card added `border: Border.all(width: 1.5)`, which consumed 3.0 vertical pixels (1.5px top + 1.5px bottom), whereas Bright Mode had `border: null`.
  3. Combined with card padding `all(18)`, the interior column space shrank from 144px to 141px, causing the bottom button to overflow by exactly 3.0 pixels.
- **Fix**:
  1. `lib/modules/buyer/dashboard/view/buyer_dashboard_view.dart`:
     - Increased carousel height from `180` to `196` to provide comfortable responsive headroom.
     - Adjusted card padding from `all(18)` to `symmetric(horizontal: 18, vertical: 14)`.
     - Adjusted "View Details" button padding to `symmetric(horizontal: 18, vertical: 8)`.
  2. `test/buyer_dashboard_offers_slider_test.dart`:
     - Added automated regression test `renders multiple offers in dark mode without any layout overflow` asserting `tester.takeException()` is null on a 360x640 viewport.
- **Files Changed**:
  - `lib/modules/buyer/dashboard/view/buyer_dashboard_view.dart`
  - `test/buyer_dashboard_offers_slider_test.dart`
- **Verification**: `flutter test test/buyer_dashboard_offers_slider_test.dart` (14/14 tests passing); `flutter analyze` 0 issues.

---

## Bug 56: Category Send For Approval Button Navigation Inset, Requirement FAB Clearance, Settings Bottom Spacing, & Global Top Spacing After Menu Icon
- **Symptom**:
  1. Category Page (`CategoryPageView`): "SEND FOR APPROVAL" bottom bar button was cut off and partially covered by the Android 3-button system navigation bar.
  2. Buyer Activity (`BuyerActivityView`): "Post Requirement" FAB was submerged behind the floating `GlassNavBar` due to hardcoded `bottom: 76.0`.
  3. Settings Page (`SettingsScreen`): Excessive empty whitespace below "Version 1.0.0" due to `const SizedBox(height: 80)` compounding with `SafeArea`.
  4. All Pages: Excessive horizontal gap (up to 62px) between the three lines (drawer menu icon `☰`) and page title in `AppBar`.
- **Root Cause**:
  1. `category_page.dart`: `bottomNavigationBar` was a raw `Container` without `SafeArea` bottom padding.
  2. `buyer_activity_view.dart`: FAB used `bottom: 76.0`, ignoring the floating `GlassNavBar` height (72px + 16px margin + safe area).
  3. `settings_page.dart`: Had legacy `const SizedBox(height: 80)` after `Version 1.0.0`.
  4. `app_shell.dart` & `app_theme.dart`: `AppBarLeading._hasBack` checked `hasChild` without verifying `canPop`, causing tabs to allocate 2 icon slots (92px) for a single icon, compounded by default 16px `titleSpacing`.
- **Fix**:
  1. `category_page.dart`: Wrapped bottom navigation bar in `SafeArea(top: false, child: ...)` to adapt dynamically to Android system navigation bar buttons.
  2. `buyer_activity_view.dart`: Positioned FAB dynamically at `(hasBottomNav ? 88.0 : 0.0) + systemBottom + 16.0` to always float 16px above `GlassNavBar`.
  3. `settings_page.dart`: Reduced bottom spacer from 80px to 16px and unified `appBar` leading widget.
  4. `app_shell.dart`: Added `canPop` validation to `_hasBack` and tightened `widthFor` slot calculation (`slots * _slot + 6`).
  5. `app_theme.dart`: Set `titleSpacing: 0` in `appBarTheme` across light and dark themes.
  6. Added automated test suite `test/ui_appbar_spacing_and_fab_test.dart` (5/5 tests passing).
- **Files Changed**:
  - `lib/modules/category/view/category_page.dart`
  - `lib/modules/buyer/offers/view/buyer_activity_view.dart`
  - `lib/modules/settings/view/settings_page.dart`
  - `lib/widgets/app_shell.dart`
  - `lib/theme/app_theme.dart`
  - `lib/modules/buyer/delivery_challan/view/buyer_delivery_challan_view.dart`
  - `lib/modules/buyer/offers/view/buyer_offers_view.dart`
  - `lib/modules/buyer/offers/view/buyer_my_interests_view.dart`
  - `lib/modules/buyer/offers/view/buyer_request_management_view.dart`
  - `lib/modules/buyer/offers/view/buyer_today_offers_view.dart`
  - `test/ui_appbar_spacing_and_fab_test.dart`
- **Verification**: `flutter test test/ui_appbar_spacing_and_fab_test.dart` (5/5 passed); static analysis verified.

---

## Bug 55: Sign In Screen "A TextEditingController was used after being disposed" Assertion Crash
- **Symptom**: On the Sign In screen (`LoginScreen`), a red assertion error box appeared under "Mobile number" / "Sign In":
  `"A TextEditingController was used after being disposed. Once you have called dispose() on a TextEditingController, it can no longer be used."`
- **Root Cause**:
  1. When logging out (`Get.offAllNamed(AppRoutes.login)`) or navigating away from the login route, GetX invoked `LoginController.onClose()`, which disposed `usernameController` and `passwordController`.
  2. However, `LoginController` remained in GetX's dependency registry (or was registered without `fenix: true`).
  3. When `LoginScreen` was remounted, `Get.isRegistered<LoginController>()` returned `true`, and `_LoginScreenState.initState()` called `Get.find<LoginController>()`, retrieving the stale/closed controller instance with disposed `TextEditingController` instances.
  4. Passing the disposed `TextEditingController` into `GlassTextField` / `TextFormField` caused Flutter to throw `ChangeNotifier.debugAssertNotDisposed()` during widget tree build and render.
- **Fix**:
  1. `lib/modules/Auth/login/controller/login_controller.dart`:
     - Converted `usernameController` and `passwordController` to private backing fields (`_usernameController`, `_passwordController`) with self-healing public getters.
     - When either getter is called, if `_isDisposed` is true or if the controller is in a disposed state, it automatically creates a fresh, non-disposed `TextEditingController` instance.
     - Added `onInit()` lifecycle guard to ensure controllers are active and reset `_isDisposed = false`.
     - In `onClose()`, marked `_isDisposed = true` and disposed backing controllers safely.
  2. `lib/modules/Auth/login/view/login_screen.dart`:
     - In `_LoginScreenState.initState()`, added guard: if `Get.isRegistered<LoginController>()` is true and `controller.isClosed` is true, explicitly call `Get.delete<LoginController>(force: true)` and instantiate a fresh `LoginController` via `Get.put(LoginController())`.
  3. `lib/bindings/auth_binding.dart`:
     - Added `fenix: true` to `Get.lazyPut<LoginController>(() => LoginController(), fenix: true)` and `Get.lazyPut<RegisterController>(() => RegisterController(), fenix: true)`.
  4. Added automated reproduction and verification test suite in `test/login_controller_disposed_reproduce_test.dart`.
- **Files Changed**:
  - `lib/modules/Auth/login/controller/login_controller.dart`
  - `lib/modules/Auth/login/view/login_screen.dart`
  - `lib/bindings/auth_binding.dart`
  - `test/login_controller_disposed_reproduce_test.dart`
- **Verification**:
  - `test/login_controller_disposed_reproduce_test.dart`: 1/1 passed.
  - `test/login_screen_test.dart` & `test/login_password_eye_icon_test.dart`: 4/4 passed.
  - `flutter analyze lib/modules/Auth/login/ lib/bindings/auth_binding.dart test/login_controller_disposed_reproduce_test.dart`: 0 issues found.

---

## Bug 54: Hide Raw Database IDs Across Transporter Brands, Dashboards, Orders, and Contract Details
- **Symptom**: Raw internal database IDs were exposed to users in several areas:
  1. Transporter Brands: fallback displayed `"Brand ID: #12"`.
  2. Buyer Dashboard & Buyer Orders: displayed `"Order ID: 84"`.
  3. Dashboard Recent Deals: bold title was `"ID: 142"`.
  4. Seller Dashboard Deals: subtitle was `"ID: 142"`.
  5. Transporter Bidding: place bid dialog and card showed `"Contract ID: 142"`.
  6. Contract Details (Admin Section): labels appended `(ID: 15)`.
- **Root Cause**: Hardcoded text bindings displaying entity database integer IDs instead of business information.
- **Fix**:
  1. `transporter_brands_view.dart`: Replaced `"Brand ID: #${brand.id}"` with `"Verified Brand"` / `"Registered Brand"`.
  2. `buyer_dashboard_view.dart` & `buyer_orders_view.dart`: Replaced `"Order ID: ${order['id']}"` with seller name / brand / `'Confirmed Order'`.
  3. `dashboard_page.dart`: Replaced `"ID: ${contract.id}"` with clean parties row `"${contract.seller} → ${contract.buyer}"` and bag count / quantity subtitle.
  4. `seller_dashboard_view.dart`: Replaced `"ID: ${contract.contractId}"` with category and brand information (`'Category • Brand'`).
  5. `transporter_bidding_view.dart`: Replaced `"Contract ID: ${offer.contractId}"` with `offer.productTitle`.
  6. `contract_details_view.dart`: Updated `_withId` to return plain entity name without appending `(ID: $id)`.
  7. Added unit and widget tests in `test/hide_database_ids_test.dart` and updated `test/buyer_contract_details_offer_id_test.dart`.
- **Files Changed**:
  - `lib/modules/transporter/brands/view/transporter_brands_view.dart`
  - `lib/modules/buyer/dashboard/view/buyer_dashboard_view.dart`
  - `lib/modules/buyer/orders/view/buyer_orders_view.dart`
  - `lib/modules/dashboard/view/dashboard_page.dart`
  - `lib/modules/seller/dashboard/view/seller_dashboard_view.dart`
  - `lib/modules/transporter/bidding/view/transporter_bidding_view.dart`
  - `lib/modules/contracts/view/contract_details_view.dart`
  - `test/hide_database_ids_test.dart`
  - `test/buyer_contract_details_offer_id_test.dart`
- **Verification**: `test/hide_database_ids_test.dart` (4/4 passed); `test/buyer_contract_details_offer_id_test.dart` (4/4 passed); static analysis verified.

---

## Bug 53: Display Full User Name & Company Name Prioritization on Admin Offers and Seller Interests
- **Symptom**:
  1. On the Admin Offers Catalog (`AdminOffersListScreen`), the seller attribute displayed `offer.seller?.username` (often a raw 10-digit mobile number) instead of the seller's full name.
  2. On the Seller Offer Interests screen (`SellerOfferInterestsView`), the buyer line prioritized `buyer_unique_id` (raw ID like `BUY9CED...`) over human-readable buyer full name and completely omitted `buyerCompany`.
- **Root Cause**:
  1. In `admin_offers_list_screen.dart:190` & `528`, the UI directly bound to `seller.username`.
  2. In `lib/modules/seller/products/model/offer_interest_model.dart:69`, `buyer_unique_id` was checked before `buyer_name`.
- **Fix**:
  1. Added `displayName` getter to `Seller` model in `lib/modules/products/model/product_model.dart` prioritizing `fullName` before `username`.
  2. Updated `AdminOffersListScreen` attribute row and `StockHistoryDialog` to display `offer.seller?.displayName`.
  3. Updated `lib/modules/seller/products/model/offer_interest_model.dart` to prioritize `buyer_full_name`, `buyer_name`, and nested `first_name + last_name` before falling back to `buyer_unique_id`. Added `displayBuyerInfo` formatting as `'Name (Company)'`.
  4. Updated `SellerOfferInterestsView` to display `item.displayBuyerInfo` with `maxLines: 1` and `TextOverflow.ellipsis`.
  5. Updated `lib/modules/products/model/offer_interest_model.dart` to prioritize full name over username for admin interest dialog.
  6. Added widget/unit tests in `test/seller_offer_interest_identity_test.dart`.
- **Files Changed**:
  - `lib/modules/products/model/product_model.dart`
  - `lib/modules/admin_catalog/view/admin_offers_list_screen.dart`
  - `lib/modules/seller/products/model/offer_interest_model.dart`
  - `lib/modules/seller/products/view/seller_offer_interests_view.dart`
  - `lib/modules/products/model/offer_interest_model.dart`
  - `test/seller_offer_interest_identity_test.dart`
- **Verification**: `test/seller_offer_interest_identity_test.dart` (3/3 passed); `flutter analyze` clean (0 issues).

---

## Bug 52: Replace "Operation Control" Branding with "KISOR"
- **Symptom**: On the Login screen (`LoginScreen`), beneath the DaalSetu app title, the subtitle text read `'Operations control centre'`, inconsistent with client-specified branding.
- **Root Cause**: Hardcoded text `'Operations control centre'` in `lib/modules/Auth/login/view/login_screen.dart:327`.
- **Fix**:
  1. Replaced `'Operations control centre'` with `'KISOR'` in `lib/modules/Auth/login/view/login_screen.dart`.
  2. Added test assertion in `test/login_screen_test.dart` verifying that `'KISOR'` is displayed on `LoginScreen` and `'Operations control centre'` is absent.
- **Files Changed**:
  - `lib/modules/Auth/login/view/login_screen.dart`
  - `test/login_screen_test.dart`
- **Verification**: `flutter test test/login_screen_test.dart test/login_password_eye_icon_test.dart` (4/4 passed); `flutter analyze` clean (0 issues).

---

## Bug 51: Login Screen Password Eye Icon Inverted State (Closed Eye Displayed When Password Hidden)
- **Symptom**: On the Login screen (`LoginScreen`), when the password is in its initial hidden state (`•••••`), the suffix icon displays `Icons.visibility_off_outlined` (eye with slash / closed eye). When the user taps it to reveal the password text, the icon flips to `Icons.visibility_outlined` (open eye). The icon glyph mapping is inverted relative to standard UI conventions and the Register screen (`register_page.dart`), where an open eye signifies "Show password" and a crossed-out eye signifies "Hide password".
- **Root Cause**: In `lib/modules/Auth/login/view/login_screen.dart:154-156`, the ternary condition was:
  ```dart
  isVisible ? Icons.visibility_outlined : Icons.visibility_off_outlined
  ```
  rendering the crossed-out eye when `isVisible` is `false` (hidden/dots) and the open eye when `isVisible` is `true`.
- **Fix**:
  1. Updated the icon expression in `lib/modules/Auth/login/view/login_screen.dart` to:
     ```dart
     isVisible ? Icons.visibility_off_outlined : Icons.visibility_outlined
     ```
  2. Updated `test/login_password_eye_icon_test.dart` to assert exact `IconData` (`visibility_outlined` initially when obscured, `visibility_off_outlined` when revealed) across consecutive toggles.
- **Files Changed**:
  - `lib/modules/Auth/login/view/login_screen.dart`
  - `test/login_password_eye_icon_test.dart`
- **Verification**: `flutter test test/login_password_eye_icon_test.dart` (2/2 passed); `flutter test test/login_screen_test.dart` (2/2 passed); `flutter analyze` clean (0 issues).

---

## Bug 50: TSK-035 — Brand Name & Offer Name Display on Contract Screens
- **Symptom**: On "My Deal Contracts" cards and general contract views, only "Commodity" was shown; the specific Offer Name (e.g. "mix daal") and Brand Name (e.g. "Natureland Organics") were missing.
- **Root Cause**:
  1. `SellerContractModel`: `productTitle` field was absent, and `brandName` only looked up `brand_name` instead of `product_brand_name`.
  2. `seller_contracts_view.dart`: Card layout had no UI components for rendering offer title or brand chip.
  3. `ContractModel` & `ContractDetailModel`: Did not map `product_brand_name`.
- **Fix**:
  1. Updated `SellerContractModel`: added `productTitle` and `offerName` getter; mapped `product_brand_name` and `product_title`.
  2. Updated `seller_contracts_view.dart`: added clean responsive row with `IconlyLight.bag` + Offer Name and verified Brand Name chip with `TextOverflow.ellipsis`.
  3. Updated `ContractModel` and `ContractDetailModel`: added `productBrand` mapping.
  4. Updated `contract_view.dart` & `contract_details_view.dart`: displayed Brand on card and detail views.
  5. Created unit tests in `test/seller_contract_brand_offer_test.dart`.
- **Files Changed**:
  - `lib/modules/seller/contracts/model/seller_contract_model.dart`
  - `lib/modules/seller/contracts/view/seller_contracts_view.dart`
  - `lib/modules/contracts/model/contract_model.dart`
  - `lib/modules/contracts/model/contract_details_model.dart`
  - `lib/modules/contracts/view/contract_view.dart`
  - `lib/modules/contracts/view/contract_details_view.dart`
  - `test/seller_contract_brand_offer_test.dart`
- **Verification**: `test/seller_contract_brand_offer_test.dart` (2/2 passed); full regression test suite (36/36 passed); `flutter analyze` 0 issues found.

---

## Bug 49: TSK-014 — "My Offers" Rename to "My Products" in Seller Nav
- **Symptom**: Seller bottom nav tab label and drawer menu item showed "Offers" instead of "Products"; share sheet text said "My offers list".
- **Root Cause**: Three hardcoded strings across nav_page, admin_drawer, and seller_offer_export_service.
- **Fix**:
  1. `lib/modules/nav_bar/view/nav_page.dart` line 147: `label: 'Offers'` → `label: 'Products'`
  2. `lib/modules/admin_catalog/view/admin_drawer.dart` line 509: `title: 'My Offers'` → `title: 'My Products'`
  3. `lib/modules/seller/products/service/seller_offer_export_service.dart` line 197: share text → `'My products list from DaalSetu.'`
- **Files Changed**: 3 files above.
- **Verification**: Static analysis clean (0 issues); regression suite 34/34 PASSED.

---

## Bug 48: TSK-008/TSK-037 — Internal IDs Visible on Contract Detail Screens
- **Symptom**: Contract details screen showed raw internal IDs like `"rajesh kumar (ID:166 | BUY9CED677AB6)"` in the Buyer/Seller rows and `"mix daal (ID: 186)"` in the Offer row. These expose database IDs to end users.
- **Root Cause**: Hardcoded text bindings displaying entity database integer IDs instead of business information.
- **Fix**:
  1. `transporter_brands_view.dart`: Replaced `"Brand ID: #${brand.id}"` with `"Verified Brand"` / `"Registered Brand"`.
  2. `buyer_dashboard_view.dart` & `buyer_orders_view.dart`: Replaced `"Order ID: ${order['id']}"` with seller name / brand / `'Confirmed Order'`.
  3. `dashboard_page.dart`: Replaced `"ID: ${contract.id}"` with clean parties row `"${contract.seller} → ${contract.buyer}"` and bag count / quantity subtitle.
  4. `seller_dashboard_view.dart`: Replaced `"ID: ${contract.contractId}"` with category and brand information (`'Category • Brand'`).
  5. `transporter_bidding_view.dart`: Replaced `"Contract ID: ${offer.contractId}"` with `offer.productTitle`.
  6. `contract_details_view.dart`: Updated `_withId` to return plain entity name without appending `(ID: $id)`.
  7. Added unit and widget tests in `test/hide_database_ids_test.dart` and updated `test/buyer_contract_details_offer_id_test.dart`.
- **Files Changed**:
  - `lib/modules/transporter/brands/view/transporter_brands_view.dart`
  - `lib/modules/buyer/dashboard/view/buyer_dashboard_view.dart`
  - `lib/modules/buyer/orders/view/buyer_orders_view.dart`
  - `lib/modules/dashboard/view/dashboard_page.dart`
  - `lib/modules/seller/dashboard/view/seller_dashboard_view.dart`
  - `lib/modules/transporter/bidding/view/transporter_bidding_view.dart`
  - `lib/modules/contracts/view/contract_details_view.dart`
  - `test/hide_database_ids_test.dart`
  - `test/buyer_contract_details_offer_id_test.dart`
- **Verification**: `test/hide_database_ids_test.dart` (4/4 passed); `test/buyer_contract_details_offer_id_test.dart` (4/4 passed); static analysis verified.

---

## Bug 53: Display Full User Name & Company Name Prioritization on Admin Offers and Seller Interests
- **Symptom**:
  1. On the Admin Offers Catalog (`AdminOffersListScreen`), the seller attribute displayed `offer.seller?.username` (often a raw 10-digit mobile number) instead of the seller's full name.
  2. On the Seller Offer Interests screen (`SellerOfferInterestsView`), the buyer line prioritized `buyer_unique_id` (raw ID like `BUY9CED...`) over human-readable buyer full name and completely omitted `buyerCompany`.
- **Root Cause**:
  1. In `admin_offers_list_screen.dart:190` & `528`, the UI directly bound to `seller.username`.
  2. In `lib/modules/seller/products/model/offer_interest_model.dart:69`, `buyer_unique_id` was checked before `buyer_name`.
- **Fix**:
  1. Added `displayName` getter to `Seller` model in `lib/modules/products/model/product_model.dart` prioritizing `fullName` before `username`.
  2. Updated `AdminOffersListScreen` attribute row and `StockHistoryDialog` to display `offer.seller?.displayName`.
  3. Updated `lib/modules/seller/products/model/offer_interest_model.dart` to prioritize `buyer_full_name`, `buyer_name`, and nested `first_name + last_name` before falling back to `buyer_unique_id`. Added `displayBuyerInfo` formatting as `'Name (Company)'`.
  4. Updated `SellerOfferInterestsView` to display `item.displayBuyerInfo` with `maxLines: 1` and `TextOverflow.ellipsis`.
  5. Updated `lib/modules/products/model/offer_interest_model.dart` to prioritize full name over username for admin interest dialog.
  6. Added widget/unit tests in `test/seller_offer_interest_identity_test.dart`.
- **Files Changed**:
  - `lib/modules/products/model/product_model.dart`
  - `lib/modules/admin_catalog/view/admin_offers_list_screen.dart`
  - `lib/modules/seller/products/model/offer_interest_model.dart`
  - `lib/modules/seller/products/view/seller_offer_interests_view.dart`
  - `lib/modules/products/model/offer_interest_model.dart`
  - `test/seller_offer_interest_identity_test.dart`
- **Verification**: `test/seller_offer_interest_identity_test.dart` (3/3 passed); `flutter analyze` clean (0 issues).

---

## Bug 52: Replace "Operation Control" Branding with "KISOR"
- **Symptom**: On the Login screen (`LoginScreen`), beneath the DaalSetu app title, the subtitle text read `'Operations control centre'`, inconsistent with client-specified branding.
- **Root Cause**: Hardcoded text `'Operations control centre'` in `lib/modules/Auth/login/view/login_screen.dart:327`.
- **Fix**:
  1. Replaced `'Operations control centre'` with `'KISOR'` in `lib/modules/Auth/login/view/login_screen.dart`.
  2. Added test assertion in `test/login_screen_test.dart` verifying that `'KISOR'` is displayed on `LoginScreen` and `'Operations control centre'` is absent.
- **Files Changed**:
  - `lib/modules/Auth/login/view/login_screen.dart`
  - `test/login_screen_test.dart`
- **Verification**: `flutter test test/login_screen_test.dart test/login_password_eye_icon_test.dart` (4/4 passed); `flutter analyze` clean (0 issues).

---

## Bug 51: Login Screen Password Eye Icon Inverted State (Closed Eye Displayed When Password Hidden)
- **Symptom**: On the Login screen (`LoginScreen`), when the password is in its initial hidden state (`•••••`), the suffix icon displays `Icons.visibility_off_outlined` (eye with slash / closed eye). When the user taps it to reveal the password text, the icon flips to `Icons.visibility_outlined` (open eye). The icon glyph mapping is inverted relative to standard UI conventions and the Register screen (`register_page.dart`), where an open eye signifies "Show password" and a crossed-out eye signifies "Hide password".
- **Root Cause**: In `lib/modules/Auth/login/view/login_screen.dart:154-156`, the ternary condition was:
   ```dart
  isVisible ? Icons.visibility_outlined : Icons.visibility_off_outlined
  ```
  rendering the crossed-out eye when `isVisible` is `false` (hidden/dots) and the open eye when `isVisible` is `true`.
- **Fix**:
  1. Updated the icon expression in `lib/modules/Auth/login/view/login_screen.dart` to:
     ```dart
     isVisible ? Icons.visibility_off_outlined : Icons.visibility_outlined
     ```
  2. Updated `test/login_password_eye_icon_test.dart` to assert exact `IconData` (`visibility_outlined` initially when obscured, `visibility_off_outlined` when revealed) across consecutive toggles.
- **Files Changed**:
  - `lib/modules/Auth/login/view/login_screen.dart`
  - `test/login_password_eye_icon_test.dart`
- **Verification**: `flutter test test/login_password_eye_icon_test.dart` (2/2 passed); `flutter test test/login_screen_test.dart` (2/2 passed); `flutter analyze` clean (0 issues).

---

## Bug 50: TSK-035 — Brand Name & Offer Name Display on Contract Screens
- **Symptom**: On "My Deal Contracts" cards and general contract views, only "Commodity" was shown; the specific Offer Name (e.g. "mix daal") and Brand Name (e.g. "Natureland Organics") were missing.
- **Root Cause**:
  1. `SellerContractModel`: `productTitle` field was absent, and `brandName` only looked up `brand_name` instead of `product_brand_name`.
  2. `seller_contracts_view.dart`: Card layout had no UI components for rendering offer title or brand chip.
  3. `ContractModel` & `ContractDetailModel`: Did not map `product_brand_name`.
- **Fix**:
  1. Updated `SellerContractModel`: added `productTitle` and `offerName` getter; mapped `product_brand_name` and `product_title`.
  2. Updated `seller_contracts_view.dart`: added clean responsive row with `IconlyLight.bag` + Offer Name and verified Brand Name chip with `TextOverflow.ellipsis`.
  3. Updated `ContractModel` and `ContractDetailModel`: added `productBrand` mapping.
  4. Updated `contract_view.dart` & `contract_details_view.dart`: displayed Brand on card and detail views.
  5. Created unit tests in `test/seller_contract_brand_offer_test.dart`.
- **Files Changed**:
  - `lib/modules/seller/contracts/model/seller_contract_model.dart`
  - `lib/modules/seller/contracts/view/seller_contracts_view.dart`
  - `lib/modules/contracts/model/contract_model.dart`
  - `lib/modules/contracts/model/contract_details_model.dart`
  - `lib/modules/contracts/view/contract_view.dart`
  - `lib/modules/contracts/view/contract_details_view.dart`
  - `test/seller_contract_brand_offer_test.dart`
- **Verification**: `test/seller_contract_brand_offer_test.dart` (2/2 passed); full regression test suite (36/36 passed); `flutter analyze` 0 issues found.

---

## Bug 49: TSK-014 — "My Offers" Rename to "My Products" in Seller Nav
- **Symptom**: Seller bottom nav tab label and drawer menu item showed "Offers" instead of "Products"; share sheet text said "My offers list".
- **Root Cause**: Three hardcoded strings across nav_page, admin_drawer, and seller_offer_export_service.
- **Fix**:
  1. `lib/modules/nav_bar/view/nav_page.dart` line 147: `label: 'Offers'` → `label: 'Products'`
  2. `lib/modules/admin_catalog/view/admin_drawer.dart` line 509: `title: 'My Offers'` → `title: 'My Products'`
  3. `lib/modules/seller/products/service/seller_offer_export_service.dart` line 197: share text → `'My products list from DaalSetu.'`
- **Files Changed**: 3 files above.
- **Verification**: Static analysis clean (0 issues); regression suite 34/34 PASSED.

---

## Bug 48: TSK-008/TSK-037 — Internal IDs Visible on Contract Detail Screens
- **Symptom**: Contract details screen showed raw internal IDs like `"rajesh kumar (ID:166 | BUY9CED677AB6)"` in the Buyer/Seller rows and `"mix daal (ID: 186)"` in the Offer row. These expose database IDs to end users.
- **Root Cause**: Hardcoded text bindings displaying entity database integer IDs instead of business information.
- **Fix**:
  1. `transporter_brands_view.dart`: Replaced `"Brand ID: #${brand.id}"` with `"Verified Brand"` / `"Registered Brand"`.
  2. `buyer_dashboard_view.dart` & `buyer_orders_view.dart`: Replaced `"Order ID: ${order['id']}"` with seller name / brand / `'Confirmed Order'`.
  3. `dashboard_page.dart`: Replaced `"ID: ${contract.id}"` with clean parties row `"${contract.seller} → ${contract.buyer}"` and bag count / quantity subtitle.
  4. `seller_dashboard_view.dart`: Replaced `"ID: ${contract.contractId}"` with category and brand information (`'Category • Brand'`).
  5. `transporter_bidding_view.dart`: Replaced `"Contract ID: ${offer.contractId}"` with `offer.productTitle`.
  6. `contract_details_view.dart`: Updated `_withId` to return plain entity name without appending `(ID: $id)`.
  7. Added unit and widget tests in `test/hide_database_ids_test.dart` and updated `test/buyer_contract_details_offer_id_test.dart`.
- **Files Changed**:
  - `lib/modules/transporter/brands/view/transporter_brands_view.dart`
  - `lib/modules/buyer/dashboard/view/buyer_dashboard_view.dart`
  - `lib/modules/buyer/orders/view/buyer_orders_view.dart`
  - `lib/modules/dashboard/view/dashboard_page.dart`
  - `lib/modules/seller/dashboard/view/seller_dashboard_view.dart`
  - `lib/modules/transporter/bidding/view/transporter_bidding_view.dart`
  - `lib/modules/contracts/view/contract_details_view.dart`
  - `test/hide_database_ids_test.dart`
  - `test/buyer_contract_details_offer_id_test.dart`
- **Verification**: `test/hide_database_ids_test.dart` (4/4 passed); `test/buyer_contract_details_offer_id_test.dart` (4/4 passed); static analysis verified.

---

## Bug 53: Display Full User Name & Company Name Prioritization on Admin Offers and Seller Interests
- **Symptom**:
  1. On the Admin Offers Catalog (`AdminOffersListScreen`), the seller attribute displayed `offer.seller?.username` (often a raw 10-digit mobile number) instead of the seller's full name.
  2. On the Seller Offer Interests screen (`SellerOfferInterestsView`), the buyer line prioritized `buyer_unique_id` (raw ID like `BUY9CED...`) over human-readable buyer full name and completely omitted `buyerCompany`.
- **Root Cause**:
  1. In `admin_offers_list_screen.dart:190` & `528`, the UI directly bound to `seller.username`.
  2. In `lib/modules/seller/products/model/offer_interest_model.dart:69`, `buyer_unique_id` was checked before `buyer_name`.
- **Fix**:
  1. Added `displayName` getter to `Seller` model in `lib/modules/products/model/product_model.dart` prioritizing `fullName` before `username`.
  2. Updated `AdminOffersListScreen` attribute row and `StockHistoryDialog` to display `offer.seller?.displayName`.
  3. Updated `lib/modules/seller/products/model/offer_interest_model.dart` to prioritize `buyer_full_name`, `buyer_name`, and nested `first_name + last_name` before falling back to `buyer_unique_id`. Added `displayBuyerInfo` formatting as `'Name (Company)'`.
  4. Updated `SellerOfferInterestsView` to display `item.displayBuyerInfo` with `maxLines: 1` and `TextOverflow.ellipsis`.
  5. Updated `lib/modules/products/model/offer_interest_model.dart` to prioritize full name over username for admin interest dialog.
  6. Added widget/unit tests in `test/seller_offer_interest_identity_test.dart`.
- **Files Changed**:
  - `lib/modules/products/model/product_model.dart`
  - `lib/modules/admin_catalog/view/admin_offers_list_screen.dart`
  - `lib/modules/seller/products/model/offer_interest_model.dart`
  - `lib/modules/seller/products/view/seller_offer_interests_view.dart`
  - `lib/modules/products/model/offer_interest_model.dart`
  - `test/seller_offer_interest_identity_test.dart`
- **Verification**: `test/seller_offer_interest_identity_test.dart` (3/3 passed); `flutter analyze` clean (0 issues).

---

# Confirmed Technical & Product Decisions

## 1. Decision Log

| Date | Decision | Rationale | Alternatives Considered |
|---|---|---|---|
| 2026-10-17 | **Minimal Diff Implementation** | Adhere strictly to Euroside AI Rules. Change only the exact lines necessary to resolve the reported defect without refactoring untouched modules. | Complete module rewrites (rejected due to regression risk). |
| 2026-10-17 | **External Search Controller in AdminSearchBar** | Supply an external `TextEditingController` to `AdminSearchBar` so that the parent screen can clear search state deterministically during pull-to-refresh or AppBar refresh. | Retaining internal `TextField` controller (rejected because text persisted across refreshes). |
| 2026-10-17 | **UTC to Local Conversion in Negotiation Page** | Timestamps from Django backend are in UTC. Negotiation log displays must explicitly call `.toLocal()` and format as readable `dd MMM yyyy, hh:mm a`. | Applying fixed `+5:30` offsets (rejected because it breaks across daylight saving time or non-IST timezones). |
| 2026-10-17 | **Concurrent Fetch Hook in User Creation** | When `AddUserController` receives `status == "success"`, it notifies `UserController.fetchUsers()` immediately so network data arrives while the 900ms success snackbar is showing. | Relying solely on route return value (rejected because it added perceptible delay after screen popped). |
| 2026-10-17 | **Read-Only Web Backend Policy** | `P:\Daal_Broker` serves as the golden reference for business logic and database contracts. All fixes must be implemented on the Flutter app side unless explicit backend authorization is granted. | Modifying Django backend directly without authorization (rejected). |
| 2026-12-18 | **Separate Admin & Buyer Translation Dictionaries + Collision Test** | Keep Admin-specific strings in `lib/l10n/admin_translations.dart` and merge with `BuyerTranslations` in `AppTranslations`, enforced by `test/admin_localization_test.dart` so no Buyer key is overwritten. | Duplicating keys or editing `BuyerTranslations` directly (rejected due to overwrite risk). |
| 2026-12-18 | **Permission-Safe Admin App Tour** | Filter out `AppTourStep` items whose `targetKey.currentContext == null` inside `AppTourController.start` so role-gated Admin dashboard sections never stall the tour. | Hardcoding fixed step lists per role (rejected as brittle). |
| 2026-12-19 | **Display-Only Translation Rule** | `.tr` goes only where text is shown. Values that are compared, used as keys or sent to the API (statuses, KPI categories, action titles, dropdown values, snackbar titles) stay English. | Translating at the source (rejected: breaks filters, comparisons and API calls). |
| 2026-12-19 | **Pop-up Messages Translated Centrally in AppSnackbar** | AppSnackbar decides error/success from English words or colour first, then translates (`params` for `@name` placeholders). Callers pass English keys. | Pre-translating at each call site (rejected: error/success detection breaks in Hindi). |
| 2026-12-19 | **`trStatus()` for Backend Status Codes** | `lib/l10n/status_labels.dart` turns codes like `pending`/`issued` into translated words for display; the code itself is never changed. | Translating the raw code (rejected: codes are compared everywhere). |
| 2026-12-19 | **Everyday Word Glossary** | `LOCALIZATION_GLOSSARY.md`: common trade words stay as people say them (ऑफर, बिल, ब्रोकरेज, चालान, KYC); no bookish words. Shared keys keep Buyer wording. | Formal/dictionary translations (rejected by the product owner). |
| 2026-12-19 | **Source-Scanning Coverage Test** | `test/admin_l10n_coverage_test.dart` fails when a covered Admin file shows English text without `.tr`, a key is missing in any language, a translation equals English or mixes scripts, or placeholders differ. | Manual review only (rejected: missing keys fail silently in GetX). |
| 2026-12-22 | **Guides Are Tested on the App's Own Routes** | A guide test must use `AppPages.routes`; a test with its own route list hid that the guide was on a screen its route does not open. | Registering screens by hand in the test (rejected: caused Bug 100). |

---

## 2. Testing Decision Standards
- Every bug fix must include an automated unit or widget test reproducing the exact defect and verifying the fix.
- Tests must not make uncontrolled live network requests or invoke platform secure storage directly without proper mocking or harness isolation.

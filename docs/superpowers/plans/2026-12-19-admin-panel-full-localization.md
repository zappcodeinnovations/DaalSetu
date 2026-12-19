# Admin Panel Full Localization Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Every fixed text in the Admin panel shows in the selected language (EN/HI/MR/GU), using everyday words that traders actually say, without changing any behaviour.

**Architecture:** Keep the existing GetX `.tr` setup (`AppTranslations` = `BuyerTranslations` + `AdminTranslations`). Translate only at the point where text is *displayed*, never the values the code compares or sends to the backend. A source-scanning test (`test/admin_l10n_coverage_test.dart`) blocks any file we have finished from ever showing English again, and checks that every key it uses has a real HI/MR/GU entry. Screens are converted one group per task, each with its own test run and checkpoint.

**Tech Stack:** Flutter, GetX `Translations` (`'key'.tr`, `'key @name'.trParams({'name': v})`), flutter_test.

**Spec:** Findings from the 2026-12-19 review in this conversation (summary in "Background" below) and the workspace rules in `GEMINI.md`.

## Background (why text stays English today)

1. About 30 admin files show text with no `.tr` (e.g. `admin_brokerage_bills_screen.dart` ~80, `admin_category_master_screen.dart` ~45, all of `lib/modules/admin_dc/view/`).
2. `lib/l10n/admin_translations.dart` holds only ~50 keys; a `.tr` key that is missing falls back to English without any error.
3. ~105 pop-up messages (`AppSnackbar.*`) are plain English.
4. 109 titles/labels in `lib/modules/admin_catalog/config/admin_module_config.dart` feed the generic list/detail/form screens.
5. Existing translations use formal or English-in-local-script words (e.g. MR `प्रलंबित मंजुरी`, `परवानगी मॅट्रिक्स`).

## Global Constraints

- GEMINI.md Rule 5 Minimal diff: edit only display lines; never rewrite whole files.
- GEMINI.md Rule 4: delete no models, views, APIs or keys that are still in use.
- GEMINI.md Rule 6: no `reset --hard`, `clean -fd`, `push --force`; never discard the existing uncommitted changes on `dashbord_ui`.
- GEMINI.md Rule 8: every task runs its tests + `flutter analyze` on the touched paths; no "done" without output.
- GEMINI.md Rule 10: no backend changes (`P:\Daal_Broker` is read-only).
- **Translate at display only.** A string that is compared (`==`, `switch`, `if`), used as a map key, dropdown `value`, route, filter value or API field keeps its English value; only its `Text(...)` gets `.tr`.
- **Translate in `build()`, not in controllers/`onInit`.** A string translated once in a controller will not change when the language changes.
- **Never `.tr` backend data** (names, company names, cities, remarks). Backend status codes go through `trStatus()` (Task 4) only.
- **No key may exist in both** `BuyerTranslations` and `AdminTranslations` (existing collision test). If the English text is already a Buyer key (`Save`, `Cancel`, `Approve`…), reuse it and do not add it again.
- **Texts with variables** use placeholders: `'Sent by @name'.trParams({'name': node.seller})`. Never `.tr` on a string built with `$`.
- **Word style (needs your OK):** everyday spoken words; common trade words stay as people say them, written in the local script: ऑफर, बिल, ब्रोकरेज, चालान/चलन, ब्रँच, डील/सौदा, KYC, GTV. Avoid bookish words (त्वरित, अवलोकन, लंबित, प्रलंबित, दृष्टीक्षेप) and long English phrases spelled in local script (एंटरप्राइझ क्रॉस-ब्रँच… कॉन्फिगर). All words come from one glossary (Task 3) so the same English word is translated the same way everywhere.
- Allowed to stay identical to English in HI/MR/GU: `KYC`, `GTV`, `GST`, `PAN`, `OK`, `DaalSetu`, `₹`, units such as `kg`/`MT`. This list lives in the coverage test as `kSameAsEnglishAllowed`.

## Risk Analysis

| # | Risk | Impact | Mitigation |
|---|------|--------|-----------|
| R1 | `.tr` added to a value that the code compares or sends (filters, dropdown values, KPI tabs `'All'`, `'Contracts'`) | Filters stop working in HI/MR/GU | Display-only rule; widget test for KPI tab filtering in `hi_IN` (Task 5) |
| R2 | `AppSnackbar` decides error vs success by English words (`_errorWords` regex in `lib/utils/app_snackbar.dart`) | Translated errors would show as success | Translate **inside** `AppSnackbar` after the error/success decision; callers keep passing English (Task 2) |
| R3 | Admin key equal to a Buyer key overwrites Buyer text | Buyer screens change wording | Existing collision test + reuse Buyer keys |
| R4 | Key used with `.tr` but missing in HI/MR/GU | Silent English fallback (today's bug) | Coverage test fails on any missing or untranslated key (Task 1) |
| R5 | Longer Hindi/Gujarati words overflow buttons, chips, table headers | Yellow overflow stripes / cut text | Phone check in Gujarati per task; `maxLines`/`overflow: TextOverflow.ellipsis` only where it overflows |
| R6 | Removing `const` from `Text(...)` when adding `.tr` | Compile errors | `flutter analyze` after every task |
| R7 | Existing widget tests look for English text | Tests break | Tests run without a locale, so `.tr` returns the English key; full `flutter test` each task |
| R8 | Central `.tr` in `AppSnackbar` also affects Buyer pop-ups | Buyer messages that have keys become translated | This is the wanted result; messages without a key stay as they are (`.tr` returns the input) |
| R9 | Uncommitted earlier localization work mixed with new work | Hard to roll back one step | Checkpoint before Task 1 and one checkpoint per task (needs your approval to commit) |

**Rollback plan:** each task touches only the files it lists. With commits: `git revert <task-commit>`. Without commits: restore only that task's listed files after you confirm. The dictionary keys a task adds are harmless if left behind.

---

### Task 0: Baseline and checkpoint

**Files:** none changed.

- [ ] **Step 1: Record baseline** — Run: `flutter test` and `flutter analyze lib test`. Save pass/fail counts in the task notes. Any test that already fails is listed as pre-existing and is not fixed in this plan.
- [ ] **Step 2: Checkpoint the earlier, uncommitted admin localization work** — only with your approval: `git add` the 16 files from `git status` and commit `feat(admin): admin language picker, tour and first admin translations`. Without approval, continue and do not touch those changes.

### Task 1: Coverage safety-net test

**Files:**
- Create: `test/admin_l10n_coverage_test.dart`

**Interfaces:**
- Produces: `const List<String> kCoveredFiles` (repo-relative paths; later tasks append to it), `const Set<String> kSameAsEnglishAllowed`, and the `// l10n-ignore` line marker that skips one line.

- [ ] **Step 1: Write the test** with four tests, reading files with `dart:io` and reading translations from `AppTranslations().keys`:
  1. `'covered admin files have no hard-coded English UI text'` — for each line in `kCoveredFiles` without `// l10n-ignore`, flag a single-quoted literal that contains a letter and is **not** followed by `.tr` or `.trParams` when it is (a) the first argument of `Text(`, or (b) the value of a named argument `label|title|hintText|labelText|helperText|tooltip|message|subtitle|semanticLabel|confirmText|cancelText`. Failure message lists `file:line: text`.
  2. `'every .tr key in covered files exists in all four locales'` — collect `'...'` literals directly followed by `.tr` or `.trParams`; each must be a key in `en_US`, `hi_IN`, `mr_IN`, `gu_IN`.
  3. `'HI/MR/GU values are actually translated'` — for every key from test 2, `hi/mr/gu` value must differ from the `en_US` value unless the value is in `kSameAsEnglishAllowed`.
  4. `'trParams placeholders match across locales'` — for keys containing `@`, the set of `@word` placeholders is identical in all four values.
- [ ] **Step 2: Seed** `kCoveredFiles` with the files already done: `lib/modules/settings/view/settings_page.dart`, `lib/modules/admin_catalog/view/admin_drawer.dart`, `lib/modules/admin_notifications/view/admin_notification_view.dart`.
- [ ] **Step 3: Run** `flutter test test/admin_l10n_coverage_test.dart`. Expected: test 1 FAILS listing the 6 English texts left in `admin_drawer.dart`; tests 2–4 PASS. Proves the net catches real misses.
- [ ] **Step 4: Fix `admin_drawer.dart`** — `.tr` on the listed display texts and add any missing keys to all four maps in `AdminTranslations` (or reuse Buyer keys).
- [ ] **Step 5: Run** the coverage test + `test/admin_localization_test.dart` + `flutter analyze lib/modules/admin_catalog/view/admin_drawer.dart`. Expected: all PASS, no issues.
- [ ] **Step 6: Checkpoint** (commit if approved): `test(l10n): admin coverage safety net; translate remaining drawer text`.

### Task 2: Translate pop-up messages centrally in AppSnackbar

**Files:**
- Modify: `lib/utils/app_snackbar.dart`
- Modify: `lib/l10n/admin_translations.dart`
- Test: `test/app_snackbar_l10n_test.dart` (create)

**Interfaces:**
- Consumes: none. Produces: callers keep passing English text; `AppSnackbar` translates it. No caller changes.

- [ ] **Step 1: Write failing tests** (widget tests with `GetMaterialApp(translations: AppTranslations(), locale: Locale('hi','IN'))`):
  - `'error message shows in Hindi and is still treated as an error'` — `AppSnackbar.showError(message: 'Failed to load data')` (or any English admin message added to the dictionary in Step 3): expect the Hindi text on screen and the error styling/dialog the English version gets today.
  - `'message without a key is shown unchanged'` — backend text `'Seller ABC not found'` appears exactly as passed.
  - `'OK button is translated'` in `showNotice`.
- [ ] **Step 2: Run** `flutter test test/app_snackbar_l10n_test.dart` → FAIL (English shown).
- [ ] **Step 3: Implement** — in `_show`, `_showErrorDialog`, `showNotice`, and the heading path of `snackbar(...)`: run the existing error/success decision and `_clean(...)` on the **English** text first, then apply `.tr` to the text that is shown. `const Text('OK')` becomes `Text('OK'.tr)`. Add the English messages found with `grep -rhoE "AppSnackbar\.\w+\([^;]*'[^']+'" lib/modules/admin_* lib/modules/users lib/modules/dashboard` to `AdminTranslations` (literal ones only; skip ones built with `$`, they are handled in their screen task with `trParams`).
- [ ] **Step 4: Run** the new test + `flutter test` (full; R8 Buyer check) + `flutter analyze lib/utils/app_snackbar.dart`. Expected: PASS, no new failures versus Task 0 baseline.
- [ ] **Step 5: Checkpoint**: `feat(l10n): translate pop-up messages after error/success detection`.

### Task 3: Glossary and everyday wording for existing admin keys

**Files:**
- Create: `docs/ai-context/LOCALIZATION_GLOSSARY.md`
- Modify: `lib/l10n/admin_translations.dart` (values only; keys unchanged)

- [ ] **Step 1: Write the glossary** — one table, columns `English | हिन्दी | मराठी | ગુજરાતી | note`, for the ~60 recurring words: Pending, Approved, Rejected, Active, Suspended, Draft, Issued, Dispatched, Delivered, Cancelled, Offer, Bill, Brokerage, Challan, Branch, Deal, Buyer, Seller, Transporter, Driver, Vehicle, Category, Complaint, Settings, Permissions, Role, Report, Search, Filter, Sort, Save, Submit, Approve, Reject, Assign, Total, Quantity, Rate, Amount, Date, etc. Example rows: Pending → बाकी / बाकी / બાકી; Live → चालू / चालू / ચાલુ; Permissions → परमिशन/अनुमति, परवानग्या, પરવાનગી.
- [ ] **Step 2: Your review of the glossary** (stop point — wording is your decision).
- [ ] **Step 3: Rewrite the ~50 existing HI/MR/GU values** in `AdminTranslations` to match the glossary (e.g. MR `प्रलंबित मंजुरी` → `मंजुरी बाकी`, `थेट ऑफर्स` → `चालू ऑफर्स`).
- [ ] **Step 4: Run** `flutter test test/admin_localization_test.dart test/admin_l10n_coverage_test.dart test/admin_tour_guide_test.dart`. Expected: PASS.
- [ ] **Step 5: Checkpoint**: `fix(l10n): everyday wording for admin translations + glossary`.

### Task 4: Backend status codes → translated label

**Files:**
- Create: `lib/l10n/status_labels.dart`
- Test: `test/status_labels_test.dart`

**Interfaces:**
- Produces: `String trStatus(String? raw)` — trims and lowercases `raw`, also accepts `_`/`-` separated (`in_transit`), maps known codes to an English display key (`'pending' → 'Pending'`, `'in_transit' → 'In Transit'`), returns `key.tr`. Unknown/empty input returns `raw ?? ''` unchanged.

- [ ] **Step 1: Write failing tests**: `trStatus('PENDING')` in `hi_IN` → `'बाकी'` (glossary value); `trStatus('in_transit')` in `mr_IN` → glossary value; `trStatus('weird_code')` → `'weird_code'`; `trStatus(null)` → `''`; in `en_US` `trStatus('approved')` → `'Approved'`.
- [ ] **Step 2: Run** → FAIL (no file).
- [ ] **Step 3: Implement** with the status list from Task 3 glossary; add any missing keys (reuse Buyer keys where they exist).
- [ ] **Step 4: Run** test + `flutter analyze lib/l10n`. PASS.
- [ ] **Step 5: Checkpoint**: `feat(l10n): trStatus for backend status codes`.

### Tasks 5–12: Screen groups (same 6 steps each)

For each group:
1. **Add** the group's files to `kCoveredFiles`.
2. **Run** the coverage test → FAIL; the output is the exact to-do list for the group.
3. **Fix** each listed line: `.tr` on display text, `trParams` for texts with variables, `trStatus(...)` where a backend status is shown, `// l10n-ignore` only for backend data or brand names. Remove `const` where needed. Add keys to all four maps (glossary words; reuse Buyer keys).
4. **Run** coverage test + `test/admin_localization_test.dart` + the group's existing tests (listed) + `flutter analyze <group paths>` → PASS, no issues.
5. **Phone check** in Gujarati and Hindi on the group's screens (R5): no overflow, filters/actions still work.
6. **Checkpoint**: `feat(l10n): translate admin <group>`.

**Task 5: Dashboard** — `lib/modules/dashboard/view/dashboard_page.dart`, `admin_dashboard_sections.dart`, `admin_overview_kpis_view.dart`, `admin_global_search.dart` (fixed labels only, not search results), `my_branches_sheet.dart`, `admin_deals_in_negotiation_view.dart`, `simplified_trading_demo_view.dart`.
Extra test in `test/admin_overview_kpis_l10n_test.dart`: `'KPI category tabs show Hindi but still filter'` — pump `AdminOverviewKpisView` under `hi_IN`, tap the tab showing the Hindi word for Contracts, expect only the Contracts section visible (R1: `_categories` stay English, only the chip text is `.tr`).

**Task 6: Users** — `lib/modules/users/view/user_view.dart`, `add_user_screen.dart`, `edit_user_screen.dart`, `role_management_card.dart`, `user_detail_screen.dart`, `user_form_parts.dart`.

**Task 7: Generic module screens + config** — `lib/modules/admin_catalog/view/admin_module_list_screen.dart`, `admin_record_detail_screen.dart`, `admin_record_form_screen.dart`, `lib/widgets/admin_common_widgets.dart`. Config titles/labels are translated where they are **shown** (`Text(field.label.tr)`); `admin_module_config.dart` itself is not edited (R1: titles may be used as identifiers).
Extra test added to the coverage file: `'every title/label literal in admin_module_config.dart exists in all locales'` — regex `(title|label):\s*'([^']+)'` over that file; each value must pass tests 2–3 rules.

**Task 8: Offers & deals** — `admin_offers_list_screen.dart`, `negotiation_page.dart`, `offer_interests_dialog.dart`, `approve_deal_dialog.dart`, `on_behalf_actions.dart`, `tag_users_sheet.dart`, `stock_history_dialog.dart`, `lib/modules/admin_catalog/config/admin_actions.dart` (dialog texts only, e.g. line 614 `'Create the contract for "@title".'`).

**Task 9: Brokerage bills** — `admin_brokerage_bills_screen.dart` (~80 texts, largest single file; run existing bill tests: `flutter test test/ --plain-name "brokerage"`).

**Task 10: Category & complaints** — `admin_category_master_screen.dart` (e.g. `'Sent by @name'`, `'City: @city'`), `admin_complaints_view.dart`.

**Task 11: Roles, permissions, branch** — `admin_roles_screen.dart`, `admin_sub_admin_permissions_screen.dart`, `admin_permission_toggle_panel.dart`, `admin_permissions_matrix_screen.dart`, `admin_branch_settings_screen.dart`, `lib/modules/admin_reports/view/admin_branch_reports_view.dart`.

**Task 12: Logistics** — `lib/modules/admin_dc/view/admin_create_dc_view.dart`, `admin_dc_details_view.dart`, `admin_dc_list_view.dart`, `admin_manual_dc_view.dart`, `transport_bids_sheet.dart`, `assign_driver_dialog.dart`, `assign_vehicle_dialog.dart`, `assign_picker_sheet.dart`.

### Task 13: Final regression and report

- [ ] **Step 1:** `flutter test` (full) → compare with the Task 0 baseline: no new failures.
- [ ] **Step 2:** `flutter analyze lib test` → no new issues.
- [ ] **Step 3:** Phone pass as Admin in all four languages: dashboard → drawer → each module → one create/edit form → one error pop-up → switch language while on a screen (text updates without restart).
- [ ] **Step 4:** Update `docs/ai-context/TASK_STATE.md`, `DECISIONS.md` (display-only rule, central snackbar translation, `trStatus`, glossary), `BUG_LOG.md` (root cause: missing `.tr` + missing keys, silent fallback), `TEST_STRATEGY.md` (coverage test usage).
- [ ] **Step 5:** Rule 24 report: Files Changed, Why, Risks, Regression Risk, Testing Performed (with outputs), Rollback Steps, Future Improvements.

## Review Focus

- Switching language while a screen is open: text built in controllers stays in the old language — expect everything visible to change at once.
- Backend error text inside a pop-up: must appear unchanged and still red, never turned into a green success.
- Dropdowns and filter chips in HI/MR/GU: choosing a value must send the same English value to the API as in EN (Tasks 5, 8, 9, 12 phone checks; KPI test in Task 5).
- Gujarati text in narrow places (chips, table headers, two-button dialogs): no overflow stripes.
- Texts with numbers or names (`'Sent by @name'`, counts): the name/number appears in the right place in each language, digits follow the existing `localizeDigits` behaviour where it is already used.

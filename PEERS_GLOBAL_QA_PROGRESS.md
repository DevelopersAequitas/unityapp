# PEERS GLOBAL — QA PROGRESS LOG

Started: 2026-12-11 · Branch: `develop` · App: `unity_app` v2.0.8+85 · Flutter 3.50.0 / Dart 3.14.0
Rule: nothing is marked PASS unless it was actually executed. No commit / push / deploy performed.

## 0. Environment (verified)
| Item | Value |
|---|---|
| Device | Samsung SM-A528B (Galaxy A52s 5G), Android 14 / API 34, arm64-v8a, 1080x2400 @450dpi |
| ADB | wireless (`adb-RZCRA080X4Z-AZDFjZ._adb-tls-connect._tcp`), adb 37.0.0 |
| Device users | 0 Owner (current), 150 Secure Folder (shell cannot access — do not touch) |
| Installed: prod | `com.peers.peersunity` v2.0.8 (code 83), Play Store install — **user's real app, NOT touched** |
| Installed: dev | `com.peers.peersunity.dev` v2.0.8 (code 85), DEBUGGABLE debug build, side-by-side — QA target |
| Other app on device | `com.unity.leadersapp.dev` (sibling app, out of scope, NOT touched) |
| Backend for debug builds | `https://dev.peersunity.com/api/v1` (forced by `devBaseUrlForAllDebugBuilds=true`) |
| Backend for release/profile | **PRODUCTION** `https://unity.peersglobal.com/api/v1` — never run write tests with a release build |
| Firebase project | `peers-global-app` |

## 1. Blockers
| ID | Blocker | Impact | Workaround |
|---|---|---|---|
| B-01 | Claude-in-Chrome extension not connected (failed twice; `list_connected_browsers` = []) | Cannot read/update the Google Sheets QA report | Mirroring every sheet tab as CSV under `qa_report/` in the exact schema requested; paste/import when the extension is reconnected |
| B-02 | Login is phone-OTP (SMS/WhatsApp) | Cannot authenticate as a new user unattended; OTP entry is left to the user | Test only what an existing persisted session allows; unauthenticated flows; static + unit/widget tests |

## 2. Done so far
- [x] Repo discovery (2030 dart files, 27 feature modules, 19 test files)
- [x] `flutter pub get` OK
- [x] `flutter analyze`: **0 errors, 0 warnings, 1115 infos** (1006 = repo-wide `package:flutter/material.dart` deprecation in Flutter 3.50; rest lint-level)
- [x] Device detected, packages + build flavor identified

## 3. Findings so far (to be verified / sized)
| ID | Sev (provisional) | Finding | Status |
|---|---|---|---|
| F-01 | P2 | Developer emails + real-looking phone numbers + generic test emails (`test@gmail.com`, `dev1@gmail.com`…) hardcoded in client `lib/core/constants/app_environment.dart` → PII/ account-enumeration surface in every shipped APK | static, to verify usage |
| F-02 | P1? | `isDevPasswordEmail()` enables an email+password login path in **production** builds for generic test accounts (`login_screen.dart:113`). Server-side enforcement unverified | investigating |
| F-03 | P3 | `docs` say v2.0.5+77 / "10 tests"; actual is 2.0.8+85 / 19 test files — documentation drift | doc only |
| F-04 | P3 | `flutter analyze` 1006 `deprecated_member_use` (material.dart → material_ui) will become a migration task | informational |

## 4. Pending
- Build + install debug dev flavor, verify on-device base URL via logcat
- Run full `flutter test`
- Static audit: auth/token storage, Dio interceptors, Hive encryption, manifest (allowBackup, exported components), deep links, RBAC role checks
- On-device smoke test of reachable screens, logcat/ANR monitoring, startup-time measurement
- Regression tests for each fixed defect

## 5. Fixes applied (uncommitted, on `develop`)
| ID | Sev | Fix | Files | Verification |
|---|---|---|---|---|
| FIX-01 | P1 | Bearer token + FCM token were logged in clear text (`debugPrint` reaches logcat in release). Now masked via new `SecretRedactor.mask()` and `kDebugMode`-guarded | `lib/core/utils/secret_redactor.dart` (new), `main.dart`, `auth_bloc.dart`, `auth_local_datasource.dart`, `edit_business_info_screen.dart`, `push_notification_service.dart` | Regression test failed before, passes after (`test/core/security/token_logging_test.dart`, 5 tests incl. a source guard). Analyzer clean. **Not yet re-verified on the phone** (dev app is logged out) |
| FIX-02 | P2 | `_RetryInterceptor` replayed POST/PATCH on send/receive timeout and 502-504 (duplicate posts/deals/orders). POST/PATCH now retry only on `connectionTimeout` | `lib/core/network/dio_client.dart` | `test/core/network/dio_retry_policy_test.dart` 11/11 (was 6 red). Trade-off: POST on a reset keep-alive connection is no longer auto-retried |
| TEST-FIX | - | 9 of the 20 baseline failures repaired without weakening assertions: error-handler (5, new `@visibleForTesting` override), dev-URL expectations (2, domain moved to `dev.peersunity.com` on 2026-12-10), maintenance (2, legacy email is normalised by design; binding init) | `app_error_handler.dart`, 3 test files | Each file re-run green. **Full suite not re-run since** |

## 6. Baseline test run (before any change): 120 tests, 100 passed, 20 failed
Still failing (11): speed_networking_flow (8) + summary (1) — stale expectations after UI changes of 2026-12-01..10 and `LivingAppConfigService.fetchConfig()` called from `SpeedNetworkingWaitingView.initState` (real Dio call, pending timers); countdown_urgency (1); first_offer_paywall (1). Not yet triaged individually.

## 7. Still-open findings (static, not yet fixed)
- F-05 P1: Hive boxes are not encrypted; token + user PII in plaintext; contradicts documented control SEC-03. `android:allowBackup` unset (defaults to true).
- F-07 P2: no token refresh and no global 401 handling (docs claim both); expiry only detected by the startup session check.
- F-02 P2: client-side password-login allowlist for generic test accounts is shipped in production builds; server enforcement unverified.
- F-01 P2: developer emails/phone numbers hardcoded in `app_environment.dart`.
- P3: Google Maps key in manifest (confirm key restrictions); `DioClient` overwrites the `httpClientAdapter` of an injected `Dio`, which makes it hard to test.

## 8. Deliverables
- `qa_report/Peers_Global_QA_Tracker.xlsx` — README + live Summary + 30 module tabs (M01-M27 = MOD-01..27, M28 Leadership, M29 Maintenance, M30 Other). Formulas verified in Excel against hand-computed sample data (0 errors).
- Google Sheet: still blocked (B-01).

## 9. State
PAUSED by the user on 2026-12-11. Waiting for the user's issues list, which will be entered into the tracker per module. Device audit, on-device testing and the remaining test repairs are not done.

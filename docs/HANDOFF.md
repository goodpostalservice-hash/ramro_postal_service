# Project handoff

Updated: 14 December 2026. The assessment below used HEAD `5b65c4f` on 21 September 2026. The current Git sync is recorded first; it still includes substantial staged, unstaged, and untracked work.

## 14 December 2026 Git sync

- Fast-forwarded local `main` from `5b65c4f` to `30fb1c7` (`origin/main`). No local commit or push was made.
- Saved all existing staged, unstaged, and untracked work in `stash@{0}` (`backup before main sync 2026-12-14`) before updating. Kept the stash as a recovery copy after resolving 17 overlapping files. The original 11 unstaged paths and 14 untracked paths remain; staged paths were restored with merge resolutions.
- Kept the local legal-document response model and integrated the incoming delete-account data source, repository, use case, binding, controller, and screen. The account-deletion GET explicitly has no automatic retries. Successful deletion clears account-scoped caches, secure tokens, user data, role, and login state.
- Kept the incoming iOS map permissions/keys and static map preview, the local address/auth guards, and both sides of the navigation change. Preserved the local dependency list plus upstream `icons_launcher`; changed its constraint from `^3.1.0` to `^3.0.3` because the upstream version requires Dart 3.10 while this project uses Dart 3.9. Regenerated `pubspec.lock` and the tracked macOS plugin registrant with `flutter pub get`.
- Validation: focused address/API/auth/settings tests passed. Full `flutter test --no-pub --reporter expanded`: **127 passed, 1 failed** (the existing `house_area_store_test.dart:51` label-order mismatch described below). `flutter analyze --no-pub`: **100 info findings, 0 warnings, 0 errors**, exit 1 as in the earlier baseline. No device or release build was run. `git diff --check` still reports the pre-existing unstaged house-marker whitespace; the staged check reports pre-existing whitespace in the vendored navigation plugin.
- Next: decide the house-label display order and fix the matching code or test; review the merged delete-account flow on a device and verify its backend response. Keep the backup stash until the updated work is committed and reviewed.

## Current task and outcome

The requested task was to analyze the project and create root Codex instructions, an architecture map, and a handoff. Created:

- [`../AGENTS.md`](../AGENTS.md): concise exploration, modification, validation, and documentation instructions.
- [`PROJECT_MAP.md`](PROJECT_MAP.md): startup, architecture, all 16 feature directories, important classes, data flows, house rendering, storage, configuration, and test locations.
- This file: current state, implemented work, validation results, unresolved issues, and next steps.

Review covered Dart features/core/routes/bindings, tests, native host configuration, the vendored navigation dependency, and existing client/map documents. Application behavior, dependencies, and pre-existing tests were not changed. No commit or staging operation was performed. This was a repository/code assessment, not a live backend or device acceptance test.

The visible implementation work at handoff centers on house-number rendering and caching. The IDE's active file was `lib/features/home/presentation/controllers/house_label_icon.dart`. Related untracked files include the label transitions, viewport adapter, region store, retry notice, map tests, and map review/implementation notes; preserve them along with staged changes.

## Implemented fixes already present at inspection

These are existing working-tree improvements, not fixes made during this documentation task. Tests provide the validation scope below; native behavior remains unverified.

| Area | Implemented behavior | Evidence |
| --- | --- | --- |
| Auth/session | Dedicated normalized User/Driver role; session restoration requires token + login flag + valid role; conflicting/missing roles fail closed; OTP/registration flow guards | `AuthController`, `SplashScreen`, `SStorageUtil`; auth/session tests |
| Logout | Bounded best-effort server logout; each local cleanup is attempted even when another fails | `AuthController._clearLocalSession`, `auth_controller_logout_test.dart` |
| API reliability | Per-request timeouts, bounded opt-in GET retries, cancellation during backoff, structured failure metadata, upload image field handling | `ApiClient`, `FailureMapper`, `api_client_test.dart` |
| Profile cache | Account/role isolation, transient-error fallback, seven-day expiry, invalidation on successful update, stale-profile edit guards | Profile local source/repository/controller and cache tests |
| Response parsing | Mixed numeric/string earnings, empty order responses, auth verification metadata, successful empty profile-update response handling | Corresponding response tests under `test/` |
| Address/search | Ramro-first coordinate lookup with bounded Google fallback; address formatting; result-source preservation and stale-query guards | `LocationDetailsResolver`, `SearchAddressController`, address/search tests |
| QR/UI | Newest Home QR selection/synchronization, protected dialog dismissal, stale-data deletion guard, consistent button dimensions, settings bindings | QR controller/dialog, button, and settings tests |
| House maps | Reversible fades, viewport collisions, region reuse, bounded cache/icon work, stable selection IDs, obsolete-result guards, partial-data notice, background parsing | House controller/helpers and map tests; one label-order assertion currently fails |
| Android navigation | Local plugin with NDK 27 Mapbox artifacts and receiver-registration patches | `third_party/flutter_mapbox_navigation_plus/android/`; not device-validated in this task |

## Validation run in this task

Environment: Linux; Flutter 3.35.0, Dart 3.9.0. Dependencies were already resolved, so `--no-pub` was used. The default `/snap/bin/flutter` launcher failed because Snap could not track the application process. The SDK configured in `android/local.properties`, `/home/rajesh/fvm/versions/3.35.0`, worked after allowing its SDK-cache access outside the workspace.

| Command/check | Result |
| --- | --- |
| `/home/rajesh/fvm/versions/3.35.0/bin/flutter --version` | Confirmed Flutter 3.35.0 / Dart 3.9.0 |
| `/home/rajesh/fvm/versions/3.35.0/bin/flutter test --no-pub --reporter expanded` | **127 passed, 1 failed**, exit 1, across 29 test files |
| `/home/rajesh/fvm/versions/3.35.0/bin/flutter analyze --no-pub` | **100 info-level findings, 0 warnings, 0 errors**, exit 1; 93 app findings and 7 in the vendored plugin |
| Documentation checks | All 54 relative links resolve; new files pass trailing-whitespace, final-newline, and code-fence checks. Scoped `git diff --check` passes; new untracked files were checked separately. |

Logs for this session are `/tmp/ramro-project-docs-tests.log` and `/tmp/ramro-project-docs-analysis.log`. They are local, temporary artifacts; the results above are recorded here so a later session does not depend on those files.

Failing test:

```text
test/house_area_store_test.dart:51
disk cache preserves complete data and the original timestamp
Expected: 'A 0012-A'
Actual:   '0012-A A'
```

`AddressData.mapLabel` currently joins `houseNum` before `subZone`; the test expects `subZone` first. The preceding record-count, house-number, and timestamp assertions pass. This is a label-format contract mismatch, not evidence that the cache dropped those records. Establish the intended display order before changing the getter or expectation.

The 8 September map implementation note reports an earlier successful focused run; it does not describe the present full-suite result. Analysis findings are an existing lint/deprecation baseline, not a successful clean analysis run.

Not run: dependency upgrades, release/debug native builds, CocoaPods/Xcode builds, live API calls, physical-device tests, frame/memory profiling, or production acceptance. No claim is made that native maps, camera permissions, turn-by-turn navigation, or signing work on devices.

## Unresolved issues and follow-up findings

| Priority | Finding and evidence | Follow-up |
| --- | --- | --- |
| High | Label-order test failure in `test/house_area_store_test.dart:51` versus `AddressData.mapLabel` in `lib/features/home/data/models/map_data_response.dart` | Resolve expected display order, apply a focused fix, rerun house-map tests and the suite. |
| High | `ApiConstant.deleteSavedAddress(int id)` constructs `/delete-address/$id;` with a literal trailing semicolon; `AddressRemoteDataSourceImpl.deleteSavedAddress` calls it via GET | Confirm backend contract and remove the semicolon if unintended; cover the exact request URI. No live failure was reproduced here. |
| High | `android/app/build.gradle.kts` uses `MAPBOX_DOWNLOADS_TOKEN` for the runtime `mapbox_access_token` resource, while `android/settings.gradle.kts`/the plugin use it for download authentication. `.env` is also bundled as a Flutter asset | Separate public runtime and private download configuration; check actual token type without exposing values. Do not infer token privileges from the variable name alone. |
| High | `docs/feature-status.md` says Drivers cannot cancel after acceptance, but `_StatusUpdater` in `lib/features/orders/presentation/pages/order_detail.dart` exposes Cancel for accepted, nonterminal orders | Reconcile the product rule with UI and backend enforcement; add status-transition coverage. Current behavior is not an established approved policy. |
| Medium | Notifications are advertised as available, but data source/repository/controller operations are empty; delete is commented and mark-all only displays a success message | Implement the backend flow or revise client-facing status. See `lib/features/notification/`. |
| Medium | iOS `Runner/Info.plist` lacks location usage descriptions and Mapbox access-token configuration; `Runner/AppDelegate.swift` only registers plugins and has no Google Maps API-key setup | Complete/verify iOS native configuration on macOS before claiming parity. Camera/photo descriptions are present. |
| Medium | `/map` cache coverage assumes complete radius results at detail zoom 20. Explicit partial metadata is handled, but silent caps or smaller server coverage cannot be detected | Confirm radius units, returned coverage, count/`has_more` semantics, and truncation behavior with backend owners. |
| Medium | Native marker fade/collision workload has test coverage but no device profiling here | Exercise dense-area pan/zoom, rapid reversal, rotation/tilt, satellite mode, slow network, background/resume; measure frame drops, label latency, payload size, and memory. |
| Medium | Android release signing properties are cast unconditionally when the release signing config is created, although loading `key.properties` is conditional | Verify fresh-machine build prerequisites; absent signing properties may fail Gradle configuration before a build. |
| Low | Root analysis exits nonzero with 100 info diagnostics, including vendored code; no CI workflow was found | Address lint groups in scoped work and establish a reproducible CI baseline without mixing cleanup into feature changes. |
| Review | Search history uses a global Hive box and is not cleared by account logout; house regions are also outside account-scoped cleanup | Confirm desired cross-account persistence policy before changing it. Profile data already has explicit account isolation. |

These are source-backed findings and verification gaps, not a claim that every backend or runtime behavior has been reproduced. Existing client manuals also describe business rules that need server enforcement (first-driver acceptance and one active order). Frontend availability alone does not establish those guarantees.

## Suggested next steps

1. Resolve the house-label display order and restore the test baseline. Start with `flutter test --no-pub test/house_area_store_test.dart`, then the related map tests and full suite.
2. Review the saved-address deletion URI, Mapbox token wiring, and accepted-order cancellation discrepancy in separate focused changes.
3. Reconcile notification status and client documentation with implemented behavior.
4. Validate Android navigation/maps on a physical device; complete iOS setup and run the same core flows on iOS if that platform is in scope.
5. Confirm `/map` completeness with the backend and profile dense house-marker workloads before changing cache limits or rendering architecture.
6. Keep this handoff current: distinguish implemented changes, test outcomes, backend assumptions, and device checks. Use [PROJECT_MAP.md](PROJECT_MAP.md) to locate the relevant layers and [the manual guide](client-manual-testing-guide.md) for acceptance scenarios.

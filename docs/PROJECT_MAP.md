# Project map

Inspected: 21 September 2026. This describes the working tree, including staged, unstaged, and untracked implementation work. See [HANDOFF.md](HANDOFF.md) for verification results and outstanding issues.

## Product and stack

Ramro Postal Service is a Flutter mobile app for postal-address discovery, house-number maps, saved locations, QR location sharing, and driver deliveries. The two mobile roles are `user` and `driver`. Merchant order creation lives outside this repository; mobile order creation, real-time tracking, and online payment are listed as planned in the client documents.

The repository contains Android and iOS hosts; there is no app-level web or desktop host. Android is the platform covered by the existing client acceptance documents. iOS source presence does not establish release readiness.

| Area | Implementation |
| --- | --- |
| App version / language | `pubspec.yaml`: `1.0.5+25`, Dart `^3.9.0`; inspected SDK Flutter 3.35.0 / Dart 3.9.0 |
| Navigation, injection, reactive state | GetX: `GetMaterialApp`, `GetPage`, feature bindings, controllers, `Rx`/`Obx` |
| Backend transport and results | Dio `ApiClient`; `dartz` `Either<Failure, T>`; response models |
| Persistence | Hive via `SStorageUtil`; `flutter_secure_storage` for the access token |
| Maps and directions | Google Maps widgets, Google Places/geocoding, Google route polylines |
| Turn-by-turn navigation | Local `flutter_mapbox_navigation_plus` plugin in `third_party/` |
| Location and QR | Location/permission services, `mobile_scanner`, `qr_flutter`, printing/sharing helpers |
| UI | Shared design tokens, theme extensions, Montserrat/Roboto/SF Pro Display assets |

Firebase and OneSignal packages are declared in `pubspec.yaml`, but no Firebase/OneSignal initialization was found in `lib/`. A declared dependency is not proof of an implemented integration.

## Repository layout

| Path | Responsibility |
| --- | --- |
| [`lib/main.dart`](../lib/main.dart) | Environment/storage initialization, permanent services, app theme, root network banner |
| [`lib/splash.dart`](../lib/splash.dart) | Splash animation and restored-session routing |
| [`lib/routes/app_routes.dart`](../lib/routes/app_routes.dart) | Named route definitions, route arguments, binding composition |
| [`lib/di/initial_binding.dart`](../lib/di/initial_binding.dart) | Initial `SelectRoleController` registration |
| [`lib/core/`](../lib/core/) | Networking, failures, storage, models, location services, UI foundations |
| [`lib/features/`](../lib/features/) | Sixteen feature directories; see the feature index below |
| [`test/`](../test/) | 29 unit/widget test files; includes mocked authentication flow tests |
| [`assets/`](../assets/) | Fonts, icons/SVGs, banners, images, and flags declared in `pubspec.yaml` |
| [`android/`](../android/) / [`ios/`](../ios/) | Native hosts, permissions, build configuration, signing integration |
| [`third_party/flutter_mapbox_navigation_plus/`](../third_party/flutter_mapbox_navigation_plus/) | Vendored Dart/Kotlin/Swift navigation plugin |
| [`docs/README.md`](README.md) | Index of existing client manuals, acceptance guides, PDFs, and flowcharts |

`build/` and `.dart_tool/` are generated. The root README remains Flutter boilerplate. No repository CI workflow or separate `integration_test/` directory was found in this snapshot.

## Startup, navigation, and dependency injection

1. `main()` initializes Flutter and edge-to-edge UI, loads `.env`, and initializes Hive through `SStorageUtil.initStorage()` (including `UserDataAdapter` and legacy role migration).
2. It registers permanent `LocationPermissionService`, `SecureStorageService`, `AppTokenProvider`, `NetworkStatusService`, and `ApiClient`. Network initialization starts without blocking `runApp`.
3. `MyApp` builds `GetMaterialApp` with `AppTheme.light`, `InitialBinding`, `AppRoutes.pages`, and `NetworkStatusBanner`.
4. `SplashScreen` attempts location discovery through `SplashController`, with a three-second timeout and fallback coordinates. It restores the dashboard only when the login flag, nonempty secure token, and a valid saved role are all present. Otherwise it opens onboarding or role selection according to the welcome flag.
5. Login/OTP/registration eventually open `/dashboard`. `DashboardScreen` hosts Home, Notifications, User saved addresses or Driver order history, the side menu, and a QR scanner entry point.

Bindings normally register data source → repository → use case → controller with `Get.lazyPut`; many lower-level registrations use `fenix: true`. `/dashboard` composes bindings for dashboard, home, orders, QR, address, common, notifications, and auth. `/profile` also installs `QrBinding(includeQrManagement: false)` because profile address updates use QR use cases. `/get-package` installs both package and subscription bindings.

Named routes are not the only navigation path: scanner and search-result screens are also pushed directly. Check `ShowSearchOnMapBinding` and call sites as well as `AppRoutes` when changing map lifecycle or injection.

## Architecture and data flow

Most API-backed features use this pattern:

```text
Page/widget → GetX controller → use case → domain repository contract
                                             ↓
                                     repository implementation
                                             ↓
                                       remote data source
                                             ↓
                                    ApiClient / backend JSON

JSON → model → Either<Failure, model or DataSnapshot<model>>
     → controller reactive state → Obx/page + loading/error/freshness UI
```

This is a layered, feature-first structure rather than strict dependency isolation: domain contracts use models from `data/models`, and some presentation helpers directly use Google APIs, Hive, or native plugins. Dashboard's data/domain classes are empty scaffolding; notifications also lack implemented API operations.

### Shared network and error handling

- [`ApiClient`](../lib/core/network/api_client.dart) owns the backend Dio instance, JSON requests, multipart uploads, opt-in bearer tokens through `TokenProvider`, timeout overrides, cancellation, structured error metadata, and debug logging with selected sensitive fields redacted.
- [`ApiConstant`](../lib/core/constants/api_constants.dart) defines backend endpoints using `BASE_URL`. Auth, profile, logout, and order-history paths vary by role. Google calls have separate paths/clients.
- GET retries are opt-in (`maxRetries` defaults to zero), capped at two, and limited to transient connectivity/timeouts or HTTP 502/503/504. Mutating HTTP methods do not automatically retry. Some backend mutations use GET, so method alone does not establish retry safety.
- [`FailureMapper`](../lib/core/error/failure_mapper.dart) converts transport/API exceptions into domain failures and identifies transient failures for cache fallback. `ApiResponseMetadata` preserves backend error codes and field errors.
- [`NetworkStatusService`](../lib/core/network/network_status_service.dart) combines interface changes with actual request results; it exposes connecting, online, degraded, and offline states. Slow requests use a four-second threshold. An available interface alone does not establish internet access.
- `NetworkStatusBanner`, `DataFreshnessNotice`, `AppSnackbar`, and common loading/error/empty widgets display these states.

### Persistence and freshness

| Data | Current behavior |
| --- | --- |
| Access token | `SecureStorageService` / `AppTokenProvider`; separate from Hive profile data |
| User, selected role, welcome/login flags | `SStorageUtil` in the app Hive box; selected role has its own key and legacy migration |
| Profile | `ProfileLocalDataSourceImpl` + `ProfileCacheEnvelope`; normalized account and role scope, seven-day maximum age, invalid/future-dated records rejected |
| Profile fetch | `ProfileRepositoryImpl` uses `readThroughCache`: remote first, stale cache fallback on transient failures, no masking of auth failures; successful updates invalidate cache |
| House regions | `HiveHouseAreaStore` and `SStorageUtil` house-cache helpers; 30-minute expiry, bounded memory/disk regions, geographic coverage reuse |
| Search history | `SearchAddressController`, separate Hive box `search_history_box`; not account-scoped |
| QR, saved addresses, orders, packages, wallet, earnings, legal documents | Current repositories fetch remotely and wrap results in `DataSnapshot`; this does not itself provide persistent offline caching |

`DataSnapshot<T>` records origin, fetch time, and staleness. Controllers may retain a prior value as stale after refresh failure and disable mutations against it. `CacheEnvelope` and `CacheStore` provide shared building blocks, but are not evidence that every feature uses them.

`AuthController.logout()` makes a best-effort remote request with a five-second timeout, then attempts each local cleanup independently: account caches, secure tokens, user data, role, and login state. Search history and geographic house caches are outside the account-cache cleanup path.

## Feature index

Paths in the first column are relative to `lib/features/`. API names are relative to `BASE_URL`.

| Feature | Important classes/files | Behavior and connections |
| --- | --- | --- |
| [`auth/`](../lib/features/auth/) | `AuthController`, `AuthRemoteDataSourceImpl`, `LoginResponse`, `OtpResponse`, `SelectRoleController` | Role selection; `/login` or `/driver/login`; OTP/check/resend; User registration; secure session persistence; logout. Rejects absent/conflicting roles and incomplete session responses. |
| [`on_boarding/`](../lib/features/on_boarding/) | `OnboardingScreen` in `on_boarding.dart` | Welcome flow before role selection. |
| [`dashboard/`](../lib/features/dashboard/) | `DashboardScreen`, `DashboardController`, `SplashController` | Role-dependent shell and bottom navigation; controls bottom-nav visibility. Data/domain classes are scaffolding. |
| [`home/`](../lib/features/home/) | `HomeMapScreen`, `HomeController`, `HouseMarkerController`, `GetMapDataUseCase`, `RouteService`, `MapboxNavigationController` | Authenticated `/map`; house labels, destination selection, route overlays, location refresh, navigation, and post-direction actions. |
| [`search/`](../lib/features/search/) | `SearchAddressController`, `SearchAddress`, `GoogleSearchScreen`, `ShowSearchOnMapScreen`, `ShowSearchOnMapBinding` | Debounced concurrent Ramro `/search` and Google Places results; source-aware history, place details, map selection. |
| [`common/`](../lib/features/common/) | `CommonController`, `LocationDetailsResolver`, `GetLocationNameUseCase`, `MenuScreen` | Structured Ramro `/get-locations` lookup, Google fallback, shared menu/location behavior. |
| [`address/`](../lib/features/address/) | `AddressController`, `SavedAddressScreen`, `AddPlaceScreen`, `AddressRepositoryImpl` | Saved-address list/save/delete and missing-place submission; coordinates and labels feed requests. |
| [`qr/`](../lib/features/qr/) | `QrController`, `QrScanController`, `QrParseService`, `QrPermissionService`, `QrShareService`, `MyQRScreen`, `QRScannerPage` | Generate/list/delete QR; scan destination JSON; QR image/PDF/share operations. `QrScanController` uses `ChangeNotifier`. |
| [`profile/`](../lib/features/profile/) | `ProfileController`, `ProfileLocalDataSourceImpl`, `ProfileRepositoryImpl`, `ProfileScreen` | Role-specific profile endpoints, image upload, stale-profile edit guards; selected address triggers Home QR synchronization. |
| [`orders/`](../lib/features/orders/) | `AvailableOrderController`, `OrderHistoryController`, `OrdersController`, `OrderDetailView` | Driver available orders/acceptance/status updates; role-specific history; pickup/destination navigation. Detail requests guard against stale completion and mutations require current data. |
| [`package/`](../lib/features/package/) | `PackageController`, `AvailablePackageScreen`, `GetPacakgeUseCase` | `/package` catalog; subscription binding supplies purchase/subscribe action. |
| [`subscription/`](../lib/features/subscription/) | `SubscriptionController`, `MySubscriptionScreen`, `SubscriptionRemoteDataSourceImpl` | `/my-subscription`, `/subscribe-package`, `/renew-subscription`; missing subscription becomes an empty state, unauthorized responses remain errors. |
| [`wallet/`](../lib/features/wallet/) | `WalletController`, `WalletView`, `UserWallet` | `/wallet` balance display; no payment gateway implementation found. |
| [`earning/`](../lib/features/earning/) | `EarningController`, `EarningDashboardView`, `TodayEarningResponse`, `EarningResponse` | `/driver/today-earnings`, `/driver/earnings`; numeric/string response normalization. |
| [`settings/`](../lib/features/settings/) | `SettingsController`, `SettingsBinding`, `SettingsPage`, legal-document screens | Public `/privacy-policy` and `/terms-and-conditions`; each settings route installs its binding. |
| [`notification/`](../lib/features/notification/) | `NotificationController`, `NotificationScreen`, `MyNotificationResponseModel` | Grouped list/empty-state UI exists. Remote/repository/controller fetch operations are absent; delete is commented out and mark-all only shows a success message. |

### Key cross-feature flows

- **Address discovery:** long-press or lookup → `LocationDetailsResolver` → Ramro structured location; if unavailable, Google reverse geocoding. Each source has an eight-second timeout. Search text uses a separate 500 ms debounce and generation guards so late results do not replace a newer query.
- **Directions and navigation:** selected coordinates → `HomeController` → `RouteService` / `RoutePolylineHelper` → Google polylines and endpoint markers. `MapboxNavigationController` separately starts native turn-by-turn navigation. Its default is simulation; callers must explicitly choose real navigation.
- **QR:** coordinates/label → generation use case → backend → refresh `QrController` catalog. `homeQr` selects the newest Home QR by date/ID. Generation in `generate_qr_dialog.dart` closes the dialog only on success. Scanning parses destination fields and opens a map; QR contents are not the app's authentication session.
- **Profile address:** update profile → generate/check Home QR for the selected coordinates → refresh QR catalog → synchronize an already-active `QrController` → reload profile. This flow includes a bounded workaround for a backend undefined-`$qrcode` error; ordinary QR generation has no blanket retry.
- **Driver delivery:** fetch available orders → accept through `AcceptOrderUseCase` → load detail → status update → refresh detail/history. Server enforcement is needed for acceptance races and one-active-order rules. The current cancellation UI conflicts with the client rule document; see the handoff.

## House-number map subsystem

The active IDE file, [`house_label_icon.dart`](../lib/features/home/presentation/controllers/house_label_icon.dart), is the rasterization helper. It is one part of a shared pipeline used by Home and search-result maps.

| File/class | Responsibility |
| --- | --- |
| [`home_controller.dart`](../lib/features/home/presentation/controllers/home_controller.dart) / `HomeController` | Connects map callbacks, GPS, selected destination, routes, and house-marker state |
| [`house_marker_controller.dart`](../lib/features/home/presentation/controllers/house_marker_controller.dart) / `HouseMarkerController` | Viewport sessions, request debounce, region coverage/cache, candidate ordering, collisions, icon reuse, frame updates, stale-result guards |
| [`house_map_viewport.dart`](../lib/features/home/presentation/controllers/house_map_viewport.dart) | `HouseMapViewport` abstraction, `GoogleHouseMapViewport` native projection, Android pixel normalization, `HouseLabelCollisionGrid` |
| [`house_label_transitions.dart`](../lib/features/home/presentation/controllers/house_label_transitions.dart) / `HouseLabelTransitions` | Per-marker reversible fades and continuous zoom opacity |
| [`house_label_icon.dart`](../lib/features/home/presentation/controllers/house_label_icon.dart) / `HouseLabelIconFactory` | Measures/rasterizes 12 px outlined text; blue-grey normal/green selected; transparent background; disposes painters/images/pictures |
| [`house_area_store.dart`](../lib/features/home/data/datasources/house_area_store.dart) | `StoredHouseArea`, `HouseAreaStore`, `HiveHouseAreaStore` persistence adapter |
| [`map_data_response.dart`](../lib/features/home/data/models/map_data_response.dart) | `MapDataResponse`, `AddressData`, numeric normalization, valid marker identity, partial-response metadata |
| [`home_remote_data_source.dart`](../lib/features/home/data/datasources/home_remote_data_source.dart) | Authenticated GET `/map`; uses `compute` for parsing responses with at least 1,000 rows |
| [`house_number_notice.dart`](../lib/features/home/presentation/widgets/house_number_notice.dart) | Nonblocking loading-issue/retry notice |

Flow: camera callbacks → viewport/overlay bounds → covered-region lookup or debounced `/map` request → valid visible candidates → priority/collision layout → bitmap creation/reuse → `HouseLabelTransitions` → reactive native markers.

- Prefetch begins at display zoom 18; backend detail zoom remains 20. Reveal opacity spans zoom 19.2–20.0 with 200 ms reversible transitions.
- Layout considers at most 480 candidates and accepts at most 160 labels. Selected identity takes priority, followed by retained labels and new candidates. App controls and destination pins reserve screen space.
- Requests debounce 250 ms after idle. Camera/session/data/selection revisions prevent late network or bitmap work from committing to an obsolete display.
- Memory limits are 30 regions / 20,000 records and 600 icon variants; disk limits are 64 regions / 50,000 records. Geographic entries expire after 30 minutes; an individual response above 20,000 records is not persisted as a truncated complete region.
- Coverage uses snapped centers and buffered radius requests with `area_v3_detail20` keys. Explicitly incomplete responses are not cached as complete coverage; silent backend truncation remains undetectable.
- `AddressData` requires an ID, nonblank house number, finite/in-range coordinates, and rejects the `(0, 0)` pair for map identity. Current `mapLabel` joins house number then sub-zone; one test expects the reverse.
- Search/QR selection uses the supplied address ID and a separate destination pin, avoiding nearest-house substitution. Both screens report usable map bounds/obstacles.

The detailed [implementation note](house-number-rendering-implementation.md) and [earlier review](house-number-map-review.md) explain the design history. Their historical test claims do not replace the current baseline in the handoff. Native Google road/POI labels are outside this collision system.

## UI conventions and native configuration

[`lib/core/design_system/design_system.dart`](../lib/core/design_system/design_system.dart) exports the shared theme, semantic/brand extensions, spacing, sizes, radii, styles, and assets. `AppButton` lives in `core/widgets/custom_button.dart`. Older constants/resource asset catalogs and some duplicate dashboard/home widgets remain; trace actual imports before consolidating them.

| Configuration | Source / consumer |
| --- | --- |
| `BASE_URL` | `.env` → `ApiClient` / `ApiConstant` |
| `GOOGLE_MAP_API_KEY` | `.env` → Dart Google services and Android manifest placeholder |
| `MAPBOX_KEY` | Read by `AppConstant.MAP_KEY`; verify actual use before changing it |
| `MAPBOX_DOWNLOADS_TOKEN` | Android settings/plugin Maven download authentication; app Gradle currently also assigns this value to the runtime `mapbox_access_token` resource |
| Android signing | Local `android/key.properties` loaded by `android/app/build.gradle.kts`; release signing properties are accessed while configuring the project |
| iOS setup | `ios/Podfile`, `Runner/Info.plist`, `Runner/AppDelegate.swift`; requires macOS/Xcode and native map/location configuration review |

`.env` is ignored by Git but declared as a Flutter asset, so supplied values are bundled into the app. Do not put private download credentials into a shipped asset; the current Mapbox download/runtime token wiring needs review (see handoff). This document intentionally contains no credential values.

Android uses `com.gps.ramro_postal_service`. The vendored navigation plugin selects Mapbox Navigation v2 NDK 27 artifacts (`2.22.2`) and uses `ContextCompat.RECEIVER_NOT_EXPORTED` for activity receivers. Preserve these patches when investigating Android 14 / 16 KB page-size compatibility; this inspection did not build or certify an APK.

## Validation entry points

Run commands from the project root with the configured SDK. Resolve dependencies with `flutter pub get` when needed; `--no-pub` assumes an existing valid package configuration.

```sh
flutter --version
flutter test --no-pub
flutter analyze --no-pub
```

| Change area | Existing tests |
| --- | --- |
| Authentication/session | `auth_flow_integration_test.dart`, `auth_controller_logout_test.dart`, `login_response_test.dart`, `otp_response_test.dart`, `user_model_test.dart` |
| API/connectivity/cache | `api_client_test.dart`, `network_status_service_test.dart`, `read_through_cache_test.dart`, `account_cache_scope_test.dart` |
| Profile | `profile_cache_envelope_test.dart`, `profile_repository_cache_test.dart`, `profile_update_response_test.dart` |
| House maps | `house_marker_controller_test.dart`, `house_label_transitions_test.dart`, `house_area_store_test.dart`, `map_data_response_test.dart` |
| Address/search | `address_split_test.dart`, `location_details_resolver_test.dart`, `search_address_test.dart` |
| QR | `qr_controller_test.dart`, `generate_qr_dialog_test.dart` |
| Orders/earnings/subscription | `available_order_response_test.dart`, `order_history_response_test.dart`, `earning_response_test.dart`, `subscription_remote_data_source_test.dart`, `available_package_subscribe_test.dart` |
| UI/routing | `app_button_test.dart`, `settings_routes_test.dart`, `widget_test.dart` (network banner) |

All names above are under `test/`. `auth_flow_integration_test.dart` is a Flutter widget test with mocked APIs/platform services, not a live backend/device integration suite. Use the [manual testing guide](client-manual-testing-guide.md) for device acceptance, while accounting for implementation/documentation discrepancies recorded in [HANDOFF.md](HANDOFF.md).

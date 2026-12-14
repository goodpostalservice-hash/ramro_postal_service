# Working in this repository

## Explore

- Read [docs/PROJECT_MAP.md](docs/PROJECT_MAP.md) for architecture and [docs/HANDOFF.md](docs/HANDOFF.md) for the current baseline, failures, and next steps.
- Start with `git status --short` and inspect both staged and unstaged diffs. Preserve existing work; do not reset, stage, or reformat unrelated files.
- Use `rg` to trace the relevant route, binding, controller, use case, repository, data source, and tests. Existing product documents can lag behind implementation.

## Modify

- Follow the existing feature structure under `lib/features/`. Keep backend calls in data sources, failure mapping in repositories, and UI state in controllers. Register dependencies through the relevant GetX binding and routes through `AppRoutes`.
- Reuse `lib/core/design_system/` and shared widgets. Avoid adding another theme, asset catalog, or networking layer.
- Preserve User/Driver separation, token storage in `SecureStorageService`, account-scoped profile caching, and stale-data guards. Do not automatically retry mutations, including endpoints that mutate through GET.
- For map changes, preserve stable address IDs, request/session revision guards, bounded caches, viewport collision checks, and disposal of timers, tickers, and raster resources. Check both Home and search-result maps.
- Never copy `.env`, signing credentials, or access-token values into code, logs, documentation, or commits. Document configuration names only.
- Keep the local `third_party/flutter_mapbox_navigation_plus` dependency and its compatibility patches unless the task explicitly changes navigation dependencies. Do not hand-edit generated `*.g.dart` files; regenerate intentionally after model changes.
- Preserve existing spellings in imported paths (for example `naviagtion_controller.dart` and `getSavedAddress_usecase.dart`) unless performing a deliberate rename across all references.

## Validate and hand off

- Use the project's configured Flutter SDK; check `flutter --version` and the local `android/local.properties` SDK path. The inspected baseline uses Flutter 3.35.0 / Dart 3.9.0; `pubspec.yaml` requires Dart `^3.9.0`.
- Run `flutter pub get` when dependencies need resolving. With dependencies already resolved, use `flutter test --no-pub` and `flutter analyze --no-pub`; start with relevant test files for focused changes.
- Format only Dart files you changed with `dart format <paths>`. Add regression coverage for behavioral fixes; documentation-only changes need path/link and whitespace checks, not new tests.
- Native maps, navigation, permissions, camera, and sharing need device checks when affected. Unit/widget tests do not establish device performance or release-build readiness.
- Run `git diff --check` for changed tracked files and inspect new files separately. Report exact checks, existing failures, and checks not run. Do not claim a clean baseline when the handoff records failures.
- Update `docs/HANDOFF.md` with completed work, remaining issues, validation, and next steps; update `docs/PROJECT_MAP.md` when architecture or feature locations change.

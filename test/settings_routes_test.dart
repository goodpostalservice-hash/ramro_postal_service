import 'package:flutter_test/flutter_test.dart';
import 'package:ramro_postal_service/features/settings/presentation/bindings/settings_binding.dart';
import 'package:ramro_postal_service/routes/app_routes.dart';

void main() {
  test('every settings screen route installs SettingsBinding', () {
    for (final routeName in [
      AppRoutes.settings,
      AppRoutes.privacyPolicy,
      AppRoutes.termsAndConditions,
    ]) {
      final route = AppRoutes.pages.singleWhere(
        (candidate) => candidate.name == routeName,
      );

      expect(
        route.binding,
        isA<SettingsBinding>(),
        reason: '$routeName requires SettingsController',
      );
    }
  });
}

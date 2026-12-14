import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:ramro_postal_service/core/network/network_status_service.dart';
import 'package:ramro_postal_service/core/widgets/network_status_banner.dart';

void main() {
  tearDown(Get.reset);

  testWidgets('renders its child when the network service is not registered', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: NetworkStatusBanner(child: Text('Content'))),
    );

    expect(find.text('Content'), findsOneWidget);
    expect(find.text('No internet connection'), findsNothing);
  });

  testWidgets('keeps checks hidden and only reports actionable status', (
    tester,
  ) async {
    final service = NetworkStatusService();
    await tester.pumpWidget(
      MaterialApp(
        home: NetworkStatusBanner(
          service: service,
          child: const Text('Content'),
        ),
      ),
    );

    expect(find.text('Content'), findsOneWidget);
    expect(find.text('No internet connection'), findsNothing);

    service.status.value = AppNetworkStatus.offline;
    await tester.pump();

    expect(find.text('No internet connection'), findsOneWidget);
  });
}

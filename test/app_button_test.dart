import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ramro_postal_service/core/widgets/custom_button.dart';

void main() {
  testWidgets('fills the maximum available width', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 280,
            child: AppButton(label: 'Continue', onPressed: () {}),
          ),
        ),
      ),
    );

    expect(tester.getSize(find.byType(ElevatedButton)).width, 280);
  });

  testWidgets('keeps its normal size while showing a loading spinner', (
    tester,
  ) async {
    Widget buildButton({required bool isLoading}) {
      return MaterialApp(
        home: Scaffold(
          body: Center(
            child: AppButton(
              label: 'Share',
              icon: const Icon(Icons.ios_share_rounded, size: 18),
              isLoading: isLoading,
              onPressed: () {},
            ),
          ),
        ),
      );
    }

    await tester.pumpWidget(buildButton(isLoading: false));
    final normalSize = tester.getSize(find.byType(ElevatedButton));

    await tester.pumpWidget(buildButton(isLoading: true));
    await tester.pump();
    final loadingSize = tester.getSize(find.byType(ElevatedButton));

    expect(loadingSize, normalSize);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });
}

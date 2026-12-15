import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remoteward_feedback/ui/widgets/primary_button.dart';
import 'package:remoteward_feedback/ui/widgets/step_progress.dart';

void main() {
  testWidgets('primary button shows a spinner and ignores taps while loading', (WidgetTester tester) async {
    int taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PrimaryButton(label: 'Submit feedback', loading: true, onPressed: () => taps++),
        ),
      ),
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(find.byType(ElevatedButton), warnIfMissed: false);
    await tester.pump();
    expect(taps, 0);
  });

  testWidgets('step progress names the current step', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: StepProgress(index: 1))),
    );
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Step 2 of 3'), findsOneWidget);
  });

}

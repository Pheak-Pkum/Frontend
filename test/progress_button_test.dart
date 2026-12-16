import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/features/progress/presentation/widgets/progress_button.dart';

Widget _host(Widget button, {double textScale = 1}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
    child: Scaffold(
      body: Center(child: SizedBox(width: 300, child: button)),
    ),
  ),
);

/// True when the label was laid out in a box shorter than its text, which is
/// what makes Flutter cut the bottom off the letters.
bool _labelIsSqueezed(WidgetTester tester, String label) {
  final paragraph = tester.renderObject<RenderParagraph>(find.text(label));
  final natural = paragraph.getMaxIntrinsicHeight(paragraph.size.width);
  return paragraph.size.height < natural - 0.5;
}

void main() {
  testWidgets('shows its label and icon and reacts to taps', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _host(
        ProgressButton(
          label: 'Next Level',
          icon: Icons.arrow_forward_rounded,
          onPressed: () => taps++,
        ),
      ),
    );

    expect(find.text('Next Level'), findsOneWidget);
    expect(find.byIcon(Icons.arrow_forward_rounded), findsOneWidget);

    await tester.tap(find.text('Next Level'));
    expect(taps, 1);
  });

  testWidgets('is disabled without a handler', (tester) async {
    await tester.pumpWidget(
      _host(const ProgressButton(label: 'Sign in', onPressed: null)),
    );

    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).enabled,
      false,
    );
  });

  testWidgets('never clips its label, even with large text', (tester) async {
    for (final scale in [1.0, 1.5, 2.5]) {
      await tester.pumpWidget(
        _host(
          ProgressButton(label: 'Sign in', onPressed: () {}),
          textScale: scale,
        ),
      );

      expect(
        _labelIsSqueezed(tester, 'Sign in'),
        isFalse,
        reason: 'label clipped at text scale $scale',
      );
    }
  });
}

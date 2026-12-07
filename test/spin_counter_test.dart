import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final/core/widgets/spin_counter.dart';

Widget _counter(double value) => MaterialApp(
      home: Center(
        child: SpinCounter(value: value, format: (v) => '${v.round()}'),
      ),
    );

void main() {
  testWidgets('cuenta del valor anterior al nuevo mientras gira',
      (tester) async {
    await tester.pumpWidget(_counter(10));
    expect(find.text('10'), findsOneWidget);

    await tester.pumpWidget(_counter(20));
    await tester.pump(const Duration(milliseconds: 350));
    final middle = int.parse(
      tester.widget<Text>(find.byType(Text)).data!,
    );
    expect(middle, inInclusiveRange(11, 19));
    expect(find.byType(Transform), findsWidgets);

    await tester.pumpAndSettle();
    expect(find.text('20'), findsOneWidget);
  });
}

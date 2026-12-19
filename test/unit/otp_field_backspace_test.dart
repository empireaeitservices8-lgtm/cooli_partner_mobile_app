import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cooli_partner/core/widgets/cooli_text_fields.dart';

void main() {
  testWidgets(
    'OtpField has 4 boxes and Backspace clears non-empty box & moves focus back from empty or filled boxes',
    (tester) async {
      String latestOtp = '';
      String completedOtp = '';

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OtpField(
              length: 4,
              onChanged: (val) => latestOtp = val,
              onCompleted: (val) => completedOtp = val,
            ),
          ),
        ),
      );

      final fields = find.byType(TextField);
      expect(fields, findsNWidgets(4));

      bool hasFocus(int index) {
        return tester.widget<TextField>(fields.at(index)).focusNode?.hasFocus ??
            false;
      }

      String textAt(int index) {
        return tester.widget<TextField>(fields.at(index)).controller?.text ?? '';
      }

      await tester.enterText(fields.at(0), '1');
      await tester.pumpAndSettle();
      expect(hasFocus(1), isTrue);

      await tester.enterText(fields.at(1), '2');
      await tester.pumpAndSettle();
      expect(hasFocus(2), isTrue);

      await tester.enterText(fields.at(2), '3');
      await tester.pumpAndSettle();
      expect(latestOtp, '123');
      expect(completedOtp, isEmpty);
      expect(hasFocus(3), isTrue);
      expect(textAt(3), isEmpty);

      // Focus is on empty box 3: Backspace moves focus back to box 2
      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      await tester.pumpAndSettle();
      expect(hasFocus(2), isTrue);
      expect(textAt(2), '3');
      expect(
        tester.widget<TextField>(fields.at(2)).controller?.selection.baseOffset,
        1,
      );

      // Focus is on filled box 2: Backspace clears box 2 and moves focus back to box 1
      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      await tester.pumpAndSettle();
      expect(textAt(2), isEmpty);
      expect(hasFocus(1), isTrue);
      expect(latestOtp, '12');

      // Backspace again clears box 1 and moves focus back to box 0
      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      await tester.pumpAndSettle();
      expect(textAt(1), isEmpty);
      expect(hasFocus(0), isTrue);
      expect(latestOtp, '1');

      // Backspace on box 0 clears box 0 and stays on box 0
      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      await tester.pumpAndSettle();
      expect(textAt(0), isEmpty);
      expect(hasFocus(0), isTrue);
      expect(latestOtp, isEmpty);
    },
  );
}

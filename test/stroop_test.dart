import 'package:cognition_package/cognition_package.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:research_package/research_package.dart';

const _names = ['BLUE', 'GREEN', 'RED', 'YELLOW'];
const _inks = [Colors.blue, Colors.green, Colors.red, Colors.yellow];

/// The word on screen - the only text in font size 45.
Text _word(WidgetTester tester) => tester
    .widgetList<Text>(find.byType(Text))
    .singleWhere((t) => t.style?.fontSize == 45);

/// The name of the ink color of the word on screen.
String _ink(WidgetTester tester) =>
    _names[_inks.indexOf(_word(tester).style!.color! as MaterialColor)];

Finder _button(String name) => find.widgetWithText(MaterialButton, name);

RPUIStroopEffectActivityBodyState _state(WidgetTester tester) =>
    tester.state(find.byType(RPUIStroopEffectActivityBody));

/// Starts a Stroop test without instructions; returns the reported results.
Future<List<dynamic>> _start(
  WidgetTester tester,
  RPStroopEffectActivity activity,
) async {
  final results = <dynamic>[];
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: RPUIStroopEffectActivityBody(
          activity,
          RPActivityEventLogger(RPActivityResult(identifier: 'stroop')),
          results.add,
        ),
      ),
    ),
  );
  return results;
}

RPStroopEffectActivity _activity({bool waitForAnswer = false}) =>
    RPStroopEffectActivity(
      identifier: 'stroop',
      includeInstructions: false,
      waitForAnswer: waitForAnswer,
    );

void main() {
  test('waitForAnswer is off by default, and is serialized', () {
    CognitionPackage.ensureInitialized();
    final stroop = RPStroopEffectActivity(identifier: 'stroop');
    expect(stroop.waitForAnswer, isFalse);
    expect(stroop.displayTime, 1000);

    final json = stroop.toJson();
    expect(json['waitForAnswer'], isFalse);
    json.remove('waitForAnswer'); // as in protocols made before the option
    expect(RPStroopEffectActivity.fromJson(json).waitForAnswer, isFalse);
    json['waitForAnswer'] = true;
    expect(RPStroopEffectActivity.fromJson(json).waitForAnswer, isTrue);
  });

  testWidgets('by default, words keep their pace whether answered or not', (
    tester,
  ) async {
    final activity = _activity();
    await _start(tester, activity);

    expect(_word(tester).data, '----');
    await tester.pump(Duration(milliseconds: activity.delayTime));
    final word = _word(tester).data;
    expect(word, isIn(_names));

    // An answer does not cut the word short.
    await tester.tap(_button(_ink(tester)));
    await tester.pump(const Duration(milliseconds: 300));
    expect(_word(tester).data, word);
    expect(_state(tester).correctTaps, 1);

    await tester.pump(Duration(milliseconds: activity.displayTime - 300));
    expect(_word(tester).data, '----');
    await tester.pump(Duration(milliseconds: activity.delayTime));
    expect(_word(tester).data, isIn(_names));

    // An unanswered word is a mistake, and the next one follows anyway.
    await tester.pump(Duration(milliseconds: activity.displayTime));
    expect(_word(tester).data, '----');
    expect(_state(tester).mistakes, 1);
    await tester.pump(Duration(milliseconds: activity.delayTime));
    expect(_word(tester).data, isIn(_names));

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a word can only be answered once', (tester) async {
    final activity = _activity();
    await _start(tester, activity);
    await tester.pump(Duration(milliseconds: activity.delayTime));

    final button = _button(_ink(tester));
    for (var i = 0; i < 3; i++) {
      await tester.tap(button);
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(_state(tester).correctTaps, 1);
    expect(_state(tester).mistakes, 0);
    expect(_state(tester).totalWords, 1);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('waitForAnswer: a word disappears, then the test waits', (
    tester,
  ) async {
    final activity = _activity(waitForAnswer: true);
    await _start(tester, activity);
    await tester.pump(Duration(milliseconds: activity.delayTime));
    final ink = _ink(tester);

    // The word disappears after displayTime, as usual ...
    await tester.pump(Duration(milliseconds: activity.displayTime));
    expect(_word(tester).data, '----');

    // ... but no next word, and no mistake, until it is answered.
    await tester.pump(const Duration(seconds: 20));
    expect(_word(tester).data, '----');
    expect(_state(tester).mistakes, 0);
    expect(_state(tester).totalWords, 0);

    await tester.tap(_button(ink));
    await tester.pump();
    expect(_state(tester).correctTaps, 1, reason: 'scored on the hidden word');
    expect(_state(tester).mistakes, 0);

    await tester.pump(Duration(milliseconds: activity.delayTime - 1));
    expect(_word(tester).data, '----');
    await tester.pump(const Duration(milliseconds: 1));
    expect(_word(tester).data, isIn(_names), reason: 'next word after delay');

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('waitForAnswer: a word answered in time keeps the pace', (
    tester,
  ) async {
    final activity = _activity(waitForAnswer: true);
    await _start(tester, activity);
    await tester.pump(Duration(milliseconds: activity.delayTime));
    final word = _word(tester).data;

    await tester.tap(_button(_ink(tester)));
    await tester.pump(const Duration(milliseconds: 300));
    expect(_word(tester).data, word);

    await tester.pump(Duration(milliseconds: activity.displayTime - 300));
    expect(_word(tester).data, '----');
    await tester.pump(Duration(milliseconds: activity.delayTime));
    expect(_word(tester).data, isIn(_names));
    expect(_state(tester).correctTaps, 1);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('no more words once the time is up, even without results', (
    tester,
  ) async {
    final activity = RPStroopEffectActivity(
      identifier: 'stroop',
      includeInstructions: false,
      includeResults: false,
      lengthOfTest: 10,
    );
    final results = await _start(tester, activity);

    await tester.pump(const Duration(seconds: 10));
    expect(results, [
      {
        'mistakes': _state(tester).mistakes,
        'correct taps': _state(tester).correctTaps,
      },
    ]);
    expect(_state(tester).activityStatus, ActivityStatus.Result);
    expect(find.byType(MaterialButton), findsNothing);

    final mistakes = _state(tester).mistakes;
    await tester.pump(const Duration(seconds: 10));
    expect(_state(tester).mistakes, mistakes);
  });

  for (final wait in [false, true]) {
    testWidgets('leaving half way leaves no timer (waitForAnswer: $wait)', (
      tester,
    ) async {
      await _start(tester, _activity(waitForAnswer: wait));
      // Leave during the pause before a word. flutter_test fails the test if
      // a timer is still pending after the widget is gone.
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpWidget(const SizedBox());
    });
  }
}

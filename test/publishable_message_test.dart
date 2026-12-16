import 'dart:convert';

import 'package:ntfy_dart/ntfy_dart.dart';
import 'package:test/test.dart';

void main() {
  test('serializes delay without Equatable properties', () {
    final message = PublishableMessage(
      topic: 'lume',
      delay: DateTime.fromMillisecondsSinceEpoch(1700000000000),
    );

    final json = jsonDecode(jsonEncode(message.toJson()));

    expect(json, {
      'topic': 'lume',
      'delay': '1700000000',
    });
  });
}

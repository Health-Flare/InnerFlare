import 'dart:io';

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inner_flare/core/theme/app_theme.dart';

/// The iOS app switcher cover (ios/Runner/SceneDelegate.swift) also sits
/// behind every Face ID and passcode sheet, so it has to match the lock
/// screen or each unlock flashes a different colour. Swift can't read the
/// Dart theme, so this fails when a rebrand changes one and not the other.
void main() {
  test('the iOS privacy cover uses the lock screen gradient colours', () {
    final swift = File('ios/Runner/SceneDelegate.swift').readAsStringSync();
    final colours =
        RegExp(
          r'red: 0x(\w\w) / 255\.0, green: 0x(\w\w) / 255\.0, '
          r'blue: 0x(\w\w) / 255\.0',
        ).allMatches(swift).map((m) {
          return Color(int.parse('FF${m[1]}${m[2]}${m[3]}', radix: 16));
        }).toList();

    expect(colours, [AppColors.ink, AppColors.inkDeep]);
  });
}

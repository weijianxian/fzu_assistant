import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fzu_assistant/constants/sp_keys.dart';
import 'package:fzu_assistant/service/desktop_window.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:window_manager/window_manager.dart';

import '../fixtures/windows_background.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('window_control');
  const primary = Rect.fromLTWH(0, 0, 1920, 1040);
  const secondary = Rect.fromLTWH(-1600, 0, 1600, 900);

  late FakeBackgroundWindow native;
  late DesktopWindow window;

  Future<Map<String, dynamic>> savedPlacement() async {
    final prefs = await SharedPreferences.getInstance();
    return jsonDecode(prefs.getString(SpKeys.windowsWindowPlacement)!)
        as Map<String, dynamic>;
  }

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    native = FakeBackgroundWindow();
    window = DesktopWindow.forTesting(
      native,
      workAreas: () => [primary, secondary],
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (_) async => null);
  });

  tearDown(() {
    window.dispose();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test(
    'moving and resizing persist normal bounds before immediate exit',
    () async {
      await window.restorePlacement();
      native.moveTo(const Rect.fromLTWH(-1500, 80, 1280, 720));
      native.resizeTo(const Rect.fromLTWH(-1500, 80, 1024, 650));
      await window.exitApplication();
      expect(await savedPlacement(), {
        'x': -1500.0,
        'y': 80.0,
        'width': 1024.0,
        'height': 650.0,
        'maximized': false,
      });

      window.dispose();
      native = FakeBackgroundWindow();
      window = DesktopWindow.forTesting(
        native,
        workAreas: () => [primary, secondary],
      );
      await window.restorePlacement();
      expect(native.bounds.toRect(), const Rect.fromLTWH(-1500, 80, 1024, 650));
      expect(native.calls, ['bounds']);
    },
  );

  test('maximization preserves last normal bounds for next launch', () async {
    await window.restorePlacement();
    native.moveTo(const Rect.fromLTWH(120, 100, 1100, 700));
    native.maximize();
    native.bounds = primary.toNative();
    await window.exitApplication();
    expect(await savedPlacement(), {
      'x': 120.0,
      'y': 100.0,
      'width': 1100.0,
      'height': 700.0,
      'maximized': true,
    });

    window.dispose();
    native = FakeBackgroundWindow();
    window = DesktopWindow.forTesting(native, workAreas: () => [primary]);
    await window.restorePlacement();
    expect(native.calls, ['bounds', 'maximize']);
    expect(window.isMaximized, isTrue);
  });

  test(
    'hidden or minimized window does not replace its normal geometry',
    () async {
      await window.restorePlacement();
      native.moveTo(const Rect.fromLTWH(70, 90, 900, 600));
      await window.hide();
      native.bounds = const Rect.fromLTWH(-32000, -32000, 160, 32).toNative();
      native.isMinimized = true;
      await window.exitApplication();
      expect(await savedPlacement(), {
        'x': 70.0,
        'y': 90.0,
        'width': 900.0,
        'height': 600.0,
        'maximized': false,
      });
    },
  );

  test('removed monitor recenters the saved window on the primary', () async {
    SharedPreferences.setMockInitialValues({
      SpKeys.windowsWindowPlacement: jsonEncode({
        'x': -1500,
        'y': 80,
        'width': 1200,
        'height': 700,
        'maximized': false,
      }),
    });
    window.dispose();
    native = FakeBackgroundWindow();
    window = DesktopWindow.forTesting(native, workAreas: () => [primary]);
    await window.restorePlacement();
    expect(native.bounds.toRect(), const Rect.fromLTWH(360, 170, 1200, 700));
  });

  test(
    'smaller screen fits saved size and clamps position into work area',
    () async {
      SharedPreferences.setMockInitialValues({
        SpKeys.windowsWindowPlacement: jsonEncode({
          'x': 900,
          'y': 700,
          'width': 1280,
          'height': 720,
          'maximized': false,
        }),
      });
      window.dispose();
      native = FakeBackgroundWindow();
      window = DesktopWindow.forTesting(
        native,
        workAreas: () => [const Rect.fromLTWH(0, 0, 1024, 740)],
      );
      await window.restorePlacement();
      expect(native.bounds.toRect(), const Rect.fromLTWH(0, 20, 1024, 720));
    },
  );

  test(
    'damaged placement and unavailable displays keep native defaults',
    () async {
      for (final value in [
        '{bad',
        jsonEncode({
          'x': 0,
          'y': 0,
          'width': -1,
          'height': 720,
          'maximized': false,
        }),
      ]) {
        SharedPreferences.setMockInitialValues({
          SpKeys.windowsWindowPlacement: value,
        });
        window.dispose();
        native = FakeBackgroundWindow();
        window = DesktopWindow.forTesting(native, workAreas: () => [primary]);
        await window.restorePlacement();
        expect(native.calls, isEmpty);
      }
      SharedPreferences.setMockInitialValues({
        SpKeys.windowsWindowPlacement: jsonEncode({
          'x': -1500,
          'y': 80,
          'width': 1200,
          'height': 700,
          'maximized': true,
        }),
      });
      window.dispose();
      native = FakeBackgroundWindow();
      window = DesktopWindow.forTesting(native, workAreas: () => []);
      await window.restorePlacement();
      expect(native.calls, isEmpty);
    },
  );
}

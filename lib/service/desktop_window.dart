import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:fzu_assistant/constants/sp_keys.dart';
import 'package:nativeapi/nativeapi.dart' as native;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:window_manager/window_manager.dart';

/// Windows 窗口状态与原生操作；其他平台保持原有窗口行为。
class DesktopWindow extends ChangeNotifier {
  DesktopWindow._();

  @visibleForTesting
  DesktopWindow.forTesting(Window window, {List<Rect> Function()? workAreas}) {
    _workAreas = workAreas;
    _attach(window);
  }

  static final instance = DesktopWindow._();
  static bool get isWindows =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.windows;

  static const _windowControl = MethodChannel('window_control');
  Window? _window;
  ListenerId? _listenerId;
  List<Rect> Function()? _workAreas;
  Timer? _placementTimer;
  Future<void> _placementWrites = Future.value();
  Rect? _normalBounds;
  bool _placementReady = false;
  bool _lastMaximized = false;
  bool _isFocused = true;
  bool _isMaximized = false;
  bool _isFullScreen = false;

  /// 后台服务接管普通关闭；明确退出始终直接调用 [exitApplication]。
  Future<void> Function()? onCloseRequested;

  bool get isFocused => _isFocused;
  bool get isMaximized => _isMaximized;
  bool get isFullScreen => _isFullScreen;
  Window get nativeWindow => _window!;

  Future<void> initialize() async {
    if (!isWindows || _window != null) return;
    final window = WindowManager.instance.getCurrent();
    if (window == null) throw StateError('Windows window is unavailable');
    _attach(window);
    window.minimumSize = const Size(480, 360).toNative();
    window.titleBarStyle = TitleBarStyle.hidden;
    window.isWindowControlButtonsVisible = false;
    _workAreas = _displayWorkAreas;
    await restorePlacement();
  }

  static List<Rect> _displayWorkAreas() {
    final displays = native.DisplayManager.instance.getAll();
    try {
      displays.sort((a, b) => (b.isPrimary ? 1 : 0) - (a.isPrimary ? 1 : 0));
      return [for (final display in displays) display.workArea.toRect()];
    } finally {
      for (final display in displays) {
        display.dispose();
      }
    }
  }

  /// 在首次显示前恢复；测试也通过同一入口验证屏幕和偏好变化。
  @visibleForTesting
  Future<void> restorePlacement() async {
    if (_placementReady) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = _WindowPlacement.decode(
        prefs.getString(SpKeys.windowsWindowPlacement),
      );
      final areas = _workAreas?.call() ?? const <Rect>[];
      final bounds = saved?.visibleBounds(areas);
      if (bounds != null) {
        nativeWindow.bounds = bounds.toNative();
        if (saved!.maximized) nativeWindow.maximize();
      }
      _normalBounds = bounds ?? nativeWindow.bounds.toRect();
      _lastMaximized = nativeWindow.isMaximized;
    } catch (error) {
      debugPrint('Could not restore Windows window placement: $error');
      try {
        _normalBounds = nativeWindow.bounds.toRect();
      } catch (_) {
        // A bad native geometry must not stop the app from opening.
      }
    } finally {
      _placementReady = true;
      _refreshState();
    }
  }

  void _attach(Window window) {
    _window = window;
    _listenerId = window.addListener(_onWindowEvent);
    _refreshState();
  }

  void _refreshState() {
    _isFocused = nativeWindow.isFocused;
    _isMaximized = nativeWindow.isMaximized;
    _isFullScreen = nativeWindow.isFullScreen;
    notifyListeners();
  }

  Future<void> show() async {
    if (nativeWindow.isMinimized) nativeWindow.restore();
    nativeWindow.show();
    nativeWindow.focus();
  }

  Future<void> hide() async {
    await _flushPlacement();
    nativeWindow.hide();
    if (nativeWindow.isVisible) {
      throw StateError('Windows window could not be hidden');
    }
  }

  /// 直接复用 WebView2 的进程退出修复，跳过普通关闭到托盘逻辑。
  Future<void> exitApplication() => _placementReady
      ? _flushPlacement().then(
          (_) => _windowControl.invokeMethod<void>('closeWindow'),
        )
      : _windowControl.invokeMethod<void>('closeWindow');

  void toggleMaximize() {
    if (nativeWindow.isMaximized) {
      nativeWindow.unmaximize();
    } else {
      nativeWindow.maximize();
    }
  }

  void _onWindowEvent(WindowEvent event) {
    switch (event) {
      case WindowCloseRequestedEvent():
        // 所有关闭入口（按钮、Alt+F4、系统菜单）共用 WebView2 关窗修复。
        event.request.cancel();
        unawaited(_requestClose());
      case WindowMovedEvent() || WindowResizedEvent():
        _schedulePlacementSave();
      case WindowFocusedEvent() ||
          WindowBlurredEvent() ||
          WindowMaximizedEvent() ||
          WindowRestoredEvent() ||
          WindowEnteredFullScreenEvent() ||
          WindowExitedFullScreenEvent():
        _refreshState();
        if (event is WindowMaximizedEvent ||
            event is WindowRestoredEvent ||
            event is WindowExitedFullScreenEvent) {
          _schedulePlacementSave();
        }
      default:
        break;
    }
  }

  void _schedulePlacementSave() {
    if (!_placementReady) return;
    _capturePlacement();
    _placementTimer?.cancel();
    _placementTimer = Timer(
      const Duration(milliseconds: 300),
      () => unawaited(_savePlacement()),
    );
  }

  void _capturePlacement() {
    final window = nativeWindow;
    if (!window.isMinimized && !window.isFullScreen) {
      _lastMaximized = window.isMaximized;
      if (!window.isMaximized && window.isVisible) {
        final bounds = window.bounds.toRect();
        if (_WindowPlacement.validBounds(bounds)) _normalBounds = bounds;
      }
    }
  }

  Future<void> _flushPlacement() {
    _placementTimer?.cancel();
    _placementTimer = null;
    if (!_placementReady) return _placementWrites;
    _capturePlacement();
    return _savePlacement();
  }

  Future<void> _savePlacement() {
    final window = nativeWindow;
    final bounds = _normalBounds;
    if (bounds == null || !_WindowPlacement.validBounds(bounds)) {
      return _placementWrites;
    }
    final maximized = window.isMinimized ? _lastMaximized : window.isMaximized;
    final value = _WindowPlacement(bounds, maximized).encode();
    _placementWrites = _placementWrites.then((_) async {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(SpKeys.windowsWindowPlacement, value);
      } catch (error) {
        debugPrint('Could not save Windows window placement: $error');
      }
    });
    return _placementWrites;
  }

  Future<void> _requestClose() async {
    try {
      await (onCloseRequested ?? exitApplication)();
    } catch (error) {
      debugPrint('Could not close Windows window: $error');
      try {
        await show();
      } catch (restoreError) {
        debugPrint('Could not restore Windows window: $restoreError');
      }
    }
  }

  @override
  void dispose() {
    _placementTimer?.cancel();
    final listenerId = _listenerId;
    if (listenerId != null) _window?.removeListener(listenerId);
    super.dispose();
  }
}

class _WindowPlacement {
  const _WindowPlacement(this.bounds, this.maximized);

  final Rect bounds;
  final bool maximized;

  static bool validBounds(Rect bounds) =>
      bounds.left.isFinite &&
      bounds.top.isFinite &&
      bounds.width.isFinite &&
      bounds.height.isFinite &&
      bounds.width >= 480 &&
      bounds.height >= 360;

  static _WindowPlacement? decode(String? text) {
    if (text == null) return null;
    try {
      final data = jsonDecode(text);
      if (data is! Map<String, dynamic>) return null;
      final x = data['x'], y = data['y'];
      final width = data['width'], height = data['height'];
      final maximized = data['maximized'];
      if (x is! num ||
          y is! num ||
          width is! num ||
          height is! num ||
          maximized is! bool) {
        return null;
      }
      final bounds = Rect.fromLTWH(
        x.toDouble(),
        y.toDouble(),
        width.toDouble(),
        height.toDouble(),
      );
      return validBounds(bounds) ? _WindowPlacement(bounds, maximized) : null;
    } catch (_) {
      return null;
    }
  }

  String encode() => jsonEncode({
    'x': bounds.left,
    'y': bounds.top,
    'width': bounds.width,
    'height': bounds.height,
    'maximized': maximized,
  });

  Rect? visibleBounds(List<Rect> workAreas) {
    final areas = workAreas
        .where(
          (area) =>
              area.left.isFinite &&
              area.top.isFinite &&
              area.width.isFinite &&
              area.height.isFinite &&
              area.width >= 480 &&
              area.height >= 360,
        )
        .toList();
    if (areas.isEmpty) return null;
    var target = areas.first;
    var largestIntersection = 0.0;
    for (final area in areas) {
      final overlap = bounds.intersect(area);
      final intersection =
          math.max(0.0, overlap.width) * math.max(0.0, overlap.height);
      if (intersection > largestIntersection) {
        target = area;
        largestIntersection = intersection;
      }
    }
    final width = math.min(bounds.width, target.width);
    final height = math.min(bounds.height, target.height);
    final x = largestIntersection == 0
        ? target.left + (target.width - width) / 2
        : bounds.left.clamp(target.left, target.right - width).toDouble();
    final y = largestIntersection == 0
        ? target.top + (target.height - height) / 2
        : bounds.top.clamp(target.top, target.bottom - height).toDouble();
    return Rect.fromLTWH(x, y, width, height);
  }
}

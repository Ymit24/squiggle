import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/editor/fling_controller.dart';
import 'package:squiggle_flutter/editor/toolbar/toolbar.dart';
import 'package:squiggle_flutter/editor/widgets/canvas_gesture.dart';
import 'package:squiggle_flutter/editor/widgets/pointer_claims.dart';
import 'package:squiggle_flutter/models/camera.dart';
import 'package:squiggle_flutter/repositories/image_repository.dart';
import 'package:squiggle_flutter/tools/select_tool/select_tool.dart';

class EditorInteractions extends StatefulWidget {
  const EditorInteractions({
    super.key,
    required this.child,
    required this.context,
    required this.canvasKey,
    required this.imageRepository,
    required this.pointerClaims,
  });

  final Widget child;
  final GlobalKey canvasKey;
  final EditorContext context;
  final ImageRepository imageRepository;

  /// Pointers claimed by widgets inside [child], such as the inline text
  /// editor. They sit under this listener so wheel and pinch zoom reach it,
  /// but their presses and drags are theirs, not the tools'.
  final PointerClaims pointerClaims;

  @override
  State<EditorInteractions> createState() => _EditorInteractionsState();
}

class _EditorInteractionsState extends State<EditorInteractions>
    with SingleTickerProviderStateMixin {
  late final FlingController _flingController;

  CanvasGesture _gesture = const NoGesture();

  /// The last primary click, which the next one can turn into a double-click.
  PointerUpEvent? _lastClick;

  static const _pinchScaleThreshold = 0.02;
  static const _doubleClickDistance = 10.0;
  static const _secondaryDragThreshold = 5.0;

  double _initialZoom = 1.0;
  Offset _initialLocation = Offset.zero;
  Offset? _pointerInCanvas;
  bool _panZoomHadSignificantPinch = false;

  VelocityTracker _panVelocityTracker = VelocityTracker.withKind(
    PointerDeviceKind.trackpad,
  );

  PointerClaims get _claims => widget.pointerClaims;

  Camera get _camera => widget.context.camera;

  bool get _isShiftPressed => HardwareKeyboard.instance.isShiftPressed;

  bool get _isAltPressed => HardwareKeyboard.instance.isAltPressed;

  bool get _isZoomModifierPressed =>
      HardwareKeyboard.instance.isControlPressed ||
      HardwareKeyboard.instance.isMetaPressed;

  @override
  void initState() {
    super.initState();
    _flingController = FlingController(vsync: this, onPan: _onFlingPan);
    widget.context.attachViewportMotionCanceller(_flingController.stop);
  }

  @override
  void dispose() {
    widget.context.detachViewportMotionCanceller(_flingController.stop);
    _flingController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: _onPointerDown,
      onPointerMove: _onPointerMove,
      onPointerHover: _onPointerHover,
      onPointerUp: _onPointerUp,
      onPointerCancel: _onPointerCancel,
      onPointerPanZoomStart: (event) {
        _flingController.stop();
        _panVelocityTracker = VelocityTracker.withKind(
          PointerDeviceKind.trackpad,
        );
        _panZoomHadSignificantPinch = false;
        _initialZoom = _camera.zoom;
        _initialLocation = _camera.location;
        _pointerInCanvas = _canvasLocal(event);
      },
      onPointerPanZoomEnd: (event) {
        if (_panZoomHadSignificantPinch) return;
        final velocity = _panVelocityTracker.getVelocity().pixelsPerSecond;
        if (velocity.distance < kMinFlingVelocity) return;
        _flingController.fling(velocity);
      },
      onPointerSignal: _onPointerSignal,
      onPointerPanZoomUpdate: _onPointerPanZoomUpdate,
      child: widget.child,
    );
  }

  void _onPointerDown(PointerDownEvent event) {
    if (_claims.isClaimed(event)) return;
    if (event.buttons != kPrimaryButton) _lastClick = null;

    switch (event.buttons) {
      case kPrimaryButton:
        _onLeftPointerDown(event);
      case kSecondaryButton when _gesture is! ToolGesture:
        _onRightPointerDown(event);
    }
  }

  void _onPointerMove(PointerMoveEvent event) {
    if (_claims.isClaimed(event)) return;

    switch (_gesture) {
      case NoGesture():
        break;
      case ToolGesture():
        _onLeftPointerUpdate(event);
      case SecondaryPress(:final start):
        if (event.synthesized || !_isSecondaryDrag(start, event)) return;
        _gesture = const SecondaryPan();
        widget.context.panByScreenDelta(event.delta);
      case SecondaryPan():
        if (event.synthesized) return;
        widget.context.panByScreenDelta(event.delta);
    }
  }

  void _onPointerUp(PointerUpEvent event) {
    if (_claims.isClaimed(event)) {
      _claims.release(event);
      return;
    }

    final gesture = _gesture;
    _gesture = const NoGesture();
    switch (gesture) {
      case ToolGesture():
        _onLeftPointerUp(event);
        _checkForDoubleClick(event);
      case SecondaryPress(:final start) when !_isSecondaryDrag(start, event):
        _openContextMenu(event);
      case NoGesture() || SecondaryPress() || SecondaryPan():
        break;
    }
  }

  void _onPointerCancel(PointerCancelEvent event) {
    if (_claims.isClaimed(event)) {
      _claims.release(event);
      return;
    }

    final gesture = _gesture;
    _gesture = const NoGesture();
    if (gesture is ToolGesture) widget.context.cancelInteraction();
  }

  bool _isSecondaryDrag(Offset start, PointerEvent event) =>
      (event.position - start).distance >= _secondaryDragThreshold;

  void _onPointerHover(PointerHoverEvent event) {
    _pointerInCanvas = _canvasLocal(event);
    final world = _screenToWorld(event);
    if (world == null) return;
    widget.context.tool.onPointerHover(
      widget.context,
      world,
      _camera,
      isShiftPressed: _isShiftPressed,
      isAltPressed: _isAltPressed,
    );
  }

  void _onPointerPanZoomUpdate(PointerPanZoomUpdateEvent event) {
    if (!event.synthesized) {
      _panVelocityTracker.addPosition(event.timeStamp, event.pan);
    }
    if ((event.scale - 1.0).abs() > _pinchScaleThreshold) {
      _panZoomHadSignificantPinch = true;
    }
    final focal = _pointerInCanvas ?? _canvasLocal(event);
    if (focal == null) return;
    final prevZoom = _initialZoom;
    final newZoom = (_initialZoom / math.pow(event.scale, 1.75)).clamp(
      0.05,
      10.0,
    );
    _camera.zoom = newZoom;
    _camera.location =
        _initialLocation + focal * (prevZoom - newZoom) - event.pan * newZoom;
    widget.context.notifyViewportChanged();
  }

  /// Wheel scrolling zooms on desktop. Browsers can't reliably tell trackpads
  /// from mouse wheels, so on web plain scrolling pans like other web canvases,
  /// and Ctrl/Cmd + scroll or a pinch (sent as a scale event) zooms.
  void _onPointerSignal(PointerSignalEvent event) {
    final focal = _canvasLocal(event);
    if (focal == null) return;
    _flingController.stop();
    switch (event) {
      case PointerScaleEvent(:final scale):
        _camera.zoomToward(focal, 1 / scale);
      case PointerScrollEvent(:final scrollDelta)
          when kIsWeb && !_isZoomModifierPressed:
        _camera.panByScreenDelta(-scrollDelta);
      case PointerScrollEvent(:final scrollDelta):
        _camera.zoomToward(focal, math.exp(scrollDelta.dy * 0.002));
      default:
        return;
    }
    widget.context.notifyViewportChanged();
  }

  void _onFlingPan(Offset delta) {
    widget.context.panByScreenDelta(delta);
  }

  void _checkForDoubleClick(PointerUpEvent event) {
    final previous = _lastClick;
    _lastClick = event;
    if (previous == null) return;

    final recentEnough =
        event.timeStamp - previous.timeStamp <= kDoubleClickInterval;
    final closeEnough =
        (event.position - previous.position).distance < _doubleClickDistance;
    if (recentEnough && closeEnough) _onLeftPointerDouble(event);
  }

  Offset? _canvasLocal(PointerEvent event) {
    final renderBox =
        widget.canvasKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null) {
      return null;
    }
    return renderBox.globalToLocal(event.position);
  }

  Offset? _screenToWorld(PointerEvent event) {
    final local = _canvasLocal(event);
    if (local == null) return null;
    return _camera.screenToWorld(local);
  }

  void _onLeftPointerDown(PointerDownEvent event) {
    ShortcutsScope.maybeOf(context)?.requestShortcutsFocus();
    _flingController.stop();

    _gesture = const ToolGesture();
    _pointerInCanvas = _canvasLocal(event);

    final world = _screenToWorld(event);
    if (world == null) return;

    widget.context.tool.onPointerDown(
      widget.context,
      world,
      _camera,
      isShiftPressed: _isShiftPressed,
      isAltPressed: _isAltPressed,
    );
  }

  void _onLeftPointerDouble(PointerUpEvent event) {
    ShortcutsScope.maybeOf(context)?.requestShortcutsFocus();
    _flingController.stop();

    final world = _screenToWorld(event);
    if (world == null) return;

    widget.context.tool.onDoubleClick(widget.context, world, _camera);
  }

  void _onLeftPointerUpdate(PointerMoveEvent event) {
    _pointerInCanvas = _canvasLocal(event);

    final world = _screenToWorld(event);
    if (world == null) return;

    widget.context.tool.onPointerMove(
      widget.context,
      world,
      _camera,
      isShiftPressed: _isShiftPressed,
      isAltPressed: _isAltPressed,
    );
  }

  void _onLeftPointerUp(PointerUpEvent event) {
    final world = _screenToWorld(event);
    if (world == null) return;

    widget.context.tool.onPointerUp(
      widget.context,
      world,
      _camera,
      isShiftPressed: _isShiftPressed,
      isAltPressed: _isAltPressed,
    );
  }

  void _onRightPointerDown(PointerDownEvent event) {
    ShortcutsScope.maybeOf(context)?.requestShortcutsFocus();
    _flingController.stop();

    _gesture = SecondaryPress(event.position);
  }

  void _openContextMenu(PointerUpEvent event) {
    final local = _canvasLocal(event);
    if (local == null) return;
    widget.context.openContextMenuAt(
      context,
      local,
      _camera.screenToWorld(local),
      imageRepository: widget.imageRepository,
    );
  }
}

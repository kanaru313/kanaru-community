import 'package:flutter/gestures.dart';
import 'package:flutter/foundation.dart';

/// How a finger or mouse drag on a [KSlider] behaves.
enum KSliderDrag {
  /// As Material: the thumb follows the pointer, a tap jumps there. A mouse
  /// wheel steps the value; a trackpad swipe belongs to the page.
  normal,

  /// For sheets: a drag starting on the slider, in any direction, only moves
  /// the value (by its horizontal position). No enclosing draggable sheet or
  /// scroll view moves with it. A tap sets the value.
  exclusive,

  /// For a bar inside a scrolling page: only a sideways drag changes the
  /// value, counted from where it stood (or from `stepFrom`). A tap changes
  /// nothing; a vertical drag belongs to the page.
  relativeSideways,
}

/// Size of the thumb: [regular] for sheets, [compact] for a bar.
enum KSliderDensity {
  regular(10),
  compact(6);

  const KSliderDensity(this.thumbRadius);

  /// Radius of the thumb in dp.
  final double thumbRadius;
}

/// Wins the gesture arena on pointer down and reports the pointer itself, so
/// no ancestor drag (a sheet, a scroll view) can take the gesture away.
///
/// Every pointer that lands is claimed, so a second finger cannot hand the
/// gesture to the sheet; only the first one is reported. When it lifts, the
/// gesture ends once; the other fingers do nothing until a new first finger
/// lands. A trackpad swipe is claimed too (the owner steps from its own
/// listener). Primary button only.
class KClaimingPointerRecognizer extends OneSequenceGestureRecognizer {
  KClaimingPointerRecognizer({
    required this.onDown,
    required this.onMove,
    required this.onEnd,
  }) : super(allowedButtonsFilter: (buttons) => buttons == kPrimaryButton);

  /// First contact, in the slider's local coordinates.
  final ValueChanged<Offset> onDown;
  final ValueChanged<Offset> onMove;

  /// The reported pointer lifted or was cancelled.
  final VoidCallback onEnd;

  int? _primary;

  @override
  void addAllowedPointer(PointerDownEvent event) {
    startTrackingPointer(event.pointer, event.transform);
    resolve(GestureDisposition.accepted);
    if (_primary != null) return;
    _primary = event.pointer;
    onDown(event.localPosition);
  }

  @override
  void addAllowedPointerPanZoom(PointerPanZoomStartEvent event) {
    super.addAllowedPointerPanZoom(event);
    startTrackingPointer(event.pointer, event.transform);
    resolve(GestureDisposition.accepted);
  }

  @override
  void handleEvent(PointerEvent event) {
    if (event is PointerMoveEvent) {
      if (event.pointer == _primary) onMove(event.localPosition);
    } else if (event is PointerUpEvent ||
        event is PointerCancelEvent ||
        event is PointerPanZoomEndEvent) {
      _release(event.pointer);
    }
  }

  void _release(int pointer) {
    stopTrackingPointer(pointer);
    if (pointer != _primary) return;
    _primary = null;
    onEnd();
  }

  @override
  void rejectGesture(int pointer) => _release(pointer);

  @override
  void didStopTrackingLastPointer(int pointer) {}

  @override
  String get debugDescription => 'claiming pointer';
}

/// The sideways drag of a [KSliderDrag.relativeSideways] slider. It accepts
/// only a move that is at least as long sideways as it is vertical, so an up
/// or down swipe that starts on the slider never changes the value, also on a
/// page with nothing to scroll (where no vertical drag competes for it).
class KSidewaysDragRecognizer extends HorizontalDragGestureRecognizer {
  KSidewaysDragRecognizer({super.debugOwner});

  int? _pointer;
  Offset _start = Offset.zero;
  Offset _position = Offset.zero;

  @override
  void addAllowedPointer(PointerDownEvent event) {
    // The first finger decides; another one's position is not the drag's.
    if (_pointer == null) {
      _pointer = event.pointer;
      _start = event.position;
      _position = event.position;
    }
    super.addAllowedPointer(event);
  }

  @override
  void handleEvent(PointerEvent event) {
    if (event.pointer == _pointer) _position = event.position;
    super.handleEvent(event);
  }

  @override
  void didStopTrackingLastPointer(int pointer) {
    super.didStopTrackingLastPointer(pointer);
    _pointer = null;
  }

  @override
  bool hasSufficientGlobalDistanceToAccept(
    PointerDeviceKind pointerDeviceKind,
    double? deviceTouchSlop,
  ) {
    if (!super.hasSufficientGlobalDistanceToAccept(
      pointerDeviceKind,
      deviceTouchSlop,
    )) {
      return false;
    }
    final moved = _position - _start;
    return moved.dx.abs() >= moved.dy.abs();
  }
}

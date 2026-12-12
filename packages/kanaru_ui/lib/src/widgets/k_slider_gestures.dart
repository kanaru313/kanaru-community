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

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:mona/data/model/time_window.dart';

/// @agent claude-opus-5-6
class TimeGestures extends StatefulWidget {
  final ValueNotifier<TimeWindow> window;
  final TimeWindow outer;
  final GlobalKey plotKey;
  final VoidCallback onEnd;
  final Widget child;

  const TimeGestures({
    super.key,
    required this.window,
    required this.outer,
    required this.plotKey,
    required this.onEnd,
    required this.child,
  });

  @override
  State<TimeGestures> createState() => _TimeGesturesState();
}

/// @agent claude-opus-5-6
class _TimeGesturesState extends State<TimeGestures> {
  late TimeWindow _start;
  late double _heldX;

  double _shareAt(Offset focalPoint) {
    final plot = widget.plotKey.currentContext?.findRenderObject();
    if (plot is! RenderBox || plot.size.width <= 0) return 0.5;
    return plot.globalToLocal(focalPoint).dx / plot.size.width;
  }

  void _begin(ScaleStartDetails details) {
    _start = widget.window.value;
    _heldX = _start.from + _shareAt(details.focalPoint) * _start.days;
  }

  void _update(ScaleUpdateDetails details) {
    final days = (_start.days / details.scale)
        .clamp(TimeWindow.shortestDays, widget.outer.days);
    final from = _heldX - _shareAt(details.focalPoint) * days;
    widget.window.value = TimeWindow(from, from + days).within(widget.outer);
  }

  @override
  Widget build(BuildContext context) => RawGestureDetector(
        behavior: HitTestBehavior.translucent,
        excludeFromSemantics: true,
        gestures: {
          _SidewaysScaleRecognizer:
              GestureRecognizerFactoryWithHandlers<_SidewaysScaleRecognizer>(
            _SidewaysScaleRecognizer.new,
            (recognizer) => recognizer
              ..gestureSettings = MediaQuery.maybeGestureSettingsOf(context)
              ..onStart = _begin
              ..onUpdate = _update
              ..onEnd = (_) => widget.onEnd(),
          ),
        },
        child: widget.child,
      );
}

/// @agent claude-opus-5-6
class _SidewaysScaleRecognizer extends ScaleGestureRecognizer {
  final Map<int, Offset> _downs = {};

  _SidewaysScaleRecognizer()
      : super(dragStartBehavior: DragStartBehavior.start);

  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    _downs[event.pointer] = event.position;
    if (_downs.length == 2) resolve(GestureDisposition.accepted);
  }

  @override
  void handleEvent(PointerEvent event) {
    super.handleEvent(event);
    final down = _downs[event.pointer];
    if (event is PointerUpEvent || event is PointerCancelEvent) {
      _downs.remove(event.pointer);
    } else if (event is PointerMoveEvent && down != null) {
      final moved = event.position - down;
      if (moved.dx.abs() > computeHitSlop(event.kind, gestureSettings) &&
          moved.dx.abs() > moved.dy.abs()) {
        resolve(GestureDisposition.accepted);
      }
    }
  }

  @override
  void rejectGesture(int pointer) {
    _downs.remove(pointer);
    super.rejectGesture(pointer);
  }
}

import 'package:flutter/material.dart';

/// @agent claude-opus-5-6
class AfterTransition extends StatefulWidget {
  final Widget placeholder;
  final WidgetBuilder builder;

  const AfterTransition({
    super.key,
    required this.placeholder,
    required this.builder,
  });

  @override
  State<AfterTransition> createState() => _AfterTransitionState();
}

/// @agent claude-opus-5-6
class _AfterTransitionState extends State<AfterTransition> {
  Animation<double>? _transition;
  bool _hasArrived = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_hasArrived || _transition != null) return;
    final route = ModalRoute.of(context);
    final transition = route?.animation;
    if (transition == null || !route!.offstage && transition.isCompleted) {
      _hasArrived = true;
    } else {
      _transition = transition..addStatusListener(_arrive);
    }
  }

  @override
  void dispose() {
    _transition?.removeStatusListener(_arrive);
    super.dispose();
  }

  void _arrive(AnimationStatus status) {
    if (!status.isCompleted) return;
    _transition?.removeStatusListener(_arrive);
    setState(() => _hasArrived = true);
  }

  @override
  Widget build(BuildContext context) =>
      _hasArrived ? widget.builder(context) : widget.placeholder;
}

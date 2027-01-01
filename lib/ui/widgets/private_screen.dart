import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class PrivateScreen extends StatefulWidget {
  final Widget child;

  const PrivateScreen({super.key, required this.child});

  @override
  State<PrivateScreen> createState() => _PrivateScreenState();
}

/// @agent claude-opus-5-6
class _PrivateScreenState extends State<PrivateScreen> {
  static const _channel = MethodChannel('net.ccbluex.nikki/private_window');
  static final _visible = <_PrivateScreenState>{};

  bool _isPrivate = false;
  bool _wasPrivate = false;
  bool? _allowsScreenshots;
  int _updates = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final allowsScreenshots =
        context.watch<PreferencesService>().allowsPhotoScreenshots;
    final isVisible = Visibility.of(context);
    if (allowsScreenshots == _allowsScreenshots &&
        isVisible == _visible.contains(this)) {
      return;
    }
    _allowsScreenshots = allowsScreenshots;
    if (isVisible) {
      if (_visible.add(this)) _isPrivate = false;
    } else {
      _visible.remove(this);
    }
    final update = ++_updates;
    _update().then((_) {
      if (!mounted || !isVisible || _isPrivate || update != _updates) return;
      setState(() => _isPrivate = _wasPrivate = true);
    });
  }

  @override
  void dispose() {
    if (_visible.remove(this)) _update();
    super.dispose();
  }

  Future<void> _update() async {
    try {
      await _channel.invokeMethod<void>('update', {
        'isPrivate': _visible.isNotEmpty,
        'allowsScreenshots': _allowsScreenshots,
      });
    } on MissingPluginException {
      return;
    }
  }

  @override
  Widget build(BuildContext context) => Stack(
        fit: StackFit.expand,
        children: [
          if (_wasPrivate) Offstage(offstage: !_isPrivate, child: widget.child),
          if (!_isPrivate) const Scaffold(),
        ],
      );
}

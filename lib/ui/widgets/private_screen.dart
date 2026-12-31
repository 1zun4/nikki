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
  static int _open = 0;

  bool _isPrivate = false;
  bool? _allowsScreenshots;

  @override
  void initState() {
    super.initState();
    _open++;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final allowsScreenshots =
        context.select((PreferencesService p) => p.allowsPhotoScreenshots);
    if (allowsScreenshots == _allowsScreenshots) return;
    _allowsScreenshots = allowsScreenshots;
    _update().then((_) {
      if (mounted && !_isPrivate) setState(() => _isPrivate = true);
    });
  }

  @override
  void dispose() {
    _open--;
    _update();
    super.dispose();
  }

  Future<void> _update() async {
    try {
      await _channel.invokeMethod<void>('update', {
        'isPrivate': _open > 0,
        'allowsScreenshots': _allowsScreenshots,
      });
    } on MissingPluginException {
      return;
    }
  }

  @override
  Widget build(BuildContext context) =>
      _isPrivate ? widget.child : const Scaffold();
}

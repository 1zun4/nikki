import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/file_store.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/widgets/private_screen.dart';
import 'package:permission_handler/permission_handler.dart';

/// @agent claude-opus-5-6
class CameraPage extends StatefulWidget {
  final File? guide;
  final Future<String?> Function() choose;

  const CameraPage({super.key, this.guide, required this.choose});

  @override
  State<CameraPage> createState() => _CameraPageState();
}

/// @agent claude-opus-5-6
class _CameraPageState extends State<CameraPage> with WidgetsBindingObserver {
  List<CameraDescription> _cameras = const [];
  int _index = 0;
  CameraController? _controller;
  String? _problem;
  bool _isBusy = false;
  bool _isVisible = true;
  bool _showsGuide = true;
  double _strength = 0.4;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _start();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isVisible = Visibility.of(context);
    if (isVisible == _isVisible) return;
    _isVisible = isVisible;
    if (_isBusy) return;
    if (!isVisible) {
      _stop();
    } else if (_controller == null) {
      _start();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    super.dispose();
  }

  @override
  Future<void> didChangeAppLifecycleState(AppLifecycleState state) async {
    if (_isBusy) return;
    if (state == AppLifecycleState.inactive && _controller != null) {
      await _stop();
    } else if (state == AppLifecycleState.resumed &&
        _controller == null &&
        _isVisible &&
        await Permission.camera.isGranted) {
      await _start();
    }
  }

  Future<void> _stop() async {
    final controller = _controller;
    setState(() => _controller = null);
    await controller?.dispose();
  }

  Future<void> _start() async {
    if (_isBusy) return;
    _isBusy = true;
    CameraController? controller;
    String? problem;
    try {
      if (_cameras.isEmpty) _cameras = await availableCameras();
      controller = CameraController(
        _cameras[_index % _cameras.length],
        ResolutionPreset.ultraHigh,
        enableAudio: false,
      );
      await controller.initialize();
      await controller.setFlashMode(FlashMode.off);
    } catch (error) {
      await controller?.dispose();
      controller = null;
      problem =
          error is CameraException && error.code.startsWith('CameraAccess')
              ? t.cameraDenied
              : t.cameraFailed;
    }
    _isBusy = false;
    if (!mounted) return controller?.dispose();
    setState(() {
      _controller = controller;
      _problem = problem;
    });
    final state = WidgetsBinding.instance.lifecycleState;
    if (!_isVisible ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused) {
      await _stop();
    }
  }

  Future<void> _switchCamera() async {
    _index++;
    await _stop();
    await _start();
  }

  Future<void> _take() async {
    final controller = _controller;
    if (_isBusy || controller == null) return;
    setState(() => _isBusy = true);
    try {
      final photo = await controller.takePicture();
      if (!mounted) return await FileStore.deletePicked(photo.path);
      Navigator.of(context).pop(photo.path);
    } on CameraException {
      if (mounted) setState(() => _problem = t.cameraFailed);
    } finally {
      _isBusy = false;
    }
  }

  Future<void> _choose() async {
    final path = await widget.choose();
    if (path == null) return;
    if (!mounted) return FileStore.deletePicked(path);
    Navigator.of(context).pop(path);
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    return PrivateScreen(
      child: Scaffold(
        appBar: AppBar(title: Text(t.camera)),
        body: SafeArea(
          child: switch (_problem) {
            final problem? => _withoutCamera(problem),
            null when controller == null =>
              const Center(child: CircularProgressIndicator()),
            null => _withCamera(controller!),
          },
        ),
      ),
    );
  }

  Widget _withoutCamera(String problem) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(borderPadding),
          child: Column(
            spacing: 16,
            children: [
              const Icon(Symbols.no_photography_rounded, size: 48),
              Text(problem, textAlign: TextAlign.center),
              M3EButton(
                key: const ValueKey('chooseInstead'),
                style: M3EButtonStyle.filled,
                onPressed: _choose,
                child: Text(t.choosePhoto),
              ),
              if (problem == t.cameraDenied)
                TextButton(
                  key: const ValueKey('openAppSettings'),
                  onPressed: openAppSettings,
                  child: Text(t.openAppSettings),
                ),
            ],
          ),
        ),
      );

  Widget _withCamera(CameraController controller) {
    final guide = widget.guide;
    final isFront =
        controller.description.lensDirection == CameraLensDirection.front;
    return Column(
      children: [
        Expanded(
          child: Center(
            child: CameraPreview(
              controller,
              child: guide == null || !_showsGuide
                  ? null
                  : IgnorePointer(
                      child: Opacity(
                        opacity: _strength,
                        child: Transform.flip(
                          flipX: isFront,
                          child: Image.file(
                            guide,
                            key: const ValueKey('guide'),
                            cacheWidth: 1080,
                            fit: BoxFit.cover,
                            excludeFromSemantics: true,
                            errorBuilder: (_, __, ___) => const SizedBox(),
                          ),
                        ),
                      ),
                    ),
            ),
          ),
        ),
        if (guide != null && _showsGuide)
          Semantics(
            label: t.guideStrength,
            child: Slider(
              key: const ValueKey('guideStrength'),
              min: 0.1,
              max: 0.9,
              value: _strength,
              onChanged: (value) => setState(() => _strength = value),
            ),
          ),
        Padding(
          padding: const EdgeInsets.all(borderPadding),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              IconButton(
                key: const ValueKey('toggleGuide'),
                tooltip: _showsGuide ? t.hideGuide : t.showGuide,
                isSelected: _showsGuide,
                icon: const Icon(Symbols.layers_clear_rounded),
                selectedIcon: const Icon(Symbols.layers_rounded),
                onPressed: guide == null
                    ? null
                    : () => setState(() => _showsGuide = !_showsGuide),
              ),
              IconButton.filled(
                key: const ValueKey('shutter'),
                tooltip: t.takePhoto,
                iconSize: 40,
                padding: const EdgeInsets.all(16),
                icon: const Icon(Symbols.photo_camera_rounded),
                onPressed: _isBusy ? null : _take,
              ),
              IconButton(
                key: const ValueKey('switchCamera'),
                tooltip: t.switchCamera,
                icon: const Icon(Symbols.cameraswitch_rounded),
                onPressed: _cameras.length < 2 ? null : _switchCamera,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

import 'dart:io';

import 'package:clock/clock.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/photo.dart';
import 'package:mona/data/providers/photo_provider.dart';
import 'package:mona/distribution.dart';
import 'package:mona/i18n/helpers/pose_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/file_store.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/views/photos/camera_page.dart';
import 'package:mona/ui/views/photos/photo_image.dart';
import 'package:mona/ui/widgets/forms/form_date_field.dart';
import 'package:mona/ui/widgets/forms/form_text_field.dart';
import 'package:mona/ui/widgets/forms/model_form.dart';
import 'package:mona/ui/widgets/private_screen.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:mona/ui/widgets/titled_card.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class EditPhotoPage extends StatefulWidget {
  final Photo? photo;

  const EditPhotoPage({super.key, this.photo});

  @override
  State<EditPhotoPage> createState() => _EditPhotoPageState();
}

/// @agent claude-opus-5-6
class _EditPhotoPageState extends State<EditPhotoPage> {
  late final Photo? _before = widget.photo;
  late final _poses = {
    for (final pose in Pose.values) pose.name,
    ...context.read<PhotoProvider>().poses,
  };
  late String _pose = _before?.pose ??
      context.read<PhotoProvider>().photos.firstOrNull?.pose ??
      Pose.front.name;
  late Date _takenOn = _before?.takenOn ?? _today;
  final _ownPose = TextEditingController();
  String? _picked;
  bool _isBusy = false;

  static Date get _today {
    final now = clock.now();
    return Date(year: now.year, month: now.month, day: now.day);
  }

  @override
  void dispose() {
    _ownPose.dispose();
    if (_picked case final path?) FileStore.deletePicked(path);
    super.dispose();
  }

  Future<void> _unlessBusy(Future<void> Function() action) async {
    if (_isBusy) return;
    setState(() => _isBusy = true);
    try {
      await action();
    } catch (error) {
      _say(t.fileFailed(error: error.runtimeType));
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  void _say(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  static Future<String?> _choose() async => (await openFile(
        acceptedTypeGroups: const [
          XTypeGroup(
            label: 'JPG, PNG',
            extensions: ['jpg', 'jpeg', 'png', 'webp', 'gif', 'heic'],
            mimeTypes: ['image/*'],
            uniformTypeIdentifiers: ['public.image'],
          ),
        ],
      ))
          ?.path;

  Future<String?> _photograph() => Navigator.of(context).push(
        MaterialPageRoute<String>(
          fullscreenDialog: true,
          builder: (_) => CameraPage(
            guide: context.read<PhotoProvider>().lastOf(_pose),
            choose: _choose,
          ),
        ),
      );

  Future<void> _pick(Future<String?> Function() pick) => _unlessBusy(() async {
        final path = await pick();
        if (path == null) return;
        if (!mounted) return FileStore.deletePicked(path);
        final replaced = _picked;
        setState(() => _picked = path);
        if (replaced != null && replaced != path) {
          await FileStore.deletePicked(replaced);
        }
      });

  Future<void> _save() => _unlessBusy(() async {
        final photos = context.read<PhotoProvider>();
        final photo = Photo(
          id: _before?.id,
          pose: _pose,
          takenOn: _takenOn,
          enteredAt: _before?.enteredAt,
        );
        if (_before != null) {
          await photos.update(photo);
        } else if (!await photos.add(photo, path: _picked!)) {
          return _say(t.notAPhoto);
        }
        if (mounted) Navigator.of(context).pop();
      });

  @override
  Widget build(BuildContext context) {
    final shown = switch (_picked) {
      final path? => File(path),
      null when _before != null =>
        context.watch<PhotoProvider>().fileOf(_before),
      _ => null,
    };
    return PrivateScreen(
      child: ModelForm(
        title: _before == null ? t.addProgressPhoto : t.editProgressPhoto,
        isFormValid: !_isBusy &&
            _pose.isNotEmpty &&
            !_takenOn.isAfter(_today) &&
            (_before != null || _picked != null),
        saveChanges: _save,
        submitButtonLabel: t.save,
        submitButtonKey: const ValueKey('savePhoto'),
        fields: [
          if (shown != null)
            Center(
              child: SizedBox(
                height: 240,
                width: 240,
                child: PhotoImage(
                  shown,
                  key: const ValueKey('pickedPhoto'),
                  label: localizedPose(_pose),
                  fit: BoxFit.contain,
                ),
              ),
            ),
          Padding(
            padding:
                const EdgeInsets.fromLTRB(contentInset, 16, contentInset, 4),
            child: Semantics(
              header: true,
              child:
                  Text(t.pose, style: Theme.of(context).textTheme.titleSmall),
            ),
          ),
          Wrap(
            spacing: 8,
            children: [
              for (final pose in _poses)
                ChoiceChip(
                  key: ValueKey('pose_$pose'),
                  label: Text(localizedPose(pose)),
                  selected: _ownPose.text.isEmpty && _pose == pose,
                  onSelected: (_) => setState(() {
                    _pose = pose;
                    _ownPose.clear();
                  }),
                ),
            ],
          ),
          FormTextField(
            controller: _ownPose,
            label: t.poseOther,
            fieldKey: const ValueKey('ownPose'),
            inputType: TextInputType.text,
            onChanged: () => setState(() => _pose = poseFrom(_ownPose.text)),
          ),
          FormDateField(
            key: const ValueKey('photoDate'),
            date: _takenOn,
            label: t.photoDate,
            onChanged: (date) => setState(() => _takenOn = date),
          ),
          if (_before == null)
            TitledCard(
              children: [
                if (isAndroid)
                  TappableListTile(
                    key: const ValueKey('photograph'),
                    leading: const Icon(Symbols.photo_camera_rounded),
                    title: t.takePhoto,
                    onTap: _isBusy ? null : () => _pick(_photograph),
                  ),
                TappableListTile(
                  key: const ValueKey('choosePhoto'),
                  leading: const Icon(Symbols.photo_library_rounded),
                  title: t.choosePhoto,
                  subtitle: t.photoStrippedHint,
                  onTap: _isBusy ? null : () => _pick(_choose),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

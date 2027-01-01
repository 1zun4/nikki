import 'dart:io';
import 'dart:ui';

import 'package:file_selector_platform_interface/file_selector_platform_interface.dart';
import 'package:flutter/material.dart' hide Image;
import 'package:flutter_test/flutter_test.dart';
import 'package:mona/ui/views/photos/photos_page.dart';
import 'package:path_provider/path_provider.dart';
import 'package:patrol/patrol.dart';

import 'support/helpers.dart';

/// @agent claude-opus-5-6
class _ShapePicker extends FileSelectorPlatform {
  int _chosen = 0;
  File? last;

  Future<List<int>> _shape(Color color, double radius) async {
    final recorder = PictureRecorder();
    Canvas(recorder)
      ..drawColor(color, BlendMode.src)
      ..drawCircle(const Offset(300, 400), radius, Paint());
    final image = await recorder.endRecording().toImage(600, 800);
    final bytes = await image.toByteData(format: ImageByteFormat.png);
    return bytes!.buffer.asUint8List();
  }

  @override
  Future<XFile?> openFile({
    List<XTypeGroup>? acceptedTypeGroups,
    String? initialDirectory,
    String? confirmButtonText,
  }) async {
    final folder = await getTemporaryDirectory();
    final file = last = File('${folder.path}/shape_$_chosen.png');
    await file.writeAsBytes(await _shape(
      [Colors.amber, Colors.teal, Colors.indigo][_chosen % 3],
      100.0 + 40 * _chosen,
    ));
    _chosen++;
    return XFile(file.path);
  }
}

/// @agent claude-opus-5-6
extension on PatrolIntegrationTester {
  Future<void> tapKey(String key) => this(ValueKey(key)).scrollTo().tap();

  Future<void> openPhotos() async {
    await this(const ValueKey('navTabBody')).tap();
    await this(const ValueKey('progressPhotosButton')).tap();
    await this(PhotosPage).waitUntilVisible();
    await this(const ValueKey('addPhoto')).waitUntilVisible();
  }

  Future<void> addPhoto({String? pose, String? ownPose}) async {
    await this(const ValueKey('addPhoto')).tap();
    await tapKey('choosePhoto');
    await this(const ValueKey('pickedPhoto')).waitUntilExists();
    if (pose != null) await tapKey('pose_$pose');
    if (ownPose != null) {
      await this(const ValueKey('ownPose')).scrollTo().enterText(ownPose);
    }
    await tapKey('savePhoto');
    await waitUntilGone(this(const ValueKey('savePhoto')));
  }
}

/// @agent claude-opus-5-6
void main() {
  patrolTest('photos are kept, compared and deleted', ($) async {
    final picker = _ShapePicker();
    FileSelectorPlatform.instance = picker;
    await $.launchApp();
    await $.openPhotos();
    await $(RegExp('No photos yet')).waitUntilVisible();

    await $.addPhoto(pose: 'side');
    expect(picker.last!.existsSync(), isFalse);
    await $.addPhoto(pose: 'side');
    await $.addPhoto(ownPose: 'Left arm');

    await $(const ValueKey('showPose_Left arm')).waitUntilVisible();
    await $.tapKey('showPose_side');
    await $(RegExp('^Side')).at(1).waitUntilVisible();
    expect($(RegExp('^Left arm\n')), findsNothing);

    await $(const ValueKey('comparePhotos')).tap();
    await $('No weight that day').first.waitUntilVisible();
    expect($(const ValueKey('comparedWeight_1')), findsOneWidget);
    await $.goBack();

    await $.tapKey('showPose_Left arm');
    await $(RegExp('^Left arm\n')).tap();
    await $(const ValueKey('deletePhoto')).tap();
    await $(confirmDeleteButton).tap();
    await $.waitUntilGone($(const ValueKey('showPose_Left arm')));

    await $(const ValueKey('photoSettings')).tap();
    await $.tapKey('photosInBackups');
    await $.tapKey('deleteAllPhotos');
    await $(confirmDeleteButton).tap();
    await $.waitUntilGone($(const ValueKey('deleteAllPhotos')));
    await $.goBack();
    await $(RegExp('No photos yet')).waitUntilVisible();
  });
}

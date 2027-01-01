import 'dart:async';
import 'dart:io';

import 'package:camera_platform_interface/camera_platform_interface.dart';
import 'package:clock/clock.dart';
import 'package:file_selector_platform_interface/file_selector_platform_interface.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/measurement.dart';
import 'package:mona/data/model/stored_file.dart';
import 'package:mona/data/providers/measurement_provider.dart';
import 'package:mona/data/providers/photo_provider.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/file_store.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/theme/material_ui_theme.dart';
import 'package:mona/ui/views/photos/camera_page.dart';
import 'package:mona/ui/views/photos/compare_photos_page.dart';
import 'package:mona/ui/views/photos/edit_photo_page.dart';
import 'package:mona/ui/views/photos/photo_grid.dart';
import 'package:mona/ui/views/photos/photo_settings_page.dart';
import 'package:mona/ui/views/photos/photos_page.dart';
import 'package:mona/ui/widgets/private_screen.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../diary.dart';
import '../photos.dart';

/// @agent claude-opus-5-6
class _Picker extends FileSelectorPlatform {
  final String path;
  int asked = 0;

  _Picker(this.path);

  @override
  Future<XFile?> openFile({
    List<XTypeGroup>? acceptedTypeGroups,
    String? initialDirectory,
    String? confirmButtonText,
  }) async {
    asked++;
    return XFile(path);
  }
}

/// @agent claude-opus-5-6
class _Camera extends CameraPlatform {
  final String path;
  final String? problem;
  final Future<void>? starting;
  final List<int> disposed = [];
  bool? askedForAudio;
  int _last = 0;

  _Camera(this.path, {this.problem, this.starting});

  @override
  Future<List<CameraDescription>> availableCameras() async => const [
        CameraDescription(
          name: 'back',
          lensDirection: CameraLensDirection.back,
          sensorOrientation: 0,
        ),
        CameraDescription(
          name: 'front',
          lensDirection: CameraLensDirection.front,
          sensorOrientation: 0,
        ),
      ];

  @override
  Future<int> createCameraWithSettings(
    CameraDescription cameraDescription,
    MediaSettings mediaSettings,
  ) async {
    askedForAudio = mediaSettings.enableAudio;
    if (problem case final code?) throw PlatformException(code: code);
    return ++_last;
  }

  @override
  Future<void> initializeCamera(
    int cameraId, {
    ImageFormatGroup imageFormatGroup = ImageFormatGroup.unknown,
  }) async =>
      starting;

  @override
  Stream<CameraInitializedEvent> onCameraInitialized(int cameraId) =>
      Stream.value(CameraInitializedEvent(
          cameraId, 1600, 1200, ExposureMode.auto, true, FocusMode.auto, true));

  @override
  Stream<CameraErrorEvent> onCameraError(int cameraId) =>
      StreamController<Never>().stream;

  @override
  Stream<CameraClosingEvent> onCameraClosing(int cameraId) =>
      StreamController<Never>().stream;

  @override
  Stream<DeviceOrientationChangedEvent> onDeviceOrientationChanged() =>
      StreamController<Never>().stream;

  @override
  Future<void> setFlashMode(int cameraId, FlashMode mode) async {}

  @override
  Future<XFile> takePicture(int cameraId) async => XFile(path);

  @override
  Future<void> dispose(int cameraId) async => disposed.add(cameraId);

  @override
  Widget buildPreview(int cameraId) => const ColoredBox(color: Colors.teal);
}

/// @agent claude-opus-5-6
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final now = DateTime(2026, 6, 20, 12);
  const window = MethodChannel('net.ccbluex.nikki/private_window');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  late Database db;
  late PreferencesService preferences;
  late PhotoProvider photos;
  late MeasurementProvider measurements;
  late List<Map<Object?, Object?>> windows;

  setUpAll(() async {
    await initializeDateFormatting('en');
    await initializeDateFormatting('de');
  });

  setUp(() async {
    LocaleSettings.setLocaleRawSync('en');
    SharedPreferences.setMockInitialValues({});
    windows = [];
    messenger.setMockMethodCallHandler(window, (call) async {
      windows.add(call.arguments as Map<Object?, Object?>);
      return null;
    });
    db = await AppDatabase.getInstance().database;
    preferences = await PreferencesService.init();
    measurements = MeasurementProvider(repository: db.measurementRepository);
    await measurements.fetchMeasurements();
    photos = PhotoProvider(db: db);
    await photos.fetchPhotos();
  });

  tearDown(() {
    LocaleSettings.setLocaleRawSync('en');
    messenger.setMockMethodCallHandler(window, null);
  });

  Widget wrap(
    Widget child, {
    double textScale = 1,
    Brightness brightness = Brightness.light,
    String language = 'en',
  }) =>
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: preferences),
          ChangeNotifierProvider.value(value: photos),
          ChangeNotifierProvider.value(value: measurements),
        ],
        child: MaterialApp(
          key: UniqueKey(),
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('en'), Locale('de')],
          locale: Locale(language),
          theme: ThemeData(brightness: brightness),
          builder: (context, inner) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: withMaterialUiTheme(
              scheme: Theme.of(context).colorScheme,
              child: inner!,
            ),
          ),
          home: child,
        ),
      );

  Future<void> flush(WidgetTester tester) async {
    for (var i = 0; i < 25; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 4)));
      await tester.pump(const Duration(milliseconds: 60));
    }
  }

  Future<void> until(WidgetTester tester, bool Function() isDone) async {
    for (var i = 0; i < 1000 && !isDone(); i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 5)));
      await tester.pump(const Duration(milliseconds: 20));
    }
    await flush(tester);
  }

  Finder key(String name) => find.byKey(ValueKey(name));

  Future<void> tapKey(WidgetTester tester, String name) async {
    await tester.ensureVisible(key(name).first);
    await tester.pump();
    await tester.tap(key(name).first);
    await flush(tester);
  }

  Future<void> save(WidgetTester tester) async {
    await tester.ensureVisible(key('savePhoto').first);
    await tester.pump();
    await tester.tap(key('savePhoto').first);
    await until(
        tester,
        () =>
            !tester.any(key('savePhoto')) || tester.any(find.byType(SnackBar)));
  }

  Future<void> show(WidgetTester tester, Widget page) async {
    tester.view.physicalSize = const Size(412, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(wrap(page));
    await flush(tester);
  }

  Future<void> run(Future<void> Function() body) =>
      withClock(Clock.fixed(now), body);

  Future<void> fill(WidgetTester tester) => tester.runAsync(() async {
        for (final photo in [
          aPhoto(1, 3, month: 3),
          aPhoto(2, 14, month: 5),
          aPhoto(3, 2),
          aPhoto(4, 2, pose: 'side'),
        ]) {
          await photos.add(photo, path: aPickedPhoto().path);
        }
        for (final (id, month, day, kg) in [
          (1, 3, 3, 72.0),
          (2, 3, 3, 73.0),
          (3, 6, 1, 65.5),
        ]) {
          await measurements.add(Measurement(
            id: id,
            time: DateTime(2026, month, day, 8 + id),
            kind: MeasurementKind.weight,
            value: kg,
            unit: 'kg',
          ));
        }
      });

  testWidgets('a photo is chosen, posed, dated and saved once', (tester) async {
    await run(() async {
      final picker = _Picker(aPickedPhoto().path);
      FileSelectorPlatform.instance = picker;
      await show(tester, const PhotosPage());
      expect(find.textContaining('No photos yet.'), findsOneWidget);
      expect(tester.widget<IconButton>(key('comparePhotos')).onPressed, isNull);

      await tapKey(tester, 'addPhoto');
      expect(key('pickedPhoto'), findsNothing);
      await tapKey(tester, 'savePhoto');
      expect(find.byType(EditPhotoPage), findsOneWidget);
      await tapKey(tester, 'choosePhoto');
      expect(key('pickedPhoto'), findsOneWidget);
      await tapKey(tester, 'pose_side');
      await tester.ensureVisible(key('savePhoto'));
      await tester.tap(key('savePhoto'));
      await tester.tap(key('savePhoto'));
      await until(tester, () => photos.photos.isNotEmpty);

      expect(picker.asked, 1);
      final photo = photos.photos.single;
      expect(photo.pose, 'side');
      expect(photo.takenOn, Date(year: 2026, month: 6, day: 20));
      expect(find.text('June 2026'), findsOneWidget);
      expect(find.text('Side\nJun 20, 2026'), findsOneWidget);
    });
  });

  testWidgets('a typed pose is kept, a known word is the known pose',
      (tester) async {
    await run(() async {
      FileSelectorPlatform.instance = _Picker(aPickedPhoto().path);
      for (final (text, pose) in [
        (' Left arm ', 'Left arm'),
        ('back', 'back')
      ]) {
        await show(tester, const PhotosPage());
        await tapKey(tester, 'addPhoto');
        await tapKey(tester, 'choosePhoto');
        await tester.enterText(key('ownPose'), text);
        await save(tester);
        expect(photos.photos.map((it) => it.pose), contains(pose));
      }
      await tapKey(tester, 'addPhoto');
      expect(key('pose_Left arm'), findsOneWidget);
    });
  });

  testWidgets('before the day begins at four it is already the new day',
      (tester) async {
    await withClock(Clock.fixed(DateTime(2026, 6, 20, 1)), () async {
      FileSelectorPlatform.instance = _Picker(aPickedPhoto().path);
      await show(tester, const PhotosPage());
      await tapKey(tester, 'addPhoto');
      await tapKey(tester, 'choosePhoto');
      await save(tester);

      expect(photos.photos.single.takenOn, Date(year: 2026, month: 6, day: 20));
    });
  });

  testWidgets('a day that has not come yet is not saved', (tester) async {
    await run(() async {
      await fill(tester);
      await show(tester, EditPhotoPage(photo: aPhoto(1, 21, month: 6)));
      await tapKey(tester, 'savePhoto');
      expect(photos.photoById(1)!.takenOn.month, 3);

      await show(tester, EditPhotoPage(photo: aPhoto(1, 20, month: 6)));
      await save(tester);
      expect(photos.photoById(1)!.takenOn.month, 6);
    });
  });

  testWidgets('choosing again deletes the first copy', (tester) async {
    await run(() async {
      final cache = (await tester.runAsync(getTemporaryDirectory))!.path;
      final copies = [
        for (final name in ['first', 'second'])
          File('$cache/$name.jpg')..writeAsBytesSync(plainJpeg),
      ];
      await show(tester, const EditPhotoPage());
      for (final copy in copies) {
        FileSelectorPlatform.instance = _Picker(copy.path);
        await tapKey(tester, 'choosePhoto');
      }

      expect(copies.map((it) => it.existsSync()), [false, true]);
    });
  });

  testWidgets('what is no photo is said and not saved', (tester) async {
    await run(() async {
      FileSelectorPlatform.instance =
          _Picker(aPickedPhoto(content: 'text'.codeUnits).path);
      await show(tester, const EditPhotoPage());
      await tapKey(tester, 'choosePhoto');
      await save(tester);

      expect(
          find.text("Nikki can't read this file as a photo."), findsOneWidget);
      expect(photos.photos, isEmpty);
    });
  });

  testWidgets('the copy in the cache goes, saved or not', (tester) async {
    await run(() async {
      for (final saves in [true, false]) {
        final copy = await tester.runAsync(() async =>
            File('${(await getTemporaryDirectory()).path}/copy.jpg')
              ..writeAsBytesSync(jpegWithSecrets()));
        FileSelectorPlatform.instance = _Picker(copy!.path);
        await show(tester, const PhotosPage());
        await tapKey(tester, 'addPhoto');
        await tapKey(tester, 'choosePhoto');
        expect(copy.existsSync(), isTrue);
        if (saves) {
          await save(tester);
        } else {
          await tester.tap(find.byType(CloseButton));
          await flush(tester);
        }
        await until(tester, () => !copy.existsSync());
        expect(copy.existsSync(), isFalse, reason: 'saves $saves');
      }
      expect(photos.photos, hasLength(1));
    });
  });

  testWidgets('photos stand by month and can be shown by pose', (tester) async {
    await run(() async {
      await fill(tester);
      await show(tester, const PhotosPage());
      for (final month in ['June 2026', 'May 2026', 'March 2026']) {
        expect(find.text(month), findsOneWidget);
      }

      await tapKey(tester, 'showPose_side');

      expect(find.text('June 2026'), findsOneWidget);
      expect(find.text('May 2026'), findsNothing);
      expect(key('photo_4'), findsOneWidget);
      expect(key('photo_3'), findsNothing);
    });
  });

  testWidgets('a screen reader says pose and date of every photo',
      (tester) async {
    await run(() async {
      final semantics = tester.ensureSemantics();
      await fill(tester);
      await show(tester, const PhotosPage());
      expect(
          tester.getSemantics(key('photo_4')),
          isSemantics(
            label: 'Side, Jun 2, 2026',
            isImage: true,
            isButton: true,
            hasTapAction: true,
          ));
      await tapKey(tester, 'photo_4');
      expect(find.bySemanticsLabel('Side, Jun 2, 2026'), findsWidgets);
      expect(find.byTooltip('Delete'), findsOneWidget);

      await show(tester, const ComparePhotosPage());
      expect(find.bySemanticsLabel('Front, Mar 3, 2026'), findsOneWidget);
      expect(find.bySemanticsLabel('Front, Jun 2, 2026'), findsOneWidget);
      semantics.dispose();
    });
  });

  testWidgets('a photo is opened, changed and deleted', (tester) async {
    await run(() async {
      await fill(tester);
      await show(tester, const PhotosPage());
      final file = photos.fileOf(photos.photoById(2)!)!;
      await tapKey(tester, 'photo_2');
      expect(find.byType(InteractiveViewer), findsOneWidget);
      expect(
          find.ancestor(
              of: find.byType(InteractiveViewer),
              matching: find.byType(PrivateScreen)),
          findsOneWidget);
      await tapKey(tester, 'editPhoto');
      expect(key('choosePhoto'), findsNothing);
      await tapKey(tester, 'pose_back');
      await save(tester);
      expect(find.text('Back, May 14, 2026'), findsOneWidget);

      await tapKey(tester, 'deletePhoto');
      await tapKey(tester, 'confirmDeleteConfirmButton');
      await until(tester, () => !file.existsSync());

      expect(photos.photoById(2), isNull);
      expect(file.existsSync(), isFalse);
      expect(find.byType(InteractiveViewer), findsNothing);
      expect(find.text('May 2026'), findsNothing);
    });
  });

  testWidgets('two photos show their dates and the weight of the day',
      (tester) async {
    await run(() async {
      await fill(tester);
      await show(tester, const ComparePhotosPage());
      String weight(int side) =>
          tester.widget<Text>(key('comparedWeight_$side')).data!;

      expect(find.text('Mar 3, 2026'), findsOneWidget);
      expect(find.text('Jun 2, 2026'), findsOneWidget);
      expect(weight(0), contains('72.5'));
      expect(weight(1), 'No weight that day');
      final sides = [
        for (final image in find.byType(Image).evaluate())
          tester.getSize(find.byWidget(image.widget)).width,
      ];
      expect(sides, [205, 205]);

      await tapKey(tester, 'changePhoto_1');
      expect(
          find.ancestor(
              of: find.byType(PhotoGrid), matching: find.byType(PrivateScreen)),
          findsOneWidget);
      await tapKey(tester, 'photo_2');

      expect(find.text('May 14, 2026'), findsOneWidget);
      expect(find.text('Jun 2, 2026'), findsNothing);
    });
  });

  testWidgets('all photos go only after asking', (tester) async {
    await run(() async {
      await fill(tester);
      await show(tester, const PhotoSettingsPage());
      await tapKey(tester, 'deleteAllPhotos');
      expect(find.text('Delete all 4 photos?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await flush(tester);
      expect(photos.photos, hasLength(4));

      await tapKey(tester, 'deleteAllPhotos');
      await tapKey(tester, 'confirmDeleteConfirmButton');
      await until(tester, () => !tester.any(key('deleteAllPhotos')));

      expect(photos.photos, isEmpty);
      expect(await tester.runAsync(() => db.query('nikki_files')), isEmpty);
      expect(key('deleteAllPhotos'), findsNothing);
    });
  });

  testWidgets('backups and screenshots are off until switched on',
      (tester) async {
    await run(() async {
      await show(tester, const PhotoSettingsPage());
      expect(preferences.photosInBackups, isFalse);
      expect(preferences.allowsPhotoScreenshots, isFalse);
      expect(find.textContaining('Backups you already made keep them'),
          findsOneWidget);
      expect(find.textContaining('Whoever gets a backup can look at them'),
          findsOneWidget);

      await tapKey(tester, 'photosInBackups');
      await tapKey(tester, 'allowPhotoScreenshots');

      expect(preferences.photosInBackups, isTrue);
      expect(preferences.allowsPhotoScreenshots, isTrue);
    });
  });

  testWidgets('pages with photos hide themselves, and only those',
      (tester) async {
    await run(() async {
      await fill(tester);
      await show(
        tester,
        Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const PhotosPage())),
              child: const Text('open'),
            ),
          ),
        ),
      );
      expect(windows, isEmpty);

      await tester.tap(find.text('open'));
      await flush(tester);
      expect(windows.last, {'isPrivate': true, 'allowsScreenshots': false});
      await tapKey(tester, 'photo_2');
      await tester.tap(find.byType(CloseButton));
      await flush(tester);
      expect(windows.last['isPrivate'], isTrue);
      await tester.runAsync(() => preferences.setAllowsPhotoScreenshots(true));
      await flush(tester);
      expect(windows.last, {'isPrivate': true, 'allowsScreenshots': true});

      await tester.tap(find.byType(BackButton));
      await flush(tester);
      expect(windows.last['isPrivate'], isFalse);
    });
  });

  testWidgets('another tab is not hidden, and coming back hides first',
      (tester) async {
    await run(() async {
      final tab = ValueNotifier(1);
      addTearDown(tab.dispose);
      await show(
        tester,
        ValueListenableBuilder(
          valueListenable: tab,
          builder: (_, index, __) => IndexedStack(
            index: index,
            children: const [Text('home'), EditPhotoPage()],
          ),
        ),
      );
      await tester.enterText(key('ownPose'), 'Left arm');
      expect(windows.last['isPrivate'], isTrue);

      tab.value = 0;
      await flush(tester);
      expect(windows.last['isPrivate'], isFalse);

      final secured = Completer<void>();
      messenger.setMockMethodCallHandler(window, (call) async {
        windows.add(call.arguments as Map<Object?, Object?>);
        await secured.future;
        return null;
      });
      tab.value = 1;
      await flush(tester);
      expect(windows.last['isPrivate'], isTrue);
      expect(find.text('Left arm'), findsNothing);
      secured.complete();
      await flush(tester);
      expect(find.text('Left arm'), findsOneWidget);
    });
  });

  testWidgets('every page that shows a photo is private', (tester) async {
    await run(() async {
      await fill(tester);
      CameraPlatform.instance = _Camera('taken.jpg');
      final pages = {
        'photos': const PhotosPage(),
        'compare': const ComparePhotosPage(),
        'add': const EditPhotoPage(),
        'edit': EditPhotoPage(photo: photos.photos.first),
        'camera': CameraPage(choose: () async => null),
      };
      for (final MapEntry(key: name, value: page) in pages.entries) {
        windows.clear();
        await show(tester, page);
        expect(windows.last['isPrivate'], isTrue, reason: name);
        await tester.pumpWidget(const SizedBox());
        await flush(tester);
        expect(windows.last['isPrivate'], isFalse, reason: name);
      }
    });
  });

  testWidgets('no photo is drawn before the window is private', (tester) async {
    await run(() async {
      await fill(tester);
      tester.view.physicalSize = const Size(412, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(wrap(const PhotosPage()));

      expect(find.byType(Image), findsNothing);
      await flush(tester);
      expect(find.byType(Image), findsWidgets);
    });
  });

  group('the camera', () {
    Future<List<String?>> open(WidgetTester tester, {File? guide}) async {
      final taken = <String?>[];
      await show(
        tester,
        Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async =>
                  taken.add(await Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => CameraPage(
                  guide: guide,
                  choose: () async => 'chosen.jpg',
                ),
              ))),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await flush(tester);
      return taken;
    }

    testWidgets('shows the last photo as a guide and takes one',
        (tester) async {
      final camera = CameraPlatform.instance = _Camera('taken.jpg');
      final taken = await open(tester, guide: aPickedPhoto());
      double strength() => tester
          .widget<Opacity>(
              find.ancestor(of: key('guide'), matching: find.byType(Opacity)))
          .opacity;
      bool isFlipped() =>
          tester
              .widget<Transform>(find
                  .ancestor(of: key('guide'), matching: find.byType(Transform))
                  .first)
              .transform
              .entry(0, 0) <
          0;

      expect(camera.askedForAudio, isFalse);
      expect(strength(), 0.4);
      expect(isFlipped(), isFalse);
      await tester.drag(key('guideStrength'), const Offset(300, 0));
      await flush(tester);
      expect(strength(), 0.9);
      await tapKey(tester, 'switchCamera');
      expect(camera.disposed, [1]);
      expect(isFlipped(), isTrue);
      await tapKey(tester, 'toggleGuide');
      expect(key('guide'), findsNothing);

      await tapKey(tester, 'shutter');

      expect(taken, ['taken.jpg']);
      expect(camera.disposed, [1, 2]);
    });

    testWidgets('is let go while Nikki is away and comes back with it',
        (tester) async {
      const permissions =
          MethodChannel('flutter.baseflow.com/permissions/methods');
      messenger.setMockMethodCallHandler(permissions, (_) async => 1);
      addTearDown(() => messenger.setMockMethodCallHandler(permissions, null));
      final camera = CameraPlatform.instance = _Camera('taken.jpg');
      final taken = await open(tester);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await flush(tester);
      expect(camera.disposed, [1]);
      expect(key('shutter'), findsNothing);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await flush(tester);
      await tapKey(tester, 'shutter');
      expect(taken, ['taken.jpg']);
      expect(camera.disposed, [1, 2]);
    });

    testWidgets('is let go while somebody else is shown', (tester) async {
      final camera = CameraPlatform.instance = _Camera('taken.jpg');
      final isShown = ValueNotifier(true);
      addTearDown(isShown.dispose);
      await show(
        tester,
        ValueListenableBuilder(
          valueListenable: isShown,
          child: CameraPage(choose: () async => null),
          builder: (_, isShown, page) => IndexedStack(
            index: isShown ? 0 : 1,
            children: [page!, const SizedBox()],
          ),
        ),
      );
      await flush(tester);
      expect(key('shutter'), findsOneWidget);

      isShown.value = false;
      await flush(tester);
      expect(camera.disposed, [1]);

      isShown.value = true;
      await flush(tester);
      expect(key('shutter'), findsOneWidget);
      expect(camera.disposed, [1]);
    });

    testWidgets('is let go when Nikki went away while it started',
        (tester) async {
      final started = Completer<void>();
      final camera = CameraPlatform.instance =
          _Camera('taken.jpg', starting: started.future);
      await open(tester);
      addTearDown(() => tester.binding
          .handleAppLifecycleStateChanged(AppLifecycleState.resumed));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      expect(camera.disposed, isEmpty);

      started.complete();
      await flush(tester);

      expect(camera.disposed, [1]);
    });

    for (final (code, text, canOpenSettings) in [
      ('CameraAccessDenied', 'Nikki may not use the camera', true),
      ('other', 'The camera did not start', false),
    ]) {
      testWidgets('without it a photo is chosen: $code', (tester) async {
        CameraPlatform.instance = _Camera('taken.jpg', problem: code);
        final taken = await open(tester);

        expect(find.textContaining(text), findsOneWidget);
        expect(key('openAppSettings'),
            canOpenSettings ? findsOneWidget : findsNothing);
        await tapKey(tester, 'chooseInstead');

        expect(taken, ['chosen.jpg']);
      });
    }
  });

  for (final language in ['en', 'de']) {
    testWidgets('every page fits, $language', (tester) async {
      await run(() async {
        LocaleSettings.setLocaleRawSync(language);
        await fill(tester);
        await tester.runAsync(() => photos.add(
            aPhoto(5, 1, pose: 'Linker Oberarm von hinten angespannt'),
            path: aPickedPhoto().path));
        await tester.runAsync(() async {
          final store = await FileStore.open(db);
          final file = (await store.files(holder: FileHolder.photo))
              .firstWhere((it) => it.holderId == 3);
          store.on(file).deleteSync();
          await photos.fetchPhotos();
        });
        addTearDown(tester.view.reset);
        tester.view.devicePixelRatio = 1;
        for (final (name, page, problem)
            in <(String, Widget Function(), String?)>[
          ('photos', () => const PhotosPage(), null),
          ('compare', () => const ComparePhotosPage(), null),
          ('add', () => const EditPhotoPage(), null),
          ('edit', () => EditPhotoPage(photo: photos.photos.last), null),
          ('settings', () => const PhotoSettingsPage(), null),
          (
            'camera',
            () => CameraPage(guide: aPickedPhoto(), choose: () async => null),
            null
          ),
          (
            'denied',
            () => CameraPage(choose: () async => null),
            'CameraAccessDenied'
          ),
        ]) {
          CameraPlatform.instance = _Camera('taken.jpg', problem: problem);
          for (final width in [320.0, 412.0]) {
            for (final scale in [1.0, 2.0]) {
              tester.view.physicalSize = Size(width, 800);
              await tester.pumpWidget(const SizedBox());
              await tester.pumpWidget(wrap(
                page(),
                textScale: scale,
                language: language,
                brightness: scale == 1 ? Brightness.light : Brightness.dark,
              ));
              for (var i = 0; i < 6; i++) {
                await tester.runAsync(() =>
                    Future<void>.delayed(const Duration(milliseconds: 3)));
                await tester.pump(const Duration(milliseconds: 60));
              }
              expect(tester.takeException(), isNull,
                  reason: '$name, $width dp, scale $scale');
              final scrollable = find.byType(Scrollable);
              if (tester.any(scrollable)) {
                await tester.drag(scrollable.first, const Offset(0, -5000),
                    warnIfMissed: false);
                await tester.pump(const Duration(seconds: 1));
                expect(tester.takeException(), isNull,
                    reason: '$name at its end, $width dp, scale $scale');
              }
            }
          }
        }
      });
    });
  }
}

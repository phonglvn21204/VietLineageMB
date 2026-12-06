import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vietlineage_mobile/application/common/paged_controller.dart';
import 'package:vietlineage_mobile/application/member_tools/member_tools_controller.dart';
import 'package:vietlineage_mobile/application/member_tools/restoration_controller.dart';
import 'package:vietlineage_mobile/domain/models/page_data.dart';
import 'package:vietlineage_mobile/domain/models/restoration.dart';
import 'package:vietlineage_mobile/domain/repositories/member_tools_repository.dart';
import 'package:vietlineage_mobile/presentation/heritage/screens/create_album_screen.dart';
import 'package:vietlineage_mobile/presentation/heritage/screens/member_library_screen.dart';
import 'package:vietlineage_mobile/presentation/heritage/screens/photo_restoration_screen.dart';
import 'package:vietlineage_mobile/presentation/heritage/screens/restoration_job_screen.dart';
import 'package:vietlineage_mobile/presentation/heritage/screens/public_library_screen.dart';
import 'package:vietlineage_mobile/shared_ui/constants/app_assets.dart';
import 'package:vietlineage_mobile/shared_ui/constants/app_strings.dart';

void main() {
  setUp(() {
    final views = TestWidgetsFlutterBinding.instance.platformDispatcher.views;
    final view = views.single;
    view.physicalSize = const Size(390, 844);
    view.devicePixelRatio = 1;
    addTearDown(view.resetPhysicalSize);
    addTearDown(view.resetDevicePixelRatio);
  });
  testWidgets('member can open an album with an unavailable photo',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: MemberLibraryScreen(
        tools: MemberToolsController(7, _RestorationFixture()),
        canCreateAlbum: () async => false,
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.albumCreate), findsNothing);
    expect(find.text(AppStrings.restorePhoto), findsNothing);
    await tester.tap(find.text('Album test'));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.mediaUnavailable), findsOneWidget);
    expect(find.byTooltip(AppStrings.mediaAddPhoto), findsOneWidget);
  });
  testWidgets('validates the album name then returns the saved album',
      (tester) async {
    final fixture = _RestorationFixture();
    final tools = MemberToolsController(7, fixture);
    ClanAlbum? saved;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
          body: Builder(
              builder: (context) => TextButton(
                    onPressed: () async {
                      saved = await Navigator.of(context)
                          .push<ClanAlbum>(MaterialPageRoute(
                        builder: (_) => CreateAlbumScreen(tools: tools),
                      ));
                    },
                    child: const Text('Open'),
                  ))),
    ));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, AppStrings.albumCreate));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.albumNameRequired), findsOneWidget);
    expect(saved, isNull);
    await tester.enterText(find.byType(TextFormField).first, 'Ảnh gia đình');
    await tester.tap(find.widgetWithText(FilledButton, AppStrings.albumCreate));
    await tester.pumpAndSettle();
    expect(saved?.name, 'Ảnh gia đình');
  });

  testWidgets('guest opens a public album and views the photo full screen',
      (tester) async {
    const photo = NetworkImage('https://storage.example.test/photo.jpg');
    final cache = PaintingBinding.instance.imageCache;
    cache.putIfAbsent(
      photo,
      () => const ExactAssetImage(AppAssets.templePhoto)
          .resolve(ImageConfiguration.empty)
          .completer!,
    );
    addTearDown(() => cache.evict(photo));
    await tester.pumpWidget(MaterialApp(
      home: PublicLibraryScreen(
        albums: () => PagedController<PublicAlbum>((_) async => const PageData(
            [(id: 7, name: 'Album công khai', description: null)],
            last: true))
          ..start(),
        openAlbum: (id) {
          expect(id, 7);
          return PagedController<ClanMedia>((_) async => PageData([
                (
                  id: 12,
                  caption: 'Ảnh đã chia sẻ',
                  isImage: true,
                  url: Uri.parse(photo.url)
                ),
                (
                  id: 13,
                  caption: 'Ảnh tiếp theo trong album',
                  isImage: true,
                  url: Uri.parse(photo.url)
                ),
              ], last: true))
            ..start();
        },
      ),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, 'Album công khai'));
    await tester.pumpAndSettle();
    expect(find.byTooltip(AppStrings.mediaAddPhoto), findsNothing);
    await tester.tap(find.text('Ảnh đã chia sẻ'));
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsOneWidget);
    expect(find.text(AppStrings.galleryPosition(1, 2)), findsOneWidget);
    await tester.fling(find.byType(PageView), const Offset(-350, 0), 800);
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.galleryPosition(2, 2)), findsOneWidget);
    expect(find.text('Ảnh tiếp theo trong album'), findsOneWidget);
  });

  testWidgets('shows quota and the reason a restoration failed',
      (tester) async {
    final controller = RestorationController(7, _RestorationFixture());
    await tester.pumpWidget(MaterialApp(
      home: PhotoRestorationScreen(
          controller: controller,
          usage: const (limit: 3, consumed: 2, reserved: 1, remaining: 0)),
    ));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.restorationRemaining(0)), findsOneWidget);
    expect(find.text(AppStrings.restorationQuota(3, 2, 1)), findsOneWidget);
    await tester.tap(find.text(AppStrings.restorationChoosePhoto));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.restorationNoQuota), findsOneWidget);
    expect(
      tester
          .widget<OutlinedButton>(find.widgetWithText(
              OutlinedButton, AppStrings.restorationChoosePhoto))
          .onPressed,
      isNotNull,
    );
    expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, AppStrings.startRestoration),
            )
            .onPressed,
        isNull);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lượt phục hồi #12'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Lượt phục hồi #12'), findsOneWidget);
    expect(find.text(AppStrings.restorationStatus('FAILED')), findsOneWidget);
    expect(
        find.text(
            AppStrings.restorationFailure('FAILED', 'PROVIDER_NO_IMAGE')!),
        findsOneWidget);
  });

  testWidgets('pending restoration requires confirmation before cancellation',
      (tester) async {
    final fixture = _RestorationFixture(status: 'PENDING');
    await tester.pumpWidget(MaterialApp(
      home: RestorationJobScreen(
        controller: RestorationController(7, fixture),
        initial: fixture.current,
      ),
    ));
    await tester.pumpAndSettle();
    await tester.tap(
        find.widgetWithText(OutlinedButton, AppStrings.restorationCancelJob));
    await tester.pumpAndSettle();
    expect(fixture.cancelledVersion, isNull);
    await tester.tap(
        find.widgetWithText(FilledButton, AppStrings.restorationCancelJob));
    await tester.pumpAndSettle();
    expect(fixture.cancelledVersion, 1);
    expect(
        find.text(AppStrings.restorationStatus('CANCELLED')), findsOneWidget);
  });
}

class _RestorationFixture implements MemberToolsRepository {
  _RestorationFixture({this.status = 'FAILED'});

  String status;
  int? cancelledVersion;

  @override
  Future<bool> canRestore(int clanId) async => false;

  @override
  Future<PageData<ClanAlbum>> albums(
      int clanId, int page, String keyword) async {
    return const PageData([
      (id: 1, name: 'Album test', description: null, count: 1, cover: null),
    ], last: true);
  }

  @override
  Future<PageData<ClanMedia>> albumMedia(
      int clanId, int albumId, int page) async {
    return const PageData([
      (id: 1, caption: null, isImage: true, url: null),
    ], last: true);
  }

  @override
  Future<ClanAlbum> createAlbum(int clanId, AlbumInput input) async => (
        id: 99,
        name: input.name,
        description: input.description,
        count: 0,
        cover: null
      );

  static const RestorationJob _failed = (
    id: 12,
    version: 1,
    status: 'FAILED',
    errorCode: 'PROVIDER_NO_IMAGE',
    hasResult: false,
  );

  RestorationJob get current => (
        id: _failed.id,
        version: cancelledVersion == null ? 1 : 2,
        status: status,
        errorCode: status == 'FAILED' ? _failed.errorCode : null,
        hasResult: false,
      );

  @override
  Future<PageData<RestorationJob>> restorationJobs(int clanId, int page,
          {RestorationFilter? filter}) async =>
      PageData([current], last: true);

  @override
  Future<RestorationJob> restorationJob(int clanId, int id) async => current;

  @override
  Future<RestorationJob> cancelRestoration(
      int clanId, RestorationJob job) async {
    cancelledVersion = job.version;
    status = 'CANCELLED';
    return current;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

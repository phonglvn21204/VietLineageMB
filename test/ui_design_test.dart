import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vietlineage_mobile/domain/models/clan.dart';
import 'package:vietlineage_mobile/domain/models/clan_event.dart';
import 'package:vietlineage_mobile/domain/models/event_detail.dart';
import 'package:vietlineage_mobile/presentation/clans/widgets/clan_card.dart';
import 'package:vietlineage_mobile/presentation/events/widgets/event_card.dart';
import 'package:vietlineage_mobile/shared_ui/constants/app_assets.dart';
import 'package:vietlineage_mobile/shared_ui/constants/app_colors.dart';
import 'package:vietlineage_mobile/shared_ui/constants/app_strings.dart';
import 'package:vietlineage_mobile/shared_ui/theme/app_theme.dart';

void main() {
  test('web theme and logo are bundled', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final theme = appTheme();
    expect(theme.colorScheme.primary, AppColors.green);
    expect(theme.scaffoldBackgroundColor, AppColors.paper);
    expect(theme.textTheme.bodyMedium?.fontFamily, AppAssets.fontFamily);
    final logo = await rootBundle.load(AppAssets.brandLogo);
    expect(logo.lengthInBytes, greaterThan(0));
  });

  for (final width in [320.0, 393.0]) {
    for (final scale in [1.0, 2.5]) {
      testWidgets('clan and event cards at $width dp, scale $scale',
          (tester) async {
        tester.view.physicalSize = Size(width, 568);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        var openedClan = false;
        const name = 'Dòng họ Nguyễn Văn — Kết nối nhiều thế hệ';
        const event = EventDetail(
          summary: ClanEvent(
            id: 1,
            clanId: 7,
            name: 'Lễ tưởng niệm tổ tiên và gặp mặt con cháu dòng họ',
            status: 'PUBLISHED',
            startTime: '2026-12-05T08:00:00',
          ),
          version: 1,
          type: 'MEMORIAL',
        );
        await tester.pumpWidget(MaterialApp(
          theme: appTheme(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: Scaffold(
            body: ListView(children: [
              ClanCard(
                clan: const Clan(id: 7, name: name),
                onTap: () => openedClan = true,
              ),
              EventCard(
                event: event,
                placeName: 'Nhà thờ tổ dòng họ Nguyễn Văn',
                onTap: () {},
              ),
            ]),
          ),
        ));
        final open = find.widgetWithText(FilledButton, AppStrings.openClan);
        await tester.ensureVisible(open);
        await tester.pumpAndSettle();
        expect(open.hitTestable(), findsOneWidget);
        await tester.tap(open);
        await tester.pumpAndSettle();
        expect(openedClan, isTrue);
        await tester.scrollUntilVisible(find.text(event.name), 100);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text(AppStrings.memorial), findsOneWidget);
      });
    }
  }
}

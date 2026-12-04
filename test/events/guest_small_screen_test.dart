import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:vietlineage_mobile/application/events/guest_events_controller.dart';
import 'package:vietlineage_mobile/domain/failure.dart';
import 'package:vietlineage_mobile/domain/models/guest_event.dart';
import 'package:vietlineage_mobile/domain/repositories/guest_event_repository.dart';
import 'package:vietlineage_mobile/presentation/events/screens/guest_events_screen.dart';
import 'package:vietlineage_mobile/shared_ui/constants/app_strings.dart';

class GuestDeniedRepo implements GuestEventRepository {
  @override
  Future<List<GuestEvent>> events(String slug, {WebsiteGrant? grant}) async =>
    throw const GuestAccessDenied(AppStrings.guestDenied);
  @override
  Future<WebsiteGrant> exchange(String slug, String code) async =>
    throw const AppFailure(AppStrings.invalidGuestCode);
}

void main() {
  testWidgets('guest code form remains usable at 320dp', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final controller = GuestEventsController('ho-dang', GuestDeniedRepo());
    addTearDown(controller.dispose);
    await controller.open();
    await tester.pumpWidget(ChangeNotifierProvider.value(value: controller,
      child: const MaterialApp(home: GuestEventsScreen())));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.guestAccessCode), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

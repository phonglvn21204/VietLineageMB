import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vietlineage_mobile/application/member_tools/member_tools_controller.dart';
import 'package:vietlineage_mobile/data/repositories/rest_member_tools_repository.dart';
import 'package:vietlineage_mobile/presentation/feedback/screens/member_reports_screen.dart';
import 'package:vietlineage_mobile/shared_ui/constants/app_strings.dart';

import 'support/stub_api.dart';

void main() {
  testWidgets('inaccessible website is explained without opening report form',
      (tester) async {
    final requests = <RequestOptions>[];
    final api = await stubApi(requests, (r) {
      if (r.path.contains('/website')) return const StubReply(404);
      return const StubReply(200, data: {'content': [], 'last': true});
    });
    await tester.pumpWidget(MaterialApp(
        home: MemberReportsScreen(
      tools: MemberToolsController(7, RestMemberToolsRepository(api)),
    )));
    await tester.pumpAndSettle();
    final button = find.widgetWithText(FilledButton, AppStrings.sendFeedback);
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.reportTargetUnavailable), findsOneWidget);
    expect(find.byType(TextFormField), findsNothing);
    expect(requests.where((r) => r.method == 'POST'), isEmpty);
  });

  testWidgets(
      'actual member report route keeps form on 404 and retries same request',
      (tester) async {
    final requests = <RequestOptions>[];
    var sent = false;
    var attempts = 0;
    const receipt = {
      'id': 13,
      'status': 'PENDING',
      'submittedAt': '2026-12-06T09:00:00',
    };
    final api = await stubApi(requests, (r) {
      if (r.path == '/clans/7/website') {
        return const StubReply(200, data: {'id': 5});
      }
      if (r.path == '/clans/7/reports') {
        attempts++;
        if (attempts == 1) {
          return const StubReply(404, errorCode: 'RESOURCE_NOT_FOUND');
        }
        sent = true;
        return const StubReply(201, data: receipt);
      }
      return StubReply(200, data: {
        'content': [if (sent) receipt],
        'last': true,
      });
    });
    await tester.pumpWidget(MaterialApp(
        home: MemberReportsScreen(
      tools: MemberToolsController(7, RestMemberToolsRepository(api)),
    )));
    await tester.pumpAndSettle();
    final button = find.widgetWithText(FilledButton, AppStrings.sendFeedback);
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    await tester.enterText(
        find.byType(TextFormField), 'Nội dung phản ánh kiểm thử');
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.reportTargetUnavailable), findsOneWidget);
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
    final posts = requests.where((r) => r.method == 'POST').toList();
    expect(posts, hasLength(2));
    expect(posts.first.data['requestId'], posts.last.data['requestId']);
    expect(find.text(AppStrings.reportNumber(13)), findsOneWidget);
  });
}

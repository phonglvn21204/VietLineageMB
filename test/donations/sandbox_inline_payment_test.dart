import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vietlineage_mobile/domain/models/donation.dart';
import 'package:vietlineage_mobile/domain/models/donation_operation.dart';
import 'package:vietlineage_mobile/domain/models/donation_sandbox.dart';
import 'package:vietlineage_mobile/domain/models/page_data.dart';
import 'package:vietlineage_mobile/domain/repositories/donation_repository.dart';
import 'package:vietlineage_mobile/presentation/donations/screens/donation_detail_screen.dart';
import 'package:vietlineage_mobile/presentation/donations/widgets/payment_instructions.dart';
import 'package:vietlineage_mobile/presentation/donations/widgets/sandbox_payment_form.dart';
import 'package:vietlineage_mobile/shared_ui/constants/app_strings.dart';
import 'sandbox_qa_regression_test.dart' show FakeSandboxRepository, donation;

class _PaymentRepo extends FakeSandboxRepository {
  _PaymentRepo() {
    current = donation(status: 'PENDING');
  }
  bool enabled = true, expired = false, failLookup = false, uncertain = false;
  int viewer = 5, capabilityReads = 0, ownerReads = 0, refundReads = 0;
  final senders = <String>[];
  final versions = <int>[];

  @override
  int get userId => viewer;
  @override
  Future<bool> isOwner() async {
    ownerReads++;
    return false;
  }

  @override
  Future<PageData<RefundRequest>> refunds(int id, int page) async {
    refundReads++;
    return const PageData([], last: true);
  }

  @override
  Future<PageData<DonationEntry>> history(int id, int page) async =>
      const PageData([], last: true);
  @override
  Future<DonationInstructions> instructions(int id) async =>
      DonationInstructions(
        snapshotId: 1,
        bankSource: 'Test',
        accountNumber: '0000123456',
        holderName: 'Test',
        verificationBasis: 'SANDBOX',
        paymentCode: 'TEST001',
        transferContent: 'TEST001',
        amount: current.declaredAmount,
        qrUri: Uri.parse('https://example.invalid/qr.png'),
        expiresAt: DateTime.now().add(Duration(minutes: expired ? -1 : 30)),
      );
  @override
  Future<SandboxState> sandboxPayment(Donation value) async {
    capabilityReads++;
    if (failLookup) {
      throw const DonationWriteFailure(DonationWriteProblem.rejected);
    }
    return SandboxState(enabled: enabled, attempts: List.of(attempts));
  }

  @override
  Future<void> simulatePayment(Donation value, String sender) async {
    senders.add(sender);
    versions.add(value.version);
    if (uncertain) {
      throw const DonationWriteFailure(DonationWriteProblem.unresolved);
    }
    attempts.add(SandboxAttempt(
        id: 1, amount: value.declaredAmount, status: 'SUBMITTED'));
  }
}

Future<void> _open(WidgetTester tester, _PaymentRepo repo) async {
  await tester.pumpWidget(
      MaterialApp(home: DonationDetailScreen(repository: repo, id: 8)));
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String text) async {
  final target = find.text(text);
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> _enter(WidgetTester tester, String sender) async {
  final field = find.descendant(
      of: find.byType(SandboxPaymentForm), matching: find.byType(TextField));
  await tester.ensureVisible(field);
  await tester.pumpAndSettle();
  await tester.enterText(field, sender);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('donor sends from detail below QR; no refund or owner calls',
      (tester) async {
    final repo = _PaymentRepo();
    await _open(tester, repo);
    expect(find.byType(PaymentInstructions), findsOneWidget);
    expect(find.text(AppStrings.sandboxQuickPayment), findsOneWidget);
    expect(
        tester.getTopLeft(find.byType(SandboxPaymentForm)).dy,
        greaterThanOrEqualTo(
            tester.getBottomLeft(find.byType(PaymentInstructions)).dy));
    await _enter(tester, '123');
    await _tap(tester, AppStrings.sandboxQuickSubmit);
    expect(find.text(AppStrings.sandboxSenderInvalid), findsOneWidget);
    expect(repo.senders, isEmpty);
    await _enter(tester, '0000123456');
    await _tap(tester, AppStrings.sandboxQuickSubmit);
    expect(repo.senders, ['0000123456']);
    expect(repo.versions, [3]);
    expect(find.text(AppStrings.sandboxAwaiting), findsOneWidget);
    expect(find.text(AppStrings.sandboxQuickSubmit), findsNothing);
    expect(repo.current.pending, isTrue);
    expect(repo.ownerReads, 0);
    expect(repo.refundReads, 0);
    await _tap(tester, AppStrings.sandboxCheckStatus);
    expect(repo.senders, hasLength(1));
    repo.current = donation(version: 4, status: 'SUCCESS');
    await _tap(tester, AppStrings.sandboxCheckStatus);
    expect(find.byType(SandboxPaymentForm), findsNothing);
    expect(repo.senders, hasLength(1));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('LIVE and non-donor never get the Sandbox form', (tester) async {
    final live = _PaymentRepo()..enabled = false;
    await _open(tester, live);
    expect(find.text(AppStrings.sandboxQuickSubmit), findsNothing);
    expect(find.text(AppStrings.sandboxQuickPayment), findsNothing);
    expect(live.senders, isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
    final other = _PaymentRepo()..viewer = 6;
    await _open(tester, other);
    expect(find.byType(SandboxPaymentForm), findsNothing);
    expect(other.capabilityReads, 0);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('expired code cannot submit', (tester) async {
    final repo = _PaymentRepo()..expired = true;
    await _open(tester, repo);
    expect(find.text(AppStrings.sandboxExpired), findsOneWidget);
    expect(find.text(AppStrings.sandboxQuickSubmit), findsNothing);
    expect(repo.senders, isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('existing attempt or uncertain request blocks duplicate send',
      (tester) async {
    final repo = _PaymentRepo()..uncertain = true;
    await _open(tester, repo);
    await _enter(tester, '0000123456');
    await _tap(tester, AppStrings.sandboxQuickSubmit);
    expect(find.text(AppStrings.sandboxAwaiting), findsOneWidget);
    expect(find.text(AppStrings.sandboxQuickSubmit), findsNothing);
    expect(repo.senders, hasLength(1));
    await _tap(tester, AppStrings.sandboxCheckStatus);
    expect(repo.senders, hasLength(1));
    expect(find.text(AppStrings.sandboxQuickSubmit), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    final existing = _PaymentRepo()
      ..attempts
          .add(const SandboxAttempt(id: 1, amount: 100, status: 'UNKNOWN'));
    await _open(tester, existing);
    expect(find.text(AppStrings.sandboxAwaiting), findsOneWidget);
    expect(find.text(AppStrings.sandboxQuickSubmit), findsNothing);
    expect(existing.senders, isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('capability error is retryable without allowing a payment',
      (tester) async {
    final repo = _PaymentRepo()..failLookup = true;
    await _open(tester, repo);
    expect(find.text(AppStrings.sandboxQuickSubmit), findsNothing);
    expect(find.text(AppStrings.sandboxCheckStatus), findsOneWidget);
    repo.failLookup = false;
    await _tap(tester, AppStrings.sandboxCheckStatus);
    expect(find.text(AppStrings.sandboxQuickSubmit), findsOneWidget);
    expect(repo.senders, isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}

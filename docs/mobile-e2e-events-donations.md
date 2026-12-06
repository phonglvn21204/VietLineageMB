# Events and donation E2E acceptance

Base: main 57a3a6a60bc6503820eae05e5f4ab806f77ba90e (PR #15).
No code from other branches. No production writes.

## Automated fixture coverage

- test/events/event_publish_member_flow_test.dart: real Mobile auth repository,
  event form, REST repository, calendar and detail controllers, member
  permissions and Vietnam wall-clock formatting; intercepts all HTTP.
- test/donations/donation_sandbox_payment_flow_test.dart: real Mobile REST
  repository, idempotency guard, transfer-instructions mapper and operations
  controller; fixture switches from SUBMITTED to CONFIRMED and SUCCESS,
  rejects a second initiation, owner reads a single ledger record twice.
- Each test has isolated in-memory state and a 30-second test timeout.
  Fixture tokens and passwords are deliberately fictitious; no network calls.

These are API fixture flow tests, not device E2E. The event screen navigation
and physical gesture path, QR image rendering, real login for donations,
server authorization, provider callback, and backend duplicate delivery
are NOT verified. The fixture ledger response is authored by the test; it
cannot prove database uniqueness. Blocking a second client initiation is
not equivalent to replaying a provider transaction.

## Reproduce

Use Flutter 3.29.3 (Dart 3.7.2) as pinned in flutter-check.yml.

```sh
flutter pub get
dart format --output=none --set-exit-if-changed test/events/event_publish_member_flow_test.dart test/donations/donation_sandbox_payment_flow_test.dart
flutter analyze
flutter test test/events/event_publish_member_flow_test.dart test/donations/donation_sandbox_payment_flow_test.dart
flutter test
```

Strict existing CI is unchanged. Local SDK, ADB, emulator and staging
credentials are absent in the web environment; no local execution.

## Android + staging acceptance (pending; manual runbook)

Do not run against production. Prepare an isolated test clan with an owner
and a normal member, a dedicated open campaign with a linked SePay Sandbox
account, and a test sender account. Confirm the sandbox is enabled on the
server before any simulation. Do not put credentials in source, command
history, screenshots or logs. Enter test credentials interactively.

Start a device with the existing native runner:
```sh
flutter devices
flutter run -d <android-emulator-id> --dart-define=API_BASE_URL=https://<test-origin>
```

1. Owner logs in, selects the test clan, creates a uniquely named OTHER
   event using a future Vietnam-local date and a known time, publishes,
   records returned ID/name/time/status, then logs out.
2. Member logs in, selects the same clan, opens the corresponding month/day,
   checks name, time and phase; opens detail and verifies the returned ID.
   Confirm create/edit/publish/cancel/delete/reminder management is absent
   and backend denies unauthorized writes. Do not mutate other test data.
3. Member opens the dedicated OPEN campaign, enters a fresh amount, submits
   once and verifies PENDING plus matching QR/transfer code and amount.
   Record donation ID without logging bank credentials.
4. Use the app-supported donor Sandbox payment action only after GET
   /donations/{id}/sandbox-payments reports enabled and SANDBOX. Use the
   sandbox sender account; never pay the QR through real banking.
   POST uses expectedVersion and Idempotency-Key. Wait for provider
   reconciliation; Check/reload until attempt CONFIRMED and donation SUCCESS,
   or fail after a 120-second deadline (poll every 2 seconds, no mutation retry).
5. Owner logs in and reads all ledger pages; count exactly one matching
   donation ID and confirmed amount. If the provider officially supports
   replay of the same transaction, use that mechanism and verify the count
   and amount remain unchanged. Otherwise mark provider replay not tested.
6. Record device/SDK, backend revision, run identifier, elapsed time, results
   and any failures without credentials. Clean up only the dedicated test
   data via supported administrative operations.

No integration_test dependency or runner is added in this fixture-only
change. Implement and execute the Android automation when the staging
configuration, provisioned identities and emulator are available.

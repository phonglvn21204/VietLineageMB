# Mobile integration QA — 2026-12-06

Base Mobile 5fd6410, BE bf4e967 (PR #32). Work on fix/mobile-full-integration-qa only. Never write production or use real bank transactions; do not store credentials, OTPs, signed URLs, tokens or photos in logs or Git.

## Local Android setup

- Run an isolated backend/database on 8080 (ensure it is not connected to production Neon). Verify active profile and Flyway target; for postgres-donation-local use V35, not the older pinned target 34, when appropriate for that migration lineage.
- Configure real email delivery or a test mail sink and stable OTP_PEPPER on that test BE. New codes must be requested from the same environment that verifies them. A generic 200 on forgot/resend is not proof of mail delivery.
- Configure STORAGE_S3_PRESIGNER_ENDPOINT and STORAGE_PUBLIC_BASE_URL to URLs accessible by the Android emulator. For a local MinIO on port 19000, use http://10.0.2.2:19000 in returned URLs and in the mobile allowlist. Do not rewrite a signed URL host after signing. For R2/S3 use the exact HTTPS presigner origin and a valid public URL.
- Run: flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080 --dart-define=STORAGE_ALLOWED_ORIGINS=http://10.0.2.2:19000
- For Google Android, create an Android OAuth client for com.vietlineage.vietlineage_mobile and the signing certificate SHA-1 of the actual APK. Use the Web OAuth client ID matching BE GOOGLE_CLIENT_ID as mobile --dart-define=GOOGLE_CLIENT_ID=... . No client secret on mobile. Google Play Services required. iOS/web native OAuth not enabled in this pass. CI release compilation uses existing debug signing; configure distribution signing separately.

## Automated validation

- Standard CI: format, analyze, flutter test --coverage (LCOV artifact), Android debug and release compile check.
- Integration test uses actual Mobile REST adapters and two distinct pre-provisioned test accounts on Android; no mocks. It is opt-in, local origin only, and does not create donations or modify business data.
- Example in PowerShell, with test-only variables already set:
  `flutter test integration_test/live_backend_smoke_test.dart -d emulator-5554 --dart-define=API_BASE_URL=http://10.0.2.2:8080 --dart-define=QA_ISOLATED=true --dart-define=QA_OWNER_EMAIL=$env:QA_OWNER_EMAIL --dart-define=QA_OWNER_PASSWORD=$env:QA_OWNER_PASSWORD --dart-define=QA_MEMBER_EMAIL=$env:QA_MEMBER_EMAIL --dart-define=QA_MEMBER_PASSWORD=$env:QA_MEMBER_PASSWORD --dart-define=QA_CLAN_ID=$env:QA_CLAN_ID --dart-define=QA_EVENT_ID=$env:QA_EVENT_ID`
- Credentials are compiled into the test runner only. Use disposable credentials, do not distribute the test APK, remove it after testing. Seed one published event in the selected test clan; use member with active membership and readable resources.
- This smoke test does not validate the Android UI, external email/SMS/Google providers or SePay. Those still require device testing and real service configuration.

## Required acceptance cases (record PASS/FAIL/BLOCKED with sanitized evidence)

| Flow | Preconditions and expected result |
| --- | --- |
| Registration & email verification | New test email, valid password; register 201, receive current code, verify, log in. Duplicate email handled without exposing account details. Wrong/expired/reused OTP rejected. |
| Forgot password | Request code from same BE; correct code, new password, old password fails; resend cooldown; invalid OTP blocked. |
| Google | Account chooser, cancellation, new account, existing-account conflict requires password confirmation, wrong password denied, sign out and repeat. |
| Profile/phone | Upload JPG/PNG/WebP <=5 MB, PUT signed storage then PATCH /users/me; read back and restart app. Invalid image/expired ticket/foreign origin blocked. SMS OTP only on test numbers and configured test provider. |
| Join clan | Owner invites test member; accept, decline and invalid/expired code; check clan list reload and cross-clan denial. |
| Genealogy | Read tree, graph, search Vietnamese, member detail/kinship/evidence, missing/private member and unrelated clan denial. |
| Events | Owner creates and publishes test event; member sees it in calendar and list; reminder, directions, IN_APP notification, guest permissions. |
| Finance | Create/approve/open test plan; revise quantity and cost, append item without changing IDs, reject under-spend, set/clear collection deadline, check scheduler close and settlement blockers. Verify Flyway migration and ledger; no fake receipts. |
| Donations | Sandbox campaign and linked account; member contributes using real Sandbox provider, verify webhook/polling, notice and ledger exactly once, duplicate/conflict/late/mismatch, refund and close. No LIVE money. |
| Library/restoration | Album creation, upload/readback/public selection, invalid/expired signed URL; AI quota, queued/failed/success/cancel with test provider. |
| Reports | Active member with published readable website: preflight content access, submit, stable request ID on retry, read own status; reviewer concludes on web; unavailable/foreign target fails without leaking existence. Owner preflight allows existing draft website only if BE authorizes the read. |
| Resilience | Airplane mode, slow response, expired tokens, cross-account/clan switch, double taps, process restart, 320dp and 2.5 text scale. |
| APK | Build debug and release; install on emulator/physical Android, verify API origin and HTTPS, Google SHA-1 matches actual signing key. |

Do not label acceptance complete until evidence exists. CI tests use fixtures/stubs except the opt-in live suite. Production deployment has not been changed.

## Storage / OAuth launch profiles (no secrets)

Use `flutter run --dart-define-from-file=config/local.example.json` after verifying the local presigner/public URL really use `http://10.0.2.2:19000`. Copy the example to an untracked file to set the real Google Web client ID and exact Storage origins. For deploy use HTTPS only; replace the example storage origin with the actual presigner origin before use. Do not rewrite a signed URL. Origin errors are distinct from expired avatar tickets, rejected signed PUTs and network failures. Verify with real BE and storage before declaring fixed.

### Default Docker MinIO and Android

BE `4261789` compose.yaml uses localhost:19000 in both signed URLs and public image URLs, with the storage service bound to Windows loopback. Keep the signed host unchanged. For an emulator on port 8080:

```powershell
adb devices
adb -s emulator-5554 reverse tcp:19000 tcp:19000
flutter run -d emulator-5554 --dart-define-from-file=config/local.example.json
```

Replace emulator-5554 with the device ID. For a USB phone, also run `adb -s DEVICE reverse tcp:8080 tcp:8080` and use `config/local-usb.example.json`. This only works while connected; a standalone APK must use the deployed HTTPS API and the exact deployed HTTPS storage origin. If BE uses another port or presigner, align both the backend and configuration rather than editing signed URLs. Never commit real keys or signed URL query strings. Test select/upload/save/read after restart; use fresh tickets. No successful live upload has yet been verified on the user's device.

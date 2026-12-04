# Mobile — donation and event finance
Static source reconciliation, not live verification. Mobile 2d6d368211735a07d2b3bcf13cf5b81980de7b5f; BE 44effb825d810b9de4e583f7a28c64be4db0b352; Web 9bb65a5101bfa88aac91c7a76ce09d26b3c4bb32. BE controller/DTO/service source overrides older docs. Routes relative to /api/v1, JWT for all client routes. No provider callbacks from Mobile.

| Screen / operation | Route | Authority | Version / state |
|---|---|---|---|
| Campaign list/detail/summary | GET /clans/{c}/donation-campaigns[/{id}[/summary]] | owner or ACTIVE member | DRAFT/OPEN/CLOSED/CANCELLED; server visibility |
| Create donation | POST /clans/{c}/donation-campaigns/{id}/donations | active donor | OPEN; expectedCampaignVersion + expectedFundAccountVersion, key |
| Payment/detail | GET /donations/{id}, /transfer-instructions | donor or owner for detail; instructions donor only | PENDING instructions, deadline Vietnam time, SUCCESS only from BE |
| Mine/history | GET /donations/me, /donations/{id}/history | caller; donor/owner for history | origin LEGACY_UNRECONCILED vs MVP_RECORDED; refundState separate |
| Campaign management | POST/PATCH campaign collection/item; POST item/open, close, cancel | owner | expectedVersion; expectedFundAccountVersion when selecting account; financePlanId/budgetRevision from BE |
| Funds | GET/POST /clans/{c}/fund-accounts; PATCH item | owner | expectedVersion on PATCH |
| Bank Hub | GET /clans/{c}/bank-hub, /accounts; POST /link-tokens, /accounts/{id}/refresh | owner | status/account version, hosted flow; do not assume LIVE |
| Refunds | GET/POST /donations/{id}/refund-requests; POST /{child}/review, withdraw, release, transfers | donor request/withdraw; owner review/release/record | expectedVersion donation + expectedRequestVersion on child commands; key |
| Donation proof | POST /donations/{id}/receipt-uploads or proof-uploads, /{ticket}/finalize; GET receipts/proofs/{proof}/download | donor receipt, owner proof | expectedVersion; reserve, signed PUT, finalize; purpose + child scope |
| Notices | GET /donations/notifications, /unread-count; POST /{id}/read | own account | separate notice model |
| Finance plan | GET/POST/PUT /clans/{c}/events/{e}/finance/plan; POST /plan/actions | owner mutation, authorized member reads | plan expectedVersion; DRAFT→APPROVED→FUNDRAISING→CLOSED→SETTLED |
| Cash | GET/POST finance/cash-contributions; GET /me or /{id}; POST /{id}/actions | owner writes, own member receipts | create uses plan version, actions use cash version; PENDING/CONFIRMED |
| Expense | GET/POST finance/expenses; GET/PUT /{id}; POST /{id}/actions | owner writes, server-authorized reads | create plan version, update/actions expense version; DRAFT/SUBMITTED/APPROVED/PAID |
| Report, books | GET finance/report, /entries, /contributions, /history | BE checks role | authoritative totals, environment, snapshot |
| Finance proofs | POST finance/proof-uploads, /{ticketId}/finalize; GET finance/proofs/{proofId}/download | owner, authorized download | exact resource and purpose; no Bearer on signed storage |

Finance commands use key and return acknowledgement (resourceType/id/resultVersion/state), then GET. Proof reserve/finalize do not have command replay semantics. All monetary writes whole VND up to 999999999999; no optimistic money totals. DateTime business fields use Vietnam time without offset; hosted/proof Instant uses offset. Verify bank/refund/proof validators before implementing remaining writes.

Phase 1 targets member campaign list/detail/summary/create, payment, history, navigation. Later operations above are contract inventory, not implemented by this commit. Campaign summary values are recorded funds, not bank balance. QR allowlist https://vietqr.app/img; no token/header sent. Persist only SHA-256 fingerprint and random key in secure storage, scoped by account/clan/campaign; unknown outcome locks different body; explicit version conflict requires review. No production writes/test credentials in repo.

## Implementation and verification status

Implemented: campaign and member donation reads/create, payment instructions and history, Bank Hub status/accounts/hosted link/refresh, event finance plan/report/own cash/expense reads. Backend permission and totals remain authoritative. Other rows above describe the pinned contract only, not implemented client operations. No production or staging transaction executed.

Verified member phase commit c315f7b: [CI 47395374563](https://github.com/phonglvn21204/VietLineageMB/actions/runs/47395374563), strict format/analyze/79 tests/build/upload all pass. [APK](https://github.com/phonglvn21204/VietLineageMB/actions/runs/47395374563/artifacts/15873721020). Latest implementation commit 87e2423fc312f97faa08927ca0d1b7abb44b4e37: [CI 47397020272](https://github.com/phonglvn21204/VietLineageMB/actions/runs/47397020272), pending at documentation time. The APK above is not from the latest implementation. Tests are fixture-based, not live financial verification. Secure replay guard retains key and fingerprint but not body; on process restart mismatching body is blocked until reconciliation. Remaining owner/refund/proof/notification/finance writes and on-device smoke verification must be completed before production readiness.

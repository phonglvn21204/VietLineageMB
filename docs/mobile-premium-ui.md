# Mobile Premium Heritage UI — 06/12/2026

## Scope

Base main: `9ec579f7d6bba06a575c9927cac9a763b290b081`.
Branch: `codex/mobile-premium-ui`. Reference: 10 supplied PNG mockups, and
Web `yakimo123/VietLineage---FrontEnd/src/shared/styles/tokens.css`.
The mockups were reviewed visually; none is used as an app background or
as production data. Existing bundled logo, font and illustrations are reused.

## Initial implementation (not final acceptance)

| Screen | Changes |
| --- | --- |
| Login | Larger house-photo banner when screen/keyboard allows; form card padding. |
| Clan selection | Forest-green branded header and banyan card avatar. |
| Home | Temple-image gradient, adaptive two-column bento for four main shortcuts; existing secondary shortcuts and change-clan action retained. |
| Genealogy | Illustrated header and clearer tree title/icon; still a paged list. |
| Events | Traditional red date badge, gold selected-day and today indicator. |
| Event detail | Green title card with existing date and status badges. |
| Donations | Highlight actual recorded amount with existing not-bank-balance notice. |
| Finance | Highlight actual plan budget and reported balance, no formula changes. |
| Library | Forest-green shared heading and neutral icon when no album cover exists. |
| Profile | Forest-green profile card, gold avatar placeholder, red logout action. |

Shared changes: AppSizes radius/control radius and adaptive bento tokens,
AppTheme card elevation and forest/gold navigation theme, HeritageBento and
HeritageBentoTile, WorkspaceHeading, and optional prominent DonationAmount.
All existing navigation destinations remain unchanged (four workspace tabs).
No new dependency or API contract, controller, repository, auth, permissions,
payment/reconciliation/refund or workflow changes.

## Remaining work

This is a first visual pass, not pixel-matched implementation of every mockup.
Further refinement is needed for hero composition, full event calendar and
detail layout, campaign progress/status, finance management and dashboards,
paged album grid, profile decoration, and all secondary screen-specific
layouts (including splash, Bank Hub, forms, proof, notifications, feedback,
restoration, dialogs and loading/empty/error states). Shared theme applies
where consumed, but does not constitute individual screen redesign.
Animation/skeleton and device accessibility acceptance remain outstanding.

No fabricated graph, clan/member statistics, Google login, registration,
attendance action, profile editing, album cover or financial data was added
from mockups. Existing actual features remain the authority.

## Verification

Added `test/heritage_bento_test.dart` for responsive layout and callback.
No local Flutter/Dart SDK, emulator, or direct Git network in this execution
environment. Changes were pushed using GitHub; local pub get, formatter,
analyze, tests, APK build, smoke, screenshots and live role/financial
regression are not run. Existing strict CI workflow is unchanged; push CI
for code commit `7e518b0` was queued at the time of this note.
Do not treat this branch as ready to merge before strict format, analyze,
all tests, APK and Android/device QA pass.

No PR, main push, merge or Web/BE changes.

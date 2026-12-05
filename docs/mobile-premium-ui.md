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

## Second visual pass — 06/12/2026

Continued from `d7e2f5e` on the same isolated branch in response to feedback
that the initial visual treatment was not close enough to the supplied images.

- Shared: reusable illustrated HeritageHero, HeritageBrand, HeritageSectionTitle,
  cream/gold gradient tiles, stronger card hierarchy and rounded floating
  navigation container (same four real destinations).
- Home: full illustrated welcome hero, authenticated account greeting when
  available, separate current-clan card, equal-height two-column feature tiles
  with muted ornament, existing shortcuts and routes retained.
- Login: dark brand strip, large house illustration, cream rounded form panel,
  existing login and guest link behavior. Banner hidden when the keyboard opens.
- Clan: centered banyan illustration, larger clan avatar and cream/gold cards.
- Genealogy: illustrated heading, existing paginated family tree list only.
- Events: illustrated heading, green selected dates with contrasting markers,
  adaptive horizontal event cards, illustrated event-detail header.
- Donations: illustrated heading, green/gold recorded-total emphasis and rounded
  gold progress indicator. No changes to calculated amounts or payment state.
- Finance: illustrated plan/report headings; existing event-scoped figures,
  tabs, owner actions and calculations remain authoritative.
- Library: adaptive paginated two-column album layout using actual covers or
  neutral placeholders; one column at large text sizes; search/load-more
  and restoration entry retained.
- Profile: photo cover, overlapping avatar placeholder, real account name/email,
  separate existing logout control, subtle decorative illustration.

No additional graph, statistics, attendance, account editing, bank balance,
or mock data were introduced. Home does not synthesize an upcoming-event list.
Existing assets are used as decoration, not as clan-specific photos.

Added `test/heritage_paged_grid_test.dart` for responsive layout and load-more;
existing bento test remains. Initial CI run 47549261857 failed on formatting.
A temporary separate read-only diagnostic (run 47550920995, Flutter 3.29.3)
provided exact formatting diffs, applied only to the changed UI files.
The diagnostic workflow was then removed; original strict workflow unchanged.
CI for cleanup commit `341fb47` was in progress at check. No local Flutter
SDK, emulator or direct Git network; device screenshots and acceptance are
still pending. Mockup visual parity is not verified. Secondary screen-specific
redesign, detailed decorative artwork and animation remain follow-up work.

## Donation and finance polish — 06/12/2026

Addressed the reported crowded shortcut layout, inconsistent cash-flow colors,
and donation notification inbox:

- Dedicated owner-only management panel: full-width create campaign CTA, two
  rows of paired shortcuts (fund accounts, bank transactions, SePay, donation
  ledger); one column at narrow widths or enlarged text. Summary is shown
  first, and campaign/personal filters are separate from owner actions.
- `MoneyDirection` explicitly describes display semantics. Recorded income,
  confirmed receipts and returned expenses are green; paid expenses and
  recorded refunds are red. Bank transactions use credit/debit direction,
  balances and net totals use their sign; pending/unknown amounts stay neutral.
  Display formatting and business calculations are unchanged.
- Donation notifications now have an unread-count header, separate filters,
  dated status cards and existing mark-read/detail/refresh actions.
- Added `test/donation_premium_ui_test.dart` for management action layout and
  callbacks, and semantic amount colors. No API or permission changes.

The previous UI run 47551136494 passed formatting but failed analyze on
one prefer_const_constructors lint in family_trees_screen.dart; corrected
that lint in this pass. Device visual verification remains outstanding.

# Match HR — design system: «بطاقة الدوام» (the time card)

The app is a printed attendance card lying on a desk. Everything an employee
does is either *printed* on the card (headings, rules, labels) or *stamped* on
it (times, amounts, approvals). This document is the source of truth for the
Flutter implementation in `lib/utils/theme.dart` and `lib/widgets/paper.dart`.

## Who and what

- **Users:** employees of companies running ERPNext/HRMS, Arabic first (RTL),
  English second. One hand, often standing, often in a hurry at the door.
- **Primary job:** stamp in / out with location, see this week's hours, see
  what is waiting for a manager's signature.
- **Secondary jobs:** month calendar, requests (leave, expense, advance,
  overtime), payslip, account.

## Signature move

A real punch card. Ruled table rows with times stamped in Courier Prime, a
round rubber stamp to check in and out, and statuses as rotated bordered
stamps (موافق، مرفوض، إجازة، مدفوع). A request waiting for approval is a
dotted signature line with the approver's name in amber ink. Spend boldness
only here; everything else is quiet.

## Colour

All colours come from `PaperColors` (`Paper.of(context)`); never hard-code hex
in a screen.

| Token | Light | Dark | Use |
|---|---|---|---|
| desk | #E6EBEF | #0E1A26 | scaffold behind sheets |
| sheet | #FFFFFF | #15263A | the card |
| edge | #C9D3DC | #2A3F57 | 1px sheet border |
| ink | #0F2438 | #E6EDF3 | body text, active tab |
| muted | #4F6072 | #9AABBD | secondary text |
| faint | #7A8B9C | #7D8FA3 | placeholders, empty slots |
| print | #0277BD | #4FABE6 | printed headings, labels, rules, actions |
| rule | print @ 22% | print @ 28% | ruled lines inside a sheet |
| stamp | #173F8A | #9DB8F2 | stamped times and amounts |
| approve | #3F7A12 | #9BCB6B | approved / paid stamps, success |
| reject | #B3261E | #F08A80 | rejected / leave stamps, errors |
| pending | #8A5600 | #E8B04B | signature line, late |
| highlight | #FFF3BF | #3A3418 | today's row (highlighter) |
| field | #F3F6F8 | #1B2F45 | text field fill |

Brand sky #03A9F4 and green #8BC34A are decorative only (logo, splash), never
text: they fail contrast on white.

## Type

- **IBM Plex Sans Arabic** for all UI text, both languages.
  Page title 28/700 · sheet title 18–21/700 · body 15–17 · printed label
  12–13/700 in `print` · caption 13 · minimum 11.
- **Courier Prime 700** only for stamped values: times, amounts, counts,
  document numbers (`Paper.stamp()`, `StampText`). Never for labels, buttons
  or navigation. Falls back to Plex for Arabic letters and ₪.
- Digits are Latin (0-9) in both languages, as on printed cards.

## Shape

- Sheets: radius 3, 1px `edge`, no shadow.
- Buttons: radius 4, height 52 (primary filled `print`), secondary 1.5px
  outline. Bottom sheets: radius 14 top.
- Sheet header: 1.5px `print` rule under the title (`SheetHeader`).
- Text fields: filled `field`, 2px ink underline, no box.

## Components (`lib/widgets/paper.dart`)

PaperSheet · SheetHeader · PageTitle · PrintLabel · SectionTitle · StampText ·
InkStamp · SignatureLine · DottedLine · DashedBox · LeaderRow · DateBoxes ·
TickBox / TickRow · RubberStampButton · MonthSwitcher · SheetList /
SheetListTile · GroupCaption · CountBadge · PaperEmpty · PaperLoading ·
LineIcon (+ LineIcons) · PaperTabBar · FilterTabs (underlined tabs on the
desk) · RuledRow (a row with a ruled bottom edge) · MetaText · FactBlock
(printed label over a value).

`RequestRow` (`lib/widgets/request_row.dart`) prints any request with its
signature line or stamp; the requests tab, advances and overtime slips share
it.

### Figures without charts

Numbers are printed, not charted. Totals use dotted `LeaderRow`s; a series
over time is a ruled tally: one row per month, a flat ink bar (no radius,
no gradient) and the stamped value at the end (overtime by month, net pay,
leave used). No pie or donut charts.

`StatusBadge` (common_widgets) prints a document status as an `InkStamp`.

## Navigation

Five tabs: البطاقة · الشهر · طلباتي · الراتب · حسابي (hidden sections in
Settings drop their tab). `PaperTabBar` adapts:

- **iOS:** index-card tabs hanging from a 1.5px ink rule; the active tab is a
  white tab with ink sides and rounded bottom corners.
- **Android:** Material 3 `NavigationBar`, ink pill indicator.

Native back gesture, native date picker, native switches per platform.

Pushed screens (tasks, notifications, shifts, directory, overtime,
advances, reports, settings) use the desk-coloured app bar with a centred
title; their content is sheets on the desk. Sign-in and licence screens are
one sheet under the logo, no app bar.

## Appearance

Settings → المظهر: مثل الهاتف (default) / فاتح / داكن, stored as
`theme_mode` by `SettingsProvider` and applied in `main.dart`.

## Platform rules

- Touch targets ≥ 44pt (iOS) / 48dp (Android).
- Respect safe areas; content starts below the status bar.
- Respect text scaling: layouts are tested at 1.3×; the stamp label scales to
  fit its ring.
- Respect reduced motion (the NFC pulse stops).
- RTL first: use `EdgeInsetsDirectional`, `BorderDirectional`,
  `AlignmentDirectional`; chevrons use the auto-mirroring Material icons.
  Latin names inside Arabic lines are wrapped in Unicode isolates.

## Copy

Plain Levantine-leaning Arabic, short, active: «اختم الخروج», «طلب جديد»,
«إرسال النموذج». An action keeps its name through the flow (send form →
"أُرسل طلب الإجازة"). Empty states say what is missing and what to do.

## Slop audit — do not

- No card kit: no rounded white cards with soft shadows, no icon tiles, no
  gradient headers, no pills.
- No hero metric (big number + small label + chart) on the card screen.
- No Courier in buttons, nav or labels; no all-caps labels.
- No colour-only status: every status is also a word.

## Verifying

`test/timecard_screens_test.dart` renders every tab against a fake server in
Arabic/English, light/dark, iOS/Android, 360pt and 1.3× text, and fails on
any layout error. See the header of that file for running it with the real
fonts and writing screenshots.

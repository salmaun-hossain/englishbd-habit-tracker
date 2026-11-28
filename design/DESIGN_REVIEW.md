# APP-004 founder design review — version 1

Status: **DESIGN_APPROVAL_REQUIRED**. This is a Flutter UI prototype, not a production habit tracker. The screens contain fictional examples and do not save habits. Purchases, ads, reminders, analytics and persistence are not connected. The widget image is an in-app visual mockup, not a real Android launcher widget.

## Concepts

All concepts use the EnglishBD Theme A foundation and the same sample screen flows. They are visual variants, not three independently engineered products.

- **A — Daily productivity:** neutral surfaces, teal actions and a straightforward habit list. [Six actual Android screenshots](concepts/concept-a/overview.png).
- **B — Wellness and progress:** learner-blue header panels, a softer visual character and teal actions. [Six actual Android screenshots](concepts/concept-b/overview.png).
- **C — Compact dashboard:** smaller headers, denser habit rows and shorter daily overview. [Six actual Android screenshots](concepts/concept-c/overview.png).

**Recommended: B**, because the blue from the EnglishBD learner palette adds distinction while preserving the shared teal action color and a calm, readable hierarchy. The variants deliberately use the same UI patterns; larger structural changes can be made if the founder prefers.

## Recommended design — actual Android emulator screenshots

[View all 16 screens](review/v1/overview.png)

1. [Home — light](review/v1/01-home-light.png)
2. [Home — dark](review/v1/02-home-dark.png)
3. [Create habit](review/v1/03-create-habit.png)
4. [Habit templates](review/v1/04-habit-templates.png)
5. [Habit details](review/v1/05-habit-details.png)
6. [Daily check-in](review/v1/06-daily-check-in.png)
7. [Weekly calendar](review/v1/07-weekly-calendar.png)
8. [Monthly calendar](review/v1/08-monthly-calendar.png)
9. [Progress dashboard](review/v1/09-progress-dashboard.png)
10. [Streak heatmap](review/v1/10-streak-heatmap.png)
11. [Reminder settings](review/v1/11-reminder-settings.png)
12. [Widget visual preview](review/v1/12-home-screen-widget.png)
13. [Premium paywall](review/v1/13-premium-paywall.png)
14. [Settings](review/v1/14-settings.png)
15. [Empty state](review/v1/15-empty-state.png)
16. [Error state](review/v1/16-error-state.png)

## Evidence and boundaries

Captured from the debug Flutter app on an Android API 36 emulator; these are not generated marketing mockups. The three variants and their screens were tested at 360 × 800 logical pixels with 1.25× text, and a basic navigation test passed. `flutter analyze` passed. The screenshots are scrollable mobile screens; content below the fold is not clipped by the app. Screen reader testing, real launcher widget behavior, localized prices, reminder permission behavior, animations, production records and all purchase flows remain to be built and tested after approval.

The founder may approve B, choose A or C, or request revisions. No full functional implementation or production submission may begin before explicit design approval.

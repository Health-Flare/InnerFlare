# Changelog

User-facing changes to **Inner Flare** that haven't shipped yet.

Format: [Keep a Changelog 1.1.0](https://keepachangelog.com/en/1.1.0/).
Versions follow [Semantic Versioning 2.0.0](https://semver.org/spec/v2.0.0.html).

<!--
How to use this file
====================

1. Every PR with a user-visible change adds a line under `## [Unreleased]`
   in the matching subsection (Added, Changed, Deprecated, Removed, Fixed,
   Security). Past tense, plain language, no PR numbers in the text.
   Copy rules from docs/marketing/README.md apply: no medical or diagnostic
   claims, no em dashes.

2. When cutting a release (docs/deployment/release-process.md, step 3),
   write `docs/deployment/release-notes/vX.Y.Z.md` from these entries, then
   rename `## [Unreleased]` to `## [X.Y.Z] - YYYY-MM-DD` and add a fresh,
   empty `## [Unreleased]` above it.

Releases up to 1.3.0 are documented in docs/deployment/release-notes/.
From 1.4.0 on, each release also has a section below.
-->

## [Unreleased]

### Changed
- Smoothed the flame in the app icon and logo, so it reads as a flame and not a drop.

### Fixed
- The dark app icon on iPhone and iPad now uses the system's own dark background instead of a second one of its own.

### Security
- The app switcher no longer shows a preview of your data, Android blocks screenshots and screen recording of the app, the lock screen now hides the screen underneath from screen readers and keyboards, "Immediately" locks as soon as you leave the app, Auto-lock starts at 1 minute on new installs (if you already have the app, yours stays as it is), and choosing Never shows a warning.
- On iPhone and Android 11 or later, the key that unlocks your data is now held by your phone's own secure storage and only released after your face, fingerprint, or screen lock, so skipping the app's prompt no longer opens your data. Your existing key is moved over the first time you unlock, and kept where it was if that move doesn't finish. On a phone with no screen lock, the unlock screen, dashboard and Settings now say that anyone holding it can open Inner Flare.
- Settings has a new "Erase all data" option. After you unlock with Face ID, fingerprint or your passcode and confirm, it deletes the key that unlocks your data, then your logged days, symptoms, notes and settings, and any backup files left over from exporting, and the app starts over as if just installed. Backups you've already exported aren't affected.

## [1.5.1] - 2026-11-20

### Fixed
- Fixed the Android app icon showing blank on the home screen and app
  drawer after the 1.5.0 brand update. The adaptive icon was missing its
  background and foreground layers.

## [1.5.0] - 2026-11-17

### Changed
- Updated the app's look to Health Flare's brand v2.0: a warmer rose colour
  palette, a new app icon, and Fraunces and DM Sans as the new display and
  interface typefaces.

## [1.4.0] - 2026-10-25

### Added
- A "Period day" switch on the log screen lets you decide whether a day counts as a period day, whatever flow you logged. Turn it on for spotting that you know is the start of your period, or for a day you didn't pick a flow. Turn it off for bleeding that isn't a period; the flow is kept and still shows on the calendar, but it's left out of cycle lengths and predictions. "Work it out from flow" goes back to the app's rule.

### Changed
- Cycle length trend cards now show only as many recent cycles as fit: up to 12 bars or 24 points on a line, fewer on a half-width card. A note under the chart says how many are shown, and tapping the card still lists every cycle.
- Period starts are now worked out from your whole log, so the order you log days in no longer matters. Day 1 of a cycle is the first day of light, medium or heavy flow. Spotting can lead into a period but doesn't start one, and a single day with no flow inside a period doesn't split it. "How estimates work" explains the rule and its sources.

### Fixed
- Logging a day before an existing period, or clearing flow from a day, no longer leaves an extra or missing period start.
- One-off spotting and single forgotten days inside a period no longer create short 1 to 3 day "cycles" that pulled averages down and could mark your cycles as irregular.
- "Days since last period", counted from the end of your period, no longer stops at a single day you didn't log.
- With more than 6 cycles logged, Insights now says the average is based on your last 6 cycles. It used to give the total number of cycles, though only the last 6 were used.

Some cycle lengths, averages and predictions may change after this update, usually by a day.

### Security
- Backups are now encrypted by default. Turning encryption off shows a warning that anyone with the file can read it. The backup file is deleted once the share sheet is done with it on phones, and leftover backups from older versions are cleared when the app starts. File names and contents no longer say which app made them, and error messages no longer show technical details. Backups from older versions still import.

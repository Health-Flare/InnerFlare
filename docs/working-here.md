# Working in this repo

What you need to make a change here without someone looking over your
shoulder. For people and for coding agents, whichever tool you use.
[CLAUDE.md](../CLAUDE.md) covers the architecture and the encryption design.

## Setup and checks

```bash
flutter pub get
./scripts/setup_git_hooks.sh   # once per clone
bash scripts/verify.sh         # the checks CI runs, in one command
```

Run `flutter pub get` before `dart format`. Without the packages the
formatter uses other defaults and rewrites files you didn't touch.

CI also builds a release APK and checks its permissions. That's slow, so
`verify.sh` leaves it to CI.

## Before you write code

1. **Look for work that already exists.** Check issues with `--state all`,
   open branches, and the code itself (grep for the UI text and model
   fields). Older issues are often half done, or describe something that
   shipped since. If the issue is wrong, say so in the PR.
2. **Work in a worktree off fresh main**, not in someone's checkout:

   ```bash
   git fetch origin
   git worktree add ../<repo>-wt/<issue>-<slug> -b feature/<issue>-<slug> origin/main
   ```

3. **Read how a sibling feature does it** and extend the shared piece. A
   rule that decides something (upcoming, overdue, active) lives in one
   function that every screen and export calls. Grep for other places that
   work it out again.

## Specs decide what gets built

`docs/features/*.feature` is the source of truth. Order of work: scenario,
failing test, code.

- **Tag every scenario you add or change `@unverified`**, on the line above
  `Scenario:`. It means no person has agreed to it yet.
  `bash scripts/unverified_specs.sh` lists them.
- **Only build from scenarios without the tag.** If the ones you need are
  tagged, stop and list them (file and name) with a recommendation for any
  open decision.
- **Only a maintainer's agreement removes a tag.** An agent never removes
  one because its tests pass.
- Each Gherkin step is one line. A wrapped step is a parse error.

## Tests

- Watch each test fail for the right reason before writing the code: the
  missing behaviour, not a compile or setup error.
- To check that a guard test works, break the code and see it fail. Restore
  from a copy; `git checkout <file>` also drops your uncommitted work.
- Pass "now" in. Never call `DateTime.now()` inside a rule under test.
- Don't open a real database inside a `testWidgets` body. It hangs with no
  output. Open it in `setUp`.
- `dateOnly()` returns UTC midnight. Compare with `DateTime.utc(...)`.
- Close every test database. In-memory ones share a path, so an open one is
  reused by the next test, rows included.
- Lifecycle tests send the full sequence (inactive, hidden, paused, and
  back). Skipping a step trips an assertion in Flutter.

## Running the app

Use an iOS simulator or an Android emulator. The encrypted database doesn't
open on macOS. Never clear an app's data folder to get a clean screen.

Key storage, biometric prompts and the app switcher can't be unit tested.
List the device checks still to do in the PR.

## People's data

This is someone's health history, often the only copy.

- **No path may lose data.** Do a multi-step change in one transaction. If a
  precondition fails, throw before writing anything.
- **Say what will be lost before it happens**, in a dialog with Cancel.
- **An error message must be true.** If it says "your data is still here",
  test that the data still opens after that failure.
- **Store readings as entered.** Convert units only for display.
- **The person has the final say** over anything the app works out. Keep
  the rule as the default and store their override, not a derived value.
- **Never apply someone else's delete silently.** A delete arriving from a
  backup merge or another device is a question, and the default is keep.
- **A new stored field has to survive a backup.** Carry it through export,
  "replace" and "merge" imports, and test the round trip.
- **Never make a new database key when the database file exists.** Throw
  instead. A new key can't open the old file.
- **Delete a key last.** Write the new copy, read it back, compare, and only
  then delete the old one. Test a failure at every step.

## Changing what's stored

1. Bump `schemaVersion` and add an `if (oldVersion < N)` step that is safe to
   run twice. Add the column to the `CREATE` statement too.
2. Carry it through `backup_data.dart` (a missing key reads as null) and the
   importer's merge.
3. Test the upgrade from the old shape.

## Health claims

Any general medical statement needs a source in
`lib/core/citations/medical_sources.dart` in the same PR, checked against
the source's own text. Apple rejects the app without them.

## Changelog

A change people will notice adds a line under `## [Unreleased]` in
[CHANGELOG.md](../CHANGELOG.md): past tense, plain language, no PR numbers.

## Pull requests

- One change per PR. Aim for under about 400 lines, not counting tests and
  generated code. PRs over 1,000 lines have sat for months.
- The body says what changes for the person using the app, the design choice
  and why, the tests added, what you ran, and **what you did not check**
  (device behaviour, usually).
- Say `Closes #N` only if the whole issue is done, otherwise `Part of #N`.
- Don't force-push a branch someone else may have. Fetch first, then add a
  commit or merge main in.
- **After merging main into an old branch, run the checks again.** "No
  conflicts" only means the text merged. It doesn't mean the branch still
  compiles, and a changelog line can land under a version that has already
  shipped.
- Agents open draft PRs. A person merges and releases.
- Rerun a failed check once. If it fails again, or fails on an unrelated PR,
  it's a bug on main and gets its own PR.

## Security problems

Don't open a public issue. Email the address in
[CONTRIBUTING.md](../CONTRIBUTING.md).

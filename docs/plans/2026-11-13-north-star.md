# Privra: North Star and the road to 10/10

Written 2026-11-13 from a review of the code, `README.md`, `PLAN.md` and a conversation with the
owner. `PLAN.md` (June) stays as the implementation reference for the monitoring agents; this file
sets what the product is for and the order of work.

Read "Rules for agents" first, then take the first workstream whose "Done when" is not yet true.

## Why Privra exists (the owner's words, tidied)

Security updates arrive constantly. The owner's browser updates every two or three days and they
put it off, because restarting loses tabs and restoring them is painful. So they stay exposed
without knowing how serious any given update is. Privra should be the guardian that says, first
thing in the morning: "this app has a serious, known hole, update it today", and makes doing so
painless. Where an app is dangerous to keep using, it should say so plainly and press the point.
Everything stays on the Mac.

## North Star

**Days the owner spends running an app with a serious known vulnerability.** Target: under one.

Second measure: every warning Privra raises is one the owner agrees was worth the interruption.

## What 10/10 looks like: three scenarios

1. **Morning brief.** One notification, at most once a day: which apps need updating today and
   why, in one sentence each, ranked by seriousness. Nothing if nothing is serious.
2. **Painless update.** For the browser: Privra confirms the tabs will come back (session restore
   is on, the session file is present), then walks the update. Afterwards it confirms the new
   version and that the windows returned.
3. **Who is using what.** The existing vision: a clear view of which apps use the camera,
   microphone, location, files and network, with anything unusual called out.

## Where Privra is today (purpose score: 3/10)

True today:
- SwiftUI app with Dashboard, Apps, Permissions, Timeline, Network, Files and Settings.
- App inventory and a permissions scan that reads the system permissions database (needs Full
  Disk Access). A local knowledge graph in SwiftData. Template and on-device explainers.
- The README states the project is not a finished product.

Missing:
- **No update or vulnerability awareness at all.** Installed versions are read; nothing compares
  them with the latest version or with known vulnerabilities.
- **No guardian behaviour.** It does not run in the background, has no daily brief, and warns
  about nothing unprompted.
- **Never built here.** Agents so far had Command Line Tools only, so the app was checked by
  reading code, not by compiling. Two pull requests are open (hygiene, and a missing file in the
  target).
- Network and file monitoring are partial.

## Workstreams, in order

### 0. Make it build and run
- Merge or close the two open pull requests. Get a real build with Xcode on the owner's Mac, or
  make `swift build` and `swift test` pass on Command Line Tools and say exactly what that does
  not cover.
- **Done when:** the app launches, onboarding completes, and the inventory lists real apps.
- 2026-11-18: not done. Command Line Tools cannot compile the app. `swift test`
  without `SDKROOT` fails because MacOSX27.2 has no SwiftUI macros. With
  `SDKROOT` set to MacOSX26.sdk it fails because `SwiftDataMacros` is not in
  the Command Line Tools plugin path (`@Model` on `AppRecord`). The app was
  not launched. This is not a scoring point.
- 2026-11-29: still not done. No Xcode.app. `swift build` at the repo root
  failed: `SwiftUIMacros` plugin not found. `swift test` in `Matching/`
  passed (2 tests). The app was not launched.

### 1. Version truth
- For each installed app: installed version, latest available version, and where that came from.
  Use sources already on the Mac first (the App Store, the app's own update feed where it has
  one, Homebrew if installed). Check what is actually available before designing; do not assume
  an app's update mechanism.
- **Done when:** for the owner's ten most-used apps, installed and latest versions are correct,
  checked by hand.

### 2. Vulnerability awareness
- Match installed versions against public vulnerability data. Download public lists in bulk and
  match on the Mac. **Never send the list of installed apps anywhere.** Choose the sources by
  checking what is published and how reliable the version matching is; record the choice in an ADR.
- Rate each finding in plain words (for example: "being used by attackers now", "serious",
  "routine") and say what the rating is based on.
- **Done when:** a test fixture of old app versions yields the expected findings, with zero
  findings on current versions.
- 2026-11-18: the matcher in `Matching/` does that for a local fixture only.
  `fixture-old-build` is not a published advisory. No public source was chosen
  (see `docs/adr/0001-local-vulnerability-matcher.md`). The app does not call
  the matcher yet. Not a scoring point.

### 3. The guardian
- A background helper that checks daily and sends the morning brief (scenario 1). Quiet by
  default: one notification a day at most, nothing when nothing is serious.
- **Done when:** scenario 1 runs for seven days on the owner's Mac and every alert was judged
  worth it.

### 4. Painless update (scenario 2)
- Browser first. Verify that session restore is on and the session is saved before suggesting a
  restart; trigger the browser's own updater; confirm the result.
- **Done when:** the owner updates their browser through Privra three times without losing tabs.

### 5. Pressing the point
- For an app with a serious finding that is still open after a set time: stronger reminders, and
  a prompt when that app is launched. This is persuasion, not prevention.
- Blocking an app from running needs Apple's Endpoint Security entitlement, which Apple must
  grant. Treat real blocking as a later, separate decision for the owner.
- **Done when:** a launch-time prompt appears for a fixture app marked as seriously outdated.

### 6. Finish the watching (scenario 3)
- Complete the network and file monitors per `PLAN.md`, and add "unusual for this app" callouts.
- **Done when:** scenario 3 passes on the owner's Mac.

### 7. Feel
- Apply the Meridian design system throughout; motion, empty and loading states; a menu bar
  presence that shows one status at a glance.
- **Done when:** the owner accepts a screen recording of scenarios 1 and 2.

## Rules for agents

- Fully local. No telemetry. The app inventory, permissions and events never leave the Mac.
  Public data may be downloaded; nothing about this Mac is uploaded.
- Never claim an app is vulnerable without a matched version and a cited source. A wrong alarm
  costs trust that is hard to win back.
- Never update, quit or change another app without the owner's say-so each time.
- Follow the architecture constraints at the top of `PLAN.md`.
- State plainly what was compiled and run, and what was only read.

## Needs the owner

- A build on a Mac with Xcode, and the signing team in `project.yml`.
- Granting Full Disk Access, notifications and background running.
- The list of ten most-used apps for workstream 1.
- Judging each alert during the seven-day run.
- The decision on applying for the Endpoint Security entitlement.

## Scoring

One point each, ten in all: builds and runs (1); version truth on ten apps (1); vulnerability
matching proven on fixtures (2); seven-day morning brief with no wasted alerts (2); three painless
browser updates (2); permissions and activity view complete (1); owner accepts the feel (1).

Today: 3 on groundwork (inventory, permissions scan, design system), 0 on guarding.

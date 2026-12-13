# Security policy

## Reporting a vulnerability

Please report security issues privately, not in a public issue:

- Use GitHub's **Report a vulnerability** button on this repository's Security tab (private vulnerability reporting), or
- open a minimal public issue asking for a private contact, without any details of the problem.

Include the affected file or feature, steps to reproduce, and the impact you expect. This is a personal project maintained in spare time, so there is no guaranteed response time, but reports are read and acknowledged.

## Threat model

- **Local and single-user.** Privra is a macOS app for the person using the Mac. It has no server, no accounts and no telemetry.
- **Data stays on the Mac.** The app inventory, permission records and events are stored locally in SwiftData. Nothing about the Mac is uploaded by design.
- **Reads privileged local data.** The permissions scan reads the system TCC database, which needs Full Disk Access granted by the user. Anyone who can run code as the user can already read what Privra stores.
- **Talks only to localhost and public pages.** The optional LLM explainer calls a local Ollama (`localhost:11434`) or OpenAI-compatible (`localhost:1234`) endpoint. The privacy-policy lookup fetches public policy pages over HTTPS for a built-in list of known apps.
- **Visibility, not enforcement.** Privra observes and explains. It does not block apps, network connections or file access, and should not be relied on as a security control.

## Known limitations

These come from a security review of the code (finding SEC-PR-01, rated high) and from reading the code. They are not fixed yet.

- **App Sandbox is disabled.** `Privra/Privra.entitlements` sets `com.apple.security.app-sandbox` to `false` and also requests `files.all`, `network.server`, Apple Events automation and a read-only exception for `/Applications`, `/System/Applications`, `/Library/Preferences` and `/Users`. A bug in Privra therefore runs with the user's full privileges. Narrowing these entitlements is open work.
- **App names reach the local LLM prompt unescaped.** `LocalLLMService.explain(tccService:appName:)` interpolates the installed app's name into the prompt. A maliciously named app could try prompt injection against the local model. Model output is only displayed as text and does not drive any action, but names should be constrained to a strict allowlist before use.
- **Local LLM traffic is plain HTTP on localhost.** Any local process listening on those ports is treated as the model.
- **Policy lookups reveal which apps are being checked.** Fetching a vendor's policy page tells that vendor's server (and your network) that Privra looked it up. The list of installed apps is not sent anywhere.
- **Sample data.** Without Full Disk Access the permissions view falls back to built-in sample records, and the timeline, network and file views seed sample events when the store is nearly empty. Do not read those as findings about your Mac.
- **Build not yet confirmed.** The app target has not been confirmed to build and launch with Xcode; see the README status section.

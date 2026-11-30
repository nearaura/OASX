---
name: audit
description: Audit the nearaura/OASX repository or a broad subsystem for security, correctness, and maintainability risks. Use for audit requests or /audit; use review for a specific change and vuln-check for a security-only assessment.
---

Establish the audit scope, then trace the relevant runtime paths. For a findings-only request, leave code unchanged; carry out fixes when the user has requested them.

1. Identify entry points, state owners, external inputs, and teardown paths within the requested scope. In this app the main ones are: the login flow and stored credentials, the server/SSH connection layer, the WebSocket/SSE stream, the script runner (`shell` / `process_run`), file and path handling, window/lifecycle management on desktop, and persistence through `GetStorage`.
2. Follow inputs through validation and consumers. Prioritize paths whose failure can lose state, cross a trust boundary, or leave the app unusable: command execution built from user input, path traversal in file selection, credential persistence, unhandled platform divergence (Web vs desktop vs mobile).
   Check `app/pubspec.yaml` and `app/pubspec.lock` for known advisories where data is available.
3. Confirm suspected defects against callers, existing guards, and focused regressions. Check exports, `Get.put` registration, routes and fixtures before declaring code dead. Explain a simplification in terms of current requirements and the behavior it preserves.
4. Report confirmed findings by severity with location, trigger, impact, and a concrete remedy. Keep unverified leads separate. For a cross-layer failure, a short input → boundary → effect trace may be enough.
5. State the areas examined, checks actually run, and material gaps. No findings means none found in that scope, not proof that the project is safe. An audit can finish without findings or a forced list of healthy areas.
---
name: vuln-check
description: Check resolved dependencies and relevant code paths in nearaura/OASX for security vulnerabilities. Use for security checks or /vuln-check; use audit for a broader correctness and maintainability assessment.
---

Assess the requested security surface with evidence. A check returns findings; implement remediation when the user has requested it.

1. Read `app/pubspec.yaml`, `app/pubspec.lock` and `app/third_party/*/pubspec.yaml` for the affected dependency paths. Use current advisory data for the pub ecosystem, and record the resolved version, advisory, affected range, and verified fixed version where available. Distinguish a dependency advisory match from a demonstrated exploit path in this project.
2. Trace untrusted inputs through guards to sensitive operations: shell command construction (`shell` / `process_run`), filesystem access and path joins, SSH credential handling, WebView/HTML injection, and the WebSocket/HTTP client boundaries. For paths, check containment and symlink behavior; normalization alone does not prevent traversal. Inspect actual validation and authorization before treating a suspicious API as a vulnerability.
   Scan committed files for potential secrets; report only path, line, and secret type, never the value or a source excerpt.
3. Report findings by severity with location, trigger, impact, evidence, and the smallest effective remedy. Separate confirmed issues from leads needing verification. Preserve upstream dependency constraints when proposing upgrades.
4. State the scope, sources checked, and gaps. If advisories are unavailable, report that the dependency check is incomplete; absence of findings is not a claim that the project is vulnerability-free.

Report potential secrets only by path, line, and type. Do not run automatic dependency fixes as part of a check; for requested remediation, make targeted changes and validate the affected paths.
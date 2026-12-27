#!/usr/bin/env node
// Shared local guard for OASX: blocks `flutter test` / `flutter analyze` /
// `dart analyze` in agent tool commands. Single source of rule truth is
// rules.json; DSH's oasx_dev plugin imports the same helpers.
//
// Usage (stdin JSON, one of the agent hook shapes):
//   node .agents/hooks/guard.mjs < event.json
// Exit code 2 means "block" (Claude Code / Codex hook convention); 0 allows.
// When run through the CLI it also prints a JSON decision that can be parsed
// by callers that only read stdout.
import { readFileSync } from 'node:fs'
import { dirname, join } from 'node:path'
import { fileURLToPath, pathToFileURL } from 'node:url'

const here = dirname(fileURLToPath(import.meta.url))

export const rules = JSON.parse(readFileSync(join(here, 'rules.json'), 'utf8'))

/** Extract the command string from common hook payload shapes. */
export function extractCommand(payload) {
  if (!payload || typeof payload !== 'object') return null
  const args = payload.arguments ?? payload.args ?? payload.tool_input ?? payload.input
  if (typeof args === 'string') return args
  if (args && typeof args === 'object') {
    const value = args.command ?? args.cmd ?? args.script
    if (typeof value === 'string') return value
  }
  if (typeof payload.command === 'string') return payload.command
  return null
}

/** Extract the tool name from common hook payload shapes. */
export function extractTool(payload) {
  if (!payload || typeof payload !== 'object') return null
  return payload.name ?? payload.tool_name ?? payload.toolName ?? payload.tool ?? null
}

/** Returns the matching decision for a command, or null when allowed. */
export function check(command, toolName) {
  if (typeof command !== 'string') return null
  if (toolName && !rules.toolNames.includes(toolName)) return null
  for (const rule of rules.blocked) {
    const re = new RegExp(rule.pattern, rule.flags ?? '')
    if (re.test(command)) {
      return { block: true, rule: rule.name, reason: `${rule.reason}\n${rules.advice}` }
    }
  }
  return null
}

/** Check a full hook payload (any supported tool shape). */
export function checkPayload(payload) {
  const command = extractCommand(payload)
  if (command === null) return null
  return check(command, extractTool(payload))
}

function readStdin() {
  try {
    return readFileSync(0, 'utf8')
  } catch {
    return ''
  }
}

// CLI mode: read a hook event from stdin, print the verdict.
if (process.argv[1] && pathToFileURL(process.argv[1]).href === import.meta.url) {
  const raw = readStdin()
  let payload = null
  try {
    payload = JSON.parse(raw)
  } catch {
    payload = null
  }
  const decision = checkPayload(payload)
  if (decision) {
    // Claude Code / Codex convention: exit 2 blocks and stderr carries the reason.
    process.stderr.write(`${decision.reason}\n`)
    process.stdout.write(JSON.stringify({ decision: 'block', reason: decision.reason }) + '\n')
    process.exit(2)
  }
  process.exit(0)
}

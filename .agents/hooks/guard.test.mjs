import test from 'node:test'
import assert from 'node:assert/strict'

import { check, checkPayload, extractCommand, extractTool } from './guard.mjs'

test('blocks flutter test, flutter analyze, dart analyze', () => {
  for (const command of [
    'cd app && flutter test test/arch',
    'flutter analyze',
    'dart analyze',
    'from app: flutter --no-color analyze',
  ]) {
    const decision = check(command, 'pwsh')
    assert.ok(decision?.block, `expected block for: ${command}`)
    assert.match(decision.reason, /dart run testrun/)
  }
})

test('allows testrun, flutter --version, git and other commands', () => {
  for (const command of [
    'cd app && dart run testrun',
    'dart run testrun --no-cache',
    'flutter --version',
    'git status --short',
    '',
  ]) {
    assert.equal(check(command, 'pwsh'), null, `expected allow for: ${command}`)
  }
})

test('reads the command from Claude / Codex / DSH hook shapes', () => {
  assert.equal(
    extractCommand({ tool_name: 'Bash', tool_input: { command: 'flutter test' } }),
    'flutter test',
  )
  assert.equal(
    extractCommand({ tool_name: 'shell', tool_input: { command: 'dart analyze' } }),
    'dart analyze',
  )
  assert.equal(
    extractCommand({ name: 'pwsh', arguments: { command: 'flutter test' } }),
    'flutter test',
  )
  assert.equal(extractTool({ tool_name: 'Bash' }), 'Bash')
  assert.equal(extractTool({ name: 'pwsh' }), 'pwsh')
})

test('checkPayload blocks on any supported tool payload', () => {
  const decision = checkPayload({
    tool_name: 'Bash',
    tool_input: { command: 'flutter test test/arch' },
  })
  assert.equal(decision?.block, true)
  assert.match(decision.reason, /不要跑 flutter test/)
})

test('ignores non-shell tools', () => {
  assert.equal(
    checkPayload({ tool_name: 'read_file', tool_input: { command: 'flutter test' } }),
    null,
  )
})

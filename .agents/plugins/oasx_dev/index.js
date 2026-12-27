// Local DSH dev guard for OASX: block `flutter test` / `flutter analyze` in
// pwsh tool calls before they dispatch and point at `dart run testrun`.
// Rules live in ../../hooks/rules.json (shared with the other agent tools).
import { check } from '../../hooks/guard.mjs'

const SHELL_TOOLS = new Set(['pwsh', 'Bash', 'bash', 'shell', 'exec_command'])

export const inject = ['tools']

export function apply(ctx, config) {
  ctx.on('tools/pre-execute', async (exec, next) => {
    if (exec?.name && SHELL_TOOLS.has(exec.name)) {
      const command = exec?.arguments?.command ?? exec?.arguments?.cmd ?? ''
      const decision = check(String(command), exec.name)
      if (decision) {
        return { kind: 'deny', reason: decision.reason }
      }
    }
    return next()
  })
}

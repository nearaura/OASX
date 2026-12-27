// Thin opencode plugin: defer the OASX local command policy to the shared
// .agents/hooks/guard.mjs (rules live in .agents/hooks/rules.json).
import { check } from '../../.agents/hooks/guard.mjs'

export const OasxGuardPlugin = async (_ctx) => ({
  'tool.execute.before': async (input, output) => {
    if (input.tool !== 'bash' && input.tool !== 'shell' && input.tool !== 'pwsh') return
    const command = output?.args?.command ?? output?.args?.cmd ?? ''
    const decision = check(String(command), input.tool)
    if (decision) throw new Error(decision.reason)
  },
})

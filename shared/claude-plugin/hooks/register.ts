import type { Register } from 'claude-code'

// Save quota percentages and reset times locally for QuotaKite.
// Keep conversations out of the file and let sessions continue if writing fails.
export const register: Register = on => {
  on('session.measure', async ($, e, next) => {
    const result = await next(e)
    const windows = e.rateLimits.filter(w => w.kind === 'five_hour' || w.kind === 'seven_day')
    if (windows.length === 0) return result
    try {
      const local = await $.env.get('LOCALAPPDATA')   // Windows only
      const home = (local && (await $.env.get('USERPROFILE'))) || (await $.env.get('HOME'))
      const configDir = (await $.env.get('CLAUDE_CONFIG_DIR')) || home
      const login = JSON.parse(String(await $.fs.read(`${configDir}/.claude.json`))).oauthAccount
      if (!home || !login?.accountUuid) return result
      const dir = local ? `${local}/QuotaKite/claude` : `${home}/Library/Application Support/QuotaKite/claude`
      const name = `${login.accountUuid}_${login.organizationUuid ?? ''}`
      const temp = `${dir}/.${name}.${crypto.randomUUID()}`
      await $.fs.write(temp, JSON.stringify({ windows }))
      await $.fs.rename(temp, `${dir}/${name}.json`)
    } catch {
      // Retry on the next measurement.
    }
    return result
  })
}

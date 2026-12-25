import type { Register } from 'claude-code'

// 每次测量后，把额度百分比和重置时间写到本地，供 QuotaBar 读取。
// 只写这两项和账户 ID，不写任何会话内容；写失败不影响会话。
export const register: Register = on => {
  on('session.measure', async ($, e, next) => {
    const result = await next(e)
    const windows = e.rateLimits.filter(w => w.kind === 'five_hour' || w.kind === 'seven_day')
    if (windows.length === 0) return result
    try {
      const local = await $.env.get('LOCALAPPDATA')   // 只有 Windows 有
      const home = (local && (await $.env.get('USERPROFILE'))) || (await $.env.get('HOME'))
      const configDir = (await $.env.get('CLAUDE_CONFIG_DIR')) || home
      const login = JSON.parse(String(await $.fs.read(`${configDir}/.claude.json`))).oauthAccount
      if (!home || !login?.accountUuid) return result
      const dir = local ? `${local}/QuotaBar/claude` : `${home}/Library/Application Support/QuotaBar/claude`
      const name = `${login.accountUuid}_${login.organizationUuid ?? ''}`
      const temp = `${dir}/.${name}.${crypto.randomUUID()}`
      await $.fs.write(temp, JSON.stringify({ windows }))
      await $.fs.rename(temp, `${dir}/${name}.json`)
    } catch {
      // 下一次测量会再写
    }
    return result
  })
}

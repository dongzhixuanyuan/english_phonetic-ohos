import { security } from '@kit.SecurityKit'
import { hilog } from '@kit.PerformanceAnalysisKit'

class SecureMemoryManager {
  private sensitiveKeys: Map<string, ArrayBuffer> = new Map()
  private securityMonitor?: security.SecurityMonitor

  // 初始化安全监控
  init(): void {
    this.securityMonitor = security.createSecurityMonitor()

    // 注册威胁回调
    this.securityMonitor.onThreatDetected((threat: security.ThreatInfo) => {
      hilog.error(0x0000, 'Security', `威胁检测: ${threat.type}`)

      // 立即清零所有敏感内存
      this.zeroAllSensitiveData()

      // 可选：强制退出或上报
      if (threat.severity === 'critical') {
        this.handleCriticalThreat(threat)
      }
    })
  }

  // 存储敏感数据（如用户 Token、解密密钥）
  storeKey(id: string, keyData: ArrayBuffer): void {
    // 存入安全区域
    this.sensitiveKeys.set(id, keyData)
  }

  // 获取敏感数据（使用时）
  getKey(id: string): ArrayBuffer | null {
    // 先检查环境是否安全
    if (this.isEnvironmentCompromised()) {
      this.zeroAllSensitiveData()
      return null
    }
    return this.sensitiveKeys.get(id) ?? null
  }

  // 核心：清零所有敏感内存
  zeroAllSensitiveData(): void {
    hilog.warn(0x0000, 'Security', '执行 zeroMemory，清理敏感数据')

    for (const [id, buffer] of this.sensitiveKeys.entries()) {
      // 使用 zeroMemory API 清零
      security.zeroMemory(buffer)

      // 验证清零结果（调试用，生产环境移除）
      const view = new Uint8Array(buffer)
      const isCleared = view.every(byte => byte === 0)
      hilog.info(0x0000, 'Security', `密钥 ${id} 清零: ${isCleared}`)
    }

    // 清空引用
    this.sensitiveKeys.clear()
  }

  // 检测环境是否被入侵
  private isEnvironmentCompromised(): boolean {
    const checks = [
      security.isDebuggerAttached(),      // 调试器
      security.isDeviceRooted(),          // Root/越狱
      security.isAppTampered(),           // 应用篡改
      security.isMemoryDumpDetected()     // 内存转储
    ]
    return checks.some(check => check === true)
  }

  // 严重威胁处理
  private handleCriticalThreat(threat: security.ThreatInfo): void {
    // 上报安全事件
    this.reportSecurityEvent(threat)

    // 延迟退出（给上报留时间）
    setTimeout(() => {
      // 强制终止进程
      security.terminateProcess()
    }, 500)
  }

  private reportSecurityEvent(threat: security.ThreatInfo): void {
    // 上报到安全服务器
    // 注意：此时网络请求可能已被监控，需谨慎
  }
}

// 使用
const secureManager = new SecureMemoryManager()
secureManager.init()

// 存储用户登录后的 Token
const tokenBuffer = new TextEncoder().encode('user_secret_token_xxx').buffer
secureManager.storeKey('user_token', tokenBuffer)

// 正常使用时获取
const token = secureManager.getKey('user_token')

// 检测到威胁时自动触发 zeroMemory
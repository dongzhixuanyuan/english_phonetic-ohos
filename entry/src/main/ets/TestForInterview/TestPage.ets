
import { window } from '@kit.ArkUI'
import { errorManager } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

@Component
export  struct TestPage {

  aboutToAppear(): void {
    this.enablePrivacyMode()
    // 注册全局运行时错误监听
    errorManager.on('error', {
      onUnhandledException(errMsg: string) {
        hilog.error(0x0000, 'SecurityCrashHandler', `全局未捕获异常: ${errMsg}`);

        // 银行场景：如果是核心交易链路受损，宁可主动优雅闪退/弹窗，也不允许带着脏状态继续运行
        // TODO: 执行安全退出或状态重置逻辑
      }
    });
  }
  aboutToDisappear(): void {
    this.disablePrivacyMode()
  }
  build() {


      // 安全键盘 + 防截屏
      TextInput({ placeholder: '请输入密码' })
      .type(InputType.Password)
      .passwordIcon({ onIconSrc: '', offIconSrc: '' })
      .enableKeyboardOnFocus(true)
      .customKeyboard(this.secureKeyboardBuilder())  // 使用系统安全键盘
  }

  async enablePrivacyMode(): Promise<void> {
    try {
      const mainWindow = await window.getLastWindow(getContext())
      await mainWindow.setWindowPrivacyMode(true)
    } catch (e) {
      console.error('启用隐私模式失败', e)
    }
  }

  async disablePrivacyMode(): Promise<void> {
    try {
      const mainWindow = await window.getLastWindow(getContext())
      await mainWindow.setWindowPrivacyMode(false)
    } catch (e) {
      console.error('关闭隐私模式失败', e)
    }
  }
}

// 1. 子组件（自定义弹窗容器）
@Component
export struct CustomCard {
  title: string = '默认标题'

  // 定义插槽：必须用 @BuilderParam 装饰
  @BuilderParam contentSlot: () => void = this.defaultSlot

  // 兜底默认样式
  @Builder defaultSlot() {
    Text('暂无内容')
  }

  build() {
    Column() {
      Text(this.title).fontSize(18).fontWeight(FontWeight.Bold)

      // 占位消费插槽
      this.contentSlot()
    }
    .padding(16)
    .backgroundColor('#FFFFFF')
    .borderRadius(12)
  }
}

// 2. 父组件（业务层调用）
@Entry
@Component
struct BankAppPage {
  build() {
    Column() {
      // 优雅的尾随闭包写法：花括号内的 UI 会自动赋值给唯一的 @BuilderParam
      CustomCard({ title: '账户余额' }) {
        // 业务层自由定制内部 UI，子组件无需感知
        Row() {
          Text('￥').fontSize(14)
          Text('99,832.50').fontSize(24).fontColor(Color.Red)
        }
      }
    }
  }
}
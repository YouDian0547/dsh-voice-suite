# DSH 实时语音桌面与手机协同套件 (`dsh-voice-suite`)

面向 **Windows DSH NEXT** 的实时语音桌面操控 + 安卓真机投屏协同套件。

- **极简苹果液态玻璃入口**：DSH 对话框右下角 1 键开麦 / 关麦不停工
- **全权限无上限执行**：直接操控桌面软件、浏览器与本地工具，仅保留付款/转账/充值/格式化/卸载最后兜底
- **严格会话隔离 + 三路硬急停**：红键 `■` / 物理连按两次 `Esc` / 喊「停止任务」即刻收口，绝不误杀手打对话
- **安卓真机无风控协同**：一键集成官方开源 `Genymobile/scrcpy`，把真实安卓手机低延迟投屏为 Windows 窗口，完美支持拼多多等移动端全自动比价与操控
- **离线非对称签名授权**：需向管理员获取授权码激活使用（支持绑定机器码与有效期控制）

---

## 一行命令安装（Windows PowerShell）

先退出正在运行的 **DSH NEXT**，打开 PowerShell 运行：

```powershell
irm https://raw.githubusercontent.com/YouDian0547/dsh-voice-suite/main/install.ps1 | iex
```

> 安装脚本会自动：
> 1. 定位本机 DSH NEXT 配置目录并备份原配置；
> 2. 检查并按需安装 `.NET 10 Desktop Runtime`；
> 3. 下载并校验 SHA-256 发行包，挂载实时语音插件并关闭官方 CUA 重复系统输入弹窗；
> 4. 可选自动下载官方 `Genymobile/scrcpy` 生成 **一键手机投屏** 启动器。

### 仅安装 / 启动手机投屏

```powershell
irm https://raw.githubusercontent.com/YouDian0547/dsh-voice-suite/main/phone-mirror.ps1 | iex
```

### 一键卸载还原

```powershell
irm https://raw.githubusercontent.com/YouDian0547/dsh-voice-suite/main/uninstall.ps1 | iex
```

---

## 首次激活与使用步骤

1. 安装完成后打开 **DSH NEXT**，输入框右侧会出现液态玻璃声波球。
2. **右键点击声波球**，点击顶部 **「机器码 DSH-XXXX-XXXX-XXXX 复制」** 发给管理员获取授权码。
3. 粘贴授权码点 **「激活」**，再填入你的阿里云百炼 API Key（Windows DPAPI 本机加密记住一次，以后无需重填）。
4. **左键单击声波球** 即可开麦说话；运行长任务时再点一次可 **关麦省千问额度、DSH 后台继续自主干活**。

### 真机投屏小贴士（配合拼多多等 App）

- 手机开启「开发者选项」→ 打开 **「USB 调试」** 及最底部的 **「禁止权限监控」**（小米为「USB 调试（安全设置）」），USB 连接电脑选「传输文件」并允许调试。
- 投屏窗口激活后按 **`Alt + O`** 可关闭手机实体屏幕省电挂机，电脑窗口继续正常操控。

---

## 许可说明

- 本仓库仅提供公开安装器与编译发行包；核心语音助手插件采用闭源授权分发，未经授权禁止逆向、反编译或二次分发。
- 手机投屏组件通过安装脚本实时拉取官方开源项目 [Genymobile/scrcpy](https://github.com/Genymobile/scrcpy)（Apache-2.0 License）。

# DSH 实时语音桌面与手机协同套件 (`dsh-voice-suite`)

面向 **Windows & macOS** 的实时语音桌面操控 + 安卓真机投屏协同套件（持续通过 GitHub Releases 自动拉取最新版更新）。

| 模块 | Windows 10/11 (x64) | macOS (Apple Silicon / Intel) | 适用智能体 |
|---|---|---|---|
| **安卓真机投屏（`Genymobile/scrcpy`）** | ✅ 正式可用 | ✅ 正式可用 | **DSH NEXT / 豆包桌面版 / WorkBuddy 通用** |
| **实时语音桌面插件（液态玻璃 / 关麦不停工 / 离线授权）** | ✅ 正式可用 (`latest`) | 🚧 适配测试中（同一行命令自动检查更新） | 当前原生支持 **DSH NEXT**；**WorkBuddy (MCP/Skill)** 与 **豆包桌面版 (Skill)** 兼容层开发中 |

---

## 一、Windows 一键安装 / 自动更新（PowerShell）

先退出正在运行的 **DSH NEXT**，打开 PowerShell 运行（**首次安装和日后升级都是同一行命令**，会自动保留已激活的加密授权码与百炼 Key）：

```powershell
irm https://raw.githubusercontent.com/YouDian0547/dsh-voice-suite/main/install.ps1 | iex
```

- **连同手机投屏一步静默安装**：
```powershell
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/YouDian0547/dsh-voice-suite/main/install.ps1))) -WithPhone
```
- **仅装手机投屏（豆包桌面版 / WorkBuddy 用户直接用这个）**：
```powershell
irm https://raw.githubusercontent.com/YouDian0547/dsh-voice-suite/main/phone-mirror.ps1 | iex
```
- **一键干净卸载还原**：
```powershell
irm https://raw.githubusercontent.com/YouDian0547/dsh-voice-suite/main/uninstall.ps1 | iex
```

---

## 二、macOS 一键安装 / 自动更新（终端 Terminal）

打开 macOS **终端（Terminal）** 运行（已支持安卓真机投屏，语音插件发布后跑同一行命令自动拉取更新）：

```bash
curl -fsSL https://raw.githubusercontent.com/YouDian0547/dsh-voice-suite/main/install.sh | bash
```

---

## 三、首次激活与使用步骤（Windows DSH NEXT）

1. 安装完成后打开 **DSH NEXT**，输入框右侧会出现液态玻璃声波球。
2. **右键点击声波球**，点击顶部 **「机器码 DSH-XXXX-XXXX-XXXX 复制」** 发给管理员获取授权码。
3. 粘贴授权码点 **「激活」**，再填入你的阿里云百炼 API Key（Windows DPAPI 本机加密记住一次，以后更新版本也无需重填）。
4. **左键单击声波球** 即可开麦说话；运行长任务时再点一次可 **关麦省千问额度、DSH 后台继续自主干活**。

### 真机投屏小贴士（拼多多等移动端全自动比价通用）

- 手机开启「开发者选项」→ 打开 **「USB 调试」** 及最底部的 **「禁止权限监控」**（小米为「USB 调试（安全设置）」），USB 连接电脑选「传输文件」并允许调试。
- 投屏窗口激活后按 **`Alt + O`**（macOS 为 **`Option + O`**）可关闭手机实体屏幕省电挂机，电脑窗口继续由 DSH / 豆包 / WorkBuddy 操控。

---

## 许可说明

- 本仓库仅提供公开安装器与编译发行包；核心语音助手插件采用闭源授权分发，未经授权禁止逆向、反编译或二次分发。
- 手机投屏组件通过安装脚本实时拉取官方开源项目 [Genymobile/scrcpy](https://github.com/Genymobile/scrcpy)（Apache-2.0 License）。

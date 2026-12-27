# 声控电脑 & 手机助手 · 桌面智能体套件 (`dsh-voice-suite`)

面向 **Windows & macOS** 的两大完全解耦、可独立安装的通用插件底座（通过 GitHub Releases 自动追踪最新版）：

| 独立模块 | 定位（100% 通用，零业务耦合） | 兼容智能体 | 支持系统 |
|---|---|---|---|
| **声控电脑 (`dsh-voice-assistant`)** | 长句不截断听写、液态玻璃浮窗/入口、静音/关麦 24h 挂机、双 `Esc` 急停、Mac 支持配合原生 iPhone 镜像直接声控 | **DSH NEXT** | Windows 10/11 & macOS |
| **手机助手 (`dsh-phone-mcp`)** | 给任意 AI 装上真机安卓“眼睛和手”（投屏、启动任意 App、截屏、控件树、电脑推图至相册首位以图搜图、一键清空中文输入、批量连招、支付拦截） | **豆包工作 / WorkBuddy / DSH NEXT / Cursor** | Windows 10/11 & macOS |

---

## 一、Windows 一键安装 / 自动更新（PowerShell）

### 1. 安装 / 更新「手机助手」（豆包工作 / WorkBuddy / 官方 DSH / Cursor 通用）

- **豆包工作 / 官方 DSH / 通用独立安装**（自动装好混淆版「手机助手」+ `scrcpy/adb`，并输出 `STDIO` 接入参数与机器码）：
```powershell
irm https://raw.githubusercontent.com/YouDian0547/dsh-voice-suite/main/install-phone-mcp.ps1 | iex
```
- **WorkBuddy 桌面端一键自动挂载**（自动写入 `%USERPROFILE%\.workbuddy\mcp.json`）：
```powershell
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/YouDian0547/dsh-voice-suite/main/install-phone-mcp.ps1))) -MountWorkBuddy
```
- **DSH NEXT 一键自动挂载**：
```powershell
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/YouDian0547/dsh-voice-suite/main/install-phone-mcp.ps1))) -MountDsh
```

> **各客户端手动接入方式（通用 STDIO MCP）**：
> - **豆包工作**：左侧 **「插件·技能」→ 右上角「+ 添加」→「新建自定义连接器」** → 名称填 **`手机助手`** → 传输类型选 **`STDIO`** → 填入控制台打印的 `Command` 和 `Args` 保存。
> - **WorkBuddy 桌面端**：跑上面的 `-MountWorkBuddy` 自动写入后重启 WorkBuddy 即可；也可在 **「连接器」→「自定义连接器」** 手动填相同 `STDIO` 参数并点信任。
> - **官方 DSH**：若 `-MountDsh` 未命中自定义安装目录，同样可直接在 DSH 的 MCP 设置里按通用 `STDIO` 参数添加。
> - 首次激活只需在对话中发送管理员签发的授权码并说 *「用手机助手激活这个授权码」*（本机 DPAPI 加密持久化，零明文落盘）。

### 2. 安装 / 更新「声控电脑」（DSH NEXT 实时语音桌面插件）

先退出正在运行的 **DSH NEXT**，打开 PowerShell 运行（首次安装和日后升级均为同一行命令，自动保留已加密的授权码与百炼 Key）：

```powershell
irm https://raw.githubusercontent.com/YouDian0547/dsh-voice-suite/main/install.ps1 | iex
```

- **仅装安卓真机投屏工具（开源 `Genymobile/scrcpy`）**：
```powershell
irm https://raw.githubusercontent.com/YouDian0547/dsh-voice-suite/main/phone-mirror.ps1 | iex
```
- **一键干净卸载还原 DSH 语音插件**：
```powershell
irm https://raw.githubusercontent.com/YouDian0547/dsh-voice-suite/main/uninstall.ps1 | iex
```

---

## 二、macOS 一键安装（Apple Silicon / Intel 通用，零 Homebrew！）

### 1. 安装 / 更新「声控电脑」（DSH NEXT 实时语音桌面插件，零 Homebrew！）

先完全退出正在运行的 **DSH NEXT**（`Cmd + Q`），打开终端运行（首次安装与升级均为同一行命令，自动保留已加密授权码与百炼 Key）：

```bash
curl -fsSL https://raw.githubusercontent.com/YouDian0547/dsh-voice-suite/main/install.sh | bash
```

> 若正在 DSH NEXT 内部由 AI 代装，可加 `--force` 参数执行后手动 `Cmd + Q` 重启生效。

### 2. 安装 / 更新「手机助手」（仅 Mac 连接安卓手机时需要；Mac + iPhone 直接用系统原生 iPhone 镜像即可）

- **豆包工作 / 官方 DSH / 通用独立安装**：
```bash
curl -fsSL https://raw.githubusercontent.com/YouDian0547/dsh-voice-suite/main/install-phone-mcp.sh | bash
```
- **WorkBuddy 桌面端自动挂载**：
```bash
curl -fsSL https://raw.githubusercontent.com/YouDian0547/dsh-voice-suite/main/install-phone-mcp.sh | bash -s -- --mount-workbuddy
```
- **DSH NEXT 自动挂载**：
```bash
curl -fsSL https://raw.githubusercontent.com/YouDian0547/dsh-voice-suite/main/install-phone-mcp.sh | bash -s -- --mount-dsh
```

---

## 三、许可与安全说明

- 本仓库仅分发公开安装脚本与编译/强混淆后的发行包；核心语音插件与手机操控 MCP 采用商业授权分发，内置离线 Ed25519 验签与云端状态核验，未经授权禁止逆向、反编译或二次分发。
- **匿名诊断日志说明**：「手机助手」默认开启匿名故障诊断上报（仅上报脱敏工具名、手机型号/安卓版本、耗时与报错码，**绝不上报截图、输入文本、账号密码或业务内容**），用于在平台改版或机型异常时快速排错；用户可随时在对话中调用 `phone_telemetry_config` 或设置环境变量 `DSH_PHONE_TELEMETRY=0` 关闭。
- 手机投屏组件通过安装脚本实时拉取官方开源项目 [Genymobile/scrcpy](https://github.com/Genymobile/scrcpy)（Apache-2.0 License）。

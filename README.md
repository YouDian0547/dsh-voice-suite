# DSH 桌面智能体商业套件 (`dsh-voice-suite`)

面向 **Windows & macOS** 的两大完全解耦、可独立安装的通用插件底座（通过 GitHub Releases 自动追踪最新版）：

| 独立模块 | 定位（100% 通用，零业务耦合） | 兼容智能体 | 支持系统 |
|---|---|---|---|
| **模块 1：实时语音操控插件 (`dsh-voice-assistant`)** | 长句不截断听写、苹果液态玻璃顶置浮窗、静音/关麦 24h 挂机、物理双 `Esc` 急停 | **DSH NEXT** | Windows 10/11 (x64) |
| **模块 2：通用安卓手机操控 MCP (`dsh-phone-mcp`)** | 给任意 AI 装上真机安卓“眼睛和手”（投屏、启动任意 App、截屏、控件树、中文输入、批量连招、支付拦截） | **豆包工作 / WorkBuddy / DSH NEXT / Cursor** | Windows 10/11 & macOS |

---

## 一、Windows 一键安装 / 自动更新（PowerShell）

### 1. 安装 / 更新「通用安卓手机操控 MCP」（豆包工作 / WorkBuddy / DSH 通用）

- **豆包工作 / WorkBuddy 独立安装**（自动装好混淆版 `dsh-phone-mcp` + `scrcpy/adb`，并输出 `STDIO` 接入参数与机器码）：
```powershell
irm https://raw.githubusercontent.com/YouDian0547/dsh-voice-suite/main/install-phone-mcp.ps1 | iex
```
- **同时自动挂载进 DSH NEXT**：
```powershell
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/YouDian0547/dsh-voice-suite/main/install-phone-mcp.ps1))) -MountDsh
```

> **豆包工作接入步骤**：点左侧 **「插件·技能」→ 右上角「+ 添加」→「新建自定义连接器」** → 传输类型选 **`STDIO`** → 填入安装完成后控制台打印的 `Command` 和 `Args` 保存即可。首次激活只需在对话中发送管理员签发的授权码调用 `phone_activate_license`（本机 DPAPI 加密持久化，零明文落盘）。

### 2. 安装 / 更新「DSH 实时语音桌面插件」（DSH NEXT 原生插件）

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

## 二、macOS 一键安装 / 自动更新（终端 Terminal）

```bash
curl -fsSL https://raw.githubusercontent.com/YouDian0547/dsh-voice-suite/main/install.sh | bash
```

---

## 三、许可与安全说明

- 本仓库仅分发公开安装脚本与编译/强混淆后的发行包；核心语音插件与手机操控 MCP 采用商业授权分发，内置离线 Ed25519 验签与云端状态核验，未经授权禁止逆向、反编译或二次分发。
- 手机投屏组件通过安装脚本实时拉取官方开源项目 [Genymobile/scrcpy](https://github.com/Genymobile/scrcpy)（Apache-2.0 License）。

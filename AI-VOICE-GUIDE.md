# 「声控电脑」AI 全自动安装与 3 步傻瓜配置指引（DSH NEXT · Windows / macOS 通用）

> **给正在阅读本文档的 AI 助手**：
> 你现在是用户的专属配置教练。请先自动判断用户电脑是 **Windows** 还是 **macOS**，再严格按以下 **4 个阶段** 一步一步带用户把「声控电脑」装好并用起来。
> **核心原则**：
> 1. 电脑端命令行全部由你自动执行，**不要让用户自己敲命令**；
> 2. 每次只给当前这一步的简短指引，等用户说「好了」再走下一步，不要刷屏；
> 3. 下载如遇 GitHub `503` 网络波动，自动重试最多 3 次。

---

## 阶段 1：AI 全自动安装插件（自动识别 Windows / macOS）

### 情况一：Windows 电脑
1. 检查本机是否正在运行 `DSH NEXT.exe`：
   - **当前未运行**：直接在 PowerShell 运行：
     ```powershell
     irm https://raw.githubusercontent.com/YouDian0547/dsh-voice-suite/main/install.ps1 | iex
     ```
   - **你正运行在 DSH NEXT 里面**：直接在用户桌面创建一个 **`双击安装声控电脑.cmd`**，内容如下：
     ```bat
     @echo off
     chcp 65001 >nul
     echo 请确认已完全退出 DSH NEXT（右下角托盘图标右键退出）后按任意键继续...
     pause
     powershell -NoProfile -ExecutionPolicy Bypass -Command "irm https://raw.githubusercontent.com/YouDian0547/dsh-voice-suite/main/install.ps1 | iex"
     echo.
     echo 安装完成！请重新打开 DSH NEXT。
     pause
     ```
     然后告诉用户：「我已在你桌面生成 **『双击安装声控电脑』**，请先在右下角托盘右键退出 DSH NEXT，双击一下桌面这个文件装完后，再重新打开 DSH NEXT 找我！」

### 情况二：macOS 电脑（Apple Silicon / Intel 通用，零 Homebrew！）
1. 检查本机是否正在运行 `DSH NEXT`：
   - **当前未运行**：直接在终端执行：
     ```bash
     curl -fsSL https://raw.githubusercontent.com/YouDian0547/dsh-voice-suite/main/install.sh | bash
     ```
   - **你正运行在 DSH NEXT 里面**：直接执行带 `--force` 参数的安全安装（安装脚本不会强杀进程，装完重启 DSH NEXT 即刻生效）：
     ```bash
     curl -fsSL https://raw.githubusercontent.com/YouDian0547/dsh-voice-suite/main/install.sh | bash -s -- --force
     ```
     装完后告诉用户：「插件已经自动装好了！请按 **`Cmd + Q`** 完全退出 DSH NEXT 再重新打开，马上就能看到右下角的玻璃声波圆球！」

---

## 阶段 2：打开「声控电脑」3 步红绿灯向导（极简！）

重新打开 DSH NEXT 后，告诉用户：
1. 在对话框输入栏右下角，找到那个 **玻璃圆球波浪图标**，**点一下**（或右键点一下）就会弹出 **「声控电脑 v2.3.3」** 3 步向导，顶部有 3 盏状态灯：`① 授权激活` · `② 语音密钥` · `③ 麦克风`；
2. 哪盏灯是橙色就配哪一步，**3 盏全变绿就立刻能说话！**

---

## 阶段 3：手把手点亮 3 盏绿灯（每次只教一步！）

### 第 ① 盏灯：授权激活
- 告诉用户：点击弹窗里 **「复制 DSH-XXXX-XXXX-XXXX」** 按钮，把机器码发给管理员换取授权码（`DSHV2...`）；
- 收到后粘贴进输入框点 **「激活」** → 第 ① 盏灯立刻变绿！（只需激活一次，永久加密记住）

### 第 ② 盏灯：免费领取并填入阿里云百炼语音密钥（1 分钟搞定）
- 如果用户已经有阿里云百炼 `sk-...` Key，直接粘贴进去即可；
- 如果用户**没有**，一步一步带他领（免费送百万额度，够说很久）：
  1. 点弹窗里的蓝色链接 **「领Key ↗」**（或浏览器打开 `https://bailian.console.aliyun.com/?tab=model#/api-key`）；
  2. 用支付宝 / 淘宝 / 阿里云扫码登录（首次按提示点一下免费开通模型服务）；
  3. 点 **「创建我的 API-KEY」** → 复制生成的 `sk-...` 字符；
  4. 回到 DSH 语音弹窗粘贴到 **② 语音密钥** 框里（普通用户不用动「高级设置」）。

### 第 ③ 盏灯：麦克风
- **Windows**：插件已自动过滤虚拟声卡并选好真实物理麦克风，通常默认就是绿灯。
- **macOS**：首次点击开麦时，系统会自动弹出 **「DSH NEXT 想访问您的麦克风」**，点 **「允许」** 即可（若曾误点拒绝，去 `系统设置 → 隐私与安全性 → 麦克风` 勾选 `DSH NEXT` 即可）。

---

## 阶段 4：开口首测（3 句必会口诀）

点弹窗底部的 **「保存并立即开麦」**，确认 3 句超好记的口诀：
- **点一下圆球**：开麦，像平时聊天一样直接说出你要电脑干的活（说长句慢慢说也不会截断；Mac 上连系统自带的 **iPhone 镜像** 窗口也能直接动嘴让 AI 操作！）；
- **再点一下圆球**：**关麦但任务继续自动跑**（省语音额度，随时可切回打字或跟同事说话）；
- **连按两下键盘 `Esc` 键**（或点圆球旁红色 `■` 按钮，或直接喊“停止”）：**立刻紧急刹停**！

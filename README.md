# MenuBarAssistant

一个极简的 macOS 菜单栏 AI 助手，集成智能对话与待办管理。

## 环境要求

- macOS 13.0 (Ventura) 及以上
- Xcode 15+ 或 Swift 5.9+ 命令行工具
- 任意 OpenAI 兼容 API 服务（OpenAI / DeepSeek / 通义千问 / Ollama 等）

## 编译运行

**方式一：Xcode**

双击打开 `Package.swift`，Xcode 会自动识别为 Swift Package 项目，选择 `My Mac` 作为运行目标，点击 Run。

**方式二：命令行**

```bash
cd MenuBarAssistant
swift build
# 编译产物位于 .build/debug/MenuBarAssistant
.build/debug/MenuBarAssistant
```

运行后不会出现 Dock 图标，而是在屏幕顶部菜单栏出现一个 🧠 图标。

## 初始配置

首次启动后点击菜单栏图标打开面板，点击右上角齿轮进入设置：

- **API 地址**：填写服务商的 base URL，例如 `https://api.openai.com`、`https://api.deepseek.com`、`http://localhost:11434`（Ollama）
- **API Key**：填写对应的密钥，Ollama 本地可随意填写
- **模型名称**：如 `gpt-4o-mini`、`deepseek-chat`、`qwen-turbo` 等

填好后点击保存即可。

## 功能说明

### 对话

切换到「对话」Tab，在底部输入框输入消息按 Enter 发送。AI 回复以流式逐字输出，生成过程中可点击红色停止按钮中断。

### 提取待办

在对话输入框中粘贴任意文本（会议纪要、邮件、随手记录等），点击输入框左侧的 ☑️ 图标，AI 会自动分析内容并提取出可执行的待办事项。提取结果会弹窗展示，勾选需要的条目后点击「添加」即可写入待办列表。

### 待办管理

切换到「待办」Tab：

- 底部输入框创建新任务，右侧时钟图标可设置预估时长
- 点击任务左侧圆圈标记完成
- 点击任务右侧箭头展开，可以添加子任务、调整时长或删除
- 顶部筛选器切换查看全部 / 进行中 / 已完成
- 所有子任务完成后，父任务会自动标记完成

### 快捷键

`Cmd + Shift + Space` 全局快捷键，随时呼出或隐藏面板。

## 数据存储

- 待办数据保存在 `~/Library/Application Support/MenuBarAssistant/todos.json`
- 设置信息保存在系统 UserDefaults 中

所有数据均存储在本地，不会上传到任何第三方服务。

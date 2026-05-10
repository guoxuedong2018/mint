import SwiftUI

struct SettingsView: View {
    @ObservedObject var settingsService: SettingsService
    let onClose: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            // 标题
            HStack {
                Button(action: onClose) {
                    HStack(spacing: 4) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 11, weight: .semibold))
                        Text("返回")
                            .font(.system(size: 13))
                    }
                    .foregroundColor(.accentColor)
                }
                .buttonStyle(.plain)

                Spacer()

                Text("设置")
                    .font(.system(size: 14, weight: .semibold))

                Spacer()

                // 占位保持标题居中
                Button("保存") {
                    settingsService.save()
                    onClose()
                }
                .font(.system(size: 13))
                .buttonStyle(.plain)
                .foregroundColor(.accentColor)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)

            Divider()

            // 设置表单
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("API 地址")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.secondary)
                    TextField("https://api.openai.com", text: $settingsService.settings.apiBaseURL)
                        .textFieldStyle(.roundedBorder)
                        .font(.system(size: 12))
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("API Key")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.secondary)
                    SecureField("sk-...", text: $settingsService.settings.apiKey)
                        .textFieldStyle(.roundedBorder)
                        .font(.system(size: 12))
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("模型名称")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.secondary)
                    TextField("gpt-4o-mini", text: $settingsService.settings.modelName)
                        .textFieldStyle(.roundedBorder)
                        .font(.system(size: 12))
                }

                // 深度思考开关
                HStack {
                    Toggle(isOn: $settingsService.settings.enableThinking) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("深度思考")
                                .font(.system(size: 12, weight: .medium))
                            Text("向请求附加 enable_thinking=true 并强制 temperature=1（适用于 Qwen QwQ、Qwen3 等支持扩展推理的模型）")
                                .font(.system(size: 10))
                                .foregroundColor(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .toggleStyle(.switch)
                    .controlSize(.small)
                }

                // 连接状态
                HStack(spacing: 6) {
                    Circle()
                        .fill(settingsService.settings.isConfigured ? Color.green : Color.orange)
                        .frame(width: 6, height: 6)
                    Text(settingsService.settings.isConfigured ? "已配置" : "请填写 API Key")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                }

                Spacer()

                // 提示信息
                Text("兼容 OpenAI API 格式的服务均可使用，包括 DeepSeek、通义千问、Ollama 等。")
                    .font(.system(size: 10))
                    .foregroundColor(.secondary.opacity(0.7))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(14)
        }
    }
}

#Preview("设置界面") {
    SettingsView(settingsService: SettingsService()) {}
        .frame(width: 380, height: 480)
}

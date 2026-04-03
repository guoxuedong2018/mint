import Foundation

enum APIError: LocalizedError {
    case invalidURL
    case notConfigured
    case unauthorized
    case serverError(statusCode: Int, message: String)
    case networkError(Error)
    case decodingError(Error)

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "无效的 API 地址"
        case .notConfigured:
            return "请先在设置中配置 API Key"
        case .unauthorized:
            return "API Key 无效，请检查设置"
        case .serverError(let code, let msg):
            return "服务器错误 (\(code)): \(msg)"
        case .networkError(let error):
            return "网络错误: \(error.localizedDescription)"
        case .decodingError(let error):
            return "数据解析错误: \(error.localizedDescription)"
        }
    }
}

/// 流式 token 事件：区分正文 content 和思考内容 reasoning
enum StreamToken {
    case content(String)
    case reasoning(String)
}

class OpenAIService {

    /// 流式对话请求，区分 content 和 reasoning_content
    func streamCompletion(
        messages: [RequestMessage],
        settings: AppSettings
    ) -> AsyncThrowingStream<StreamToken, Error> {
        AsyncThrowingStream { continuation in
            Task {
                do {
                    guard settings.isConfigured else {
                        throw APIError.notConfigured
                    }
                    guard let url = settings.completionsURL else {
                        throw APIError.invalidURL
                    }

                    var request = URLRequest(url: url)
                    request.httpMethod = "POST"
                    request.setValue("Bearer \(settings.apiKey)", forHTTPHeaderField: "Authorization")
                    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
                    request.timeoutInterval = 120

                    let body = ChatCompletionRequest(
                        model: settings.modelName,
                        messages: messages,
                        stream: true,
                        enableThinking: settings.enableThinking
                    )
                    request.httpBody = try JSONEncoder().encode(body)

                    let (bytes, response) = try await URLSession.shared.bytes(for: request)

                    if let httpResponse = response as? HTTPURLResponse {
                        switch httpResponse.statusCode {
                        case 200: break
                        case 401: throw APIError.unauthorized
                        default:
                            throw APIError.serverError(
                                statusCode: httpResponse.statusCode,
                                message: "HTTP \(httpResponse.statusCode)"
                            )
                        }
                    }

                    for try await line in bytes.lines {
                        if line.hasPrefix("data: ") {
                            let jsonStr = String(line.dropFirst(6))
                            if jsonStr.trimmingCharacters(in: .whitespaces) == "[DONE]" {
                                break
                            }
                            if let data = jsonStr.data(using: .utf8),
                               let chunk = try? JSONDecoder().decode(ChatCompletionChunk.self, from: data),
                               let delta = chunk.choices.first?.delta {
                                // 优先处理思考内容
                                if let reasoning = delta.reasoning_content, !reasoning.isEmpty {
                                    continuation.yield(.reasoning(reasoning))
                                }
                                // 正文内容
                                if let content = delta.content, !content.isEmpty {
                                    continuation.yield(.content(content))
                                }
                            }
                        }
                    }
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }
        }
    }

    /// 非流式请求，用于 AI 提取待办
    func completion(
        messages: [RequestMessage],
        settings: AppSettings
    ) async throws -> String {
        guard settings.isConfigured else {
            throw APIError.notConfigured
        }
        guard let url = settings.completionsURL else {
            throw APIError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(settings.apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 120

        let body = ChatCompletionRequest(
            model: settings.modelName,
            messages: messages,
            stream: false,
            enableThinking: settings.enableThinking
        )
        request.httpBody = try JSONEncoder().encode(body)

        let (data, response) = try await URLSession.shared.data(for: request)

        if let httpResponse = response as? HTTPURLResponse {
            switch httpResponse.statusCode {
            case 200: break
            case 401: throw APIError.unauthorized
            default:
                let msg = String(data: data, encoding: .utf8) ?? "Unknown error"
                throw APIError.serverError(statusCode: httpResponse.statusCode, message: msg)
            }
        }

        let decoded = try JSONDecoder().decode(ChatCompletionResponse.self, from: data)
        return decoded.choices.first?.message.content ?? ""
    }
}

import Foundation
import Combine

@MainActor
final class LocalLLMService: ObservableObject {
    static let shared = LocalLLMService()
    
    @Published var isAvailable: Bool = false
    @Published var activeModelName: String = "llama3"
    
    enum EndpointType: Sendable {
        case ollama
        case openAICompatible
    }
    
    @Published var activeEndpoint: EndpointType = .ollama
    
    private init() {}
    
    func checkAvailability() async -> Bool {
        if await ping("http://localhost:11434/api/tags") {
            activeEndpoint = .ollama
            isAvailable = true
            return true
        }
        if await ping("http://localhost:1234/v1/models") {
            activeEndpoint = .openAICompatible
            isAvailable = true
            return true
        }
        isAvailable = false
        return false
    }
    
    func explain(tccService: String, appName: String) async -> String? {
        if !isAvailable {
            let available = await checkAvailability()
            if !available { return nil }
        }
        
        let prompt = "Explain in exactly 2 concise sentences the privacy risk of granting the '\(tccService)' permission to '\(appName)'. Focus on what sensitive data or system control this exposes to the app."
        
        if activeEndpoint == .ollama {
            if let result = await queryOllama(prompt: prompt) {
                return result
            }
            if let result = await queryOpenAICompatible(prompt: prompt) {
                self.activeEndpoint = .openAICompatible
                return result
            }
        } else {
            if let result = await queryOpenAICompatible(prompt: prompt) {
                return result
            }
            if let result = await queryOllama(prompt: prompt) {
                self.activeEndpoint = .ollama
                return result
            }
        }
        
        self.isAvailable = false
        return nil
    }
    
    // MARK: - Private Helpers
    
    private struct OllamaRequestPayload: Encodable, Sendable {
        let model: String
        let prompt: String
        let stream: Bool
    }

    private struct OllamaResponsePayload: Decodable, Sendable {
        let response: String?
    }
    
    private func queryOllama(prompt: String) async -> String? {
        let payload = OllamaRequestPayload(model: activeModelName, prompt: prompt, stream: false)
        guard let data = await postJSON("http://localhost:11434/api/generate", payload: payload) else { return nil }
        let decoded = try? JSONDecoder().decode(OllamaResponsePayload.self, from: data)
        let text = decoded?.response?.trimmingCharacters(in: .whitespacesAndNewlines)
        return (text?.isEmpty == false) ? text : nil
    }
    
    private struct OpenAIMessage: Encodable, Sendable {
        let role: String
        let content: String
    }

    private struct OpenAIRequestPayload: Encodable, Sendable {
        let model: String
        let messages: [OpenAIMessage]
        let temperature: Double
        let stream: Bool
    }

    private struct OpenAIResponsePayload: Decodable, Sendable {
        struct Choice: Decodable, Sendable {
            struct Message: Decodable, Sendable {
                let content: String?
            }
            let message: Message?
        }
        let choices: [Choice]?
    }
    
    private func queryOpenAICompatible(prompt: String) async -> String? {
        let payload = OpenAIRequestPayload(
            model: activeModelName,
            messages: [
                OpenAIMessage(role: "system", content: "You are a macOS privacy assistant. Respond in exactly 2 concise sentences explaining privacy risks."),
                OpenAIMessage(role: "user", content: prompt)
            ],
            temperature: 0.3,
            stream: false
        )
        guard let data = await postJSON("http://localhost:1234/v1/chat/completions", payload: payload) else { return nil }
        let decoded = try? JSONDecoder().decode(OpenAIResponsePayload.self, from: data)
        let text = decoded?.choices?.first?.message?.content?.trimmingCharacters(in: .whitespacesAndNewlines)
        return (text?.isEmpty == false) ? text : nil
    }

    private func ping(_ urlString: String) async -> Bool {
        guard let url = URL(string: urlString) else { return false }
        var request = URLRequest(url: url)
        request.timeoutInterval = 2.0
        guard let (_, response) = try? await URLSession.shared.data(for: request),
              let httpResponse = response as? HTTPURLResponse else { return false }
        return (200...299).contains(httpResponse.statusCode)
    }

    private func postJSON<T: Encodable>(_ urlString: String, payload: T) async -> Data? {
        guard let url = URL(string: urlString),
              let bodyData = try? JSONEncoder().encode(payload) else { return nil }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 10.0
        request.httpBody = bodyData
        guard let (data, response) = try? await URLSession.shared.data(for: request),
              let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else { return nil }
        return data
    }
}

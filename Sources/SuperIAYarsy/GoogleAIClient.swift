import Foundation

/// Proveedor de la API REST de Google AI (Gemini).
public enum GoogleAIProvider: Equatable, Hashable, Sendable {
    /// Google AI Studio (Gemini Developer API): `generativelanguage.googleapis.com`.
    case aiStudio
    /// Vertex AI / Gemini platform en modo Express: `aiplatform.googleapis.com`.
    case vertexExpress
    /// URL base personalizada (por ejemplo, un proxy en tu propio backend).
    /// Se añadirá `/models/{model}:generateContent` si no termina en `/`.
    case custom(baseURL: URL)
}

/// Errores posibles al configurar o invocar `GoogleAIClient`.
public enum GoogleAIError: Error, LocalizedError, Equatable, Sendable {
    case missingAPIKey
    case invalidModel(String)
    case invalidURL
    case emptyPrompt
    case invalidResponse
    case httpError(statusCode: Int, message: String?)
    case emptyContent

    public var errorDescription: String? {
        switch self {
        case .missingAPIKey:
            return "Falta la clave de API de Google AI. Configúrala mediante variable de entorno o configuración segura."
        case let .invalidModel(model):
            return "El identificador de modelo de Gemini no es válido: \(model)"
        case .invalidURL:
            return "No se pudo construir la URL del endpoint de Google AI."
        case .emptyPrompt:
            return "El prompt no puede estar vacío."
        case .invalidResponse:
            return "La respuesta recibida no es una respuesta HTTP válida."
        case let .httpError(statusCode, message):
            if let message, !message.isEmpty {
                return "Error HTTP \(statusCode) de Google AI: \(message)"
            }
            return "Error HTTP \(statusCode) de Google AI."
        case .emptyContent:
            return "La respuesta de Google AI no contiene texto generado."
        }
    }
}

/// Configuración para `GoogleAIClient`.
///
/// Redacta la clave de API en `description` y `debugDescription` para evitar
/// filtraciones accidentales en logs o volcados de depuración.
public struct GoogleAIConfiguration: Equatable, Sendable, CustomStringConvertible, CustomDebugStringConvertible {
    /// Modelo Gemini recomendado por defecto.
    public static let defaultModel = "gemini-3.5-flash-lite"

    public let apiKey: String
    public let provider: GoogleAIProvider
    public let model: String

    public init(
        apiKey: String,
        provider: GoogleAIProvider = .aiStudio,
        model: String = GoogleAIConfiguration.defaultModel
    ) throws {
        let trimmedKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedKey.isEmpty else {
            throw GoogleAIError.missingAPIKey
        }

        let trimmedModel = model.trimmingCharacters(in: .whitespacesAndNewlines)
        guard
            !trimmedModel.isEmpty,
            !trimmedModel.contains("/"),
            !trimmedModel.contains("?"),
            !trimmedModel.contains("#"),
            !trimmedModel.contains(where: \.isWhitespace)
        else {
            throw GoogleAIError.invalidModel(model)
        }

        self.apiKey = trimmedKey
        self.provider = provider
        self.model = trimmedModel
    }

    /// Crea la configuración leyendo la clave desde un diccionario de variables de entorno.
    public static func fromEnvironment(
        _ environment: [String: String] = ProcessInfo.processInfo.environment,
        keyName: String = "GEMINI_API_KEY",
        provider: GoogleAIProvider = .aiStudio,
        model: String = GoogleAIConfiguration.defaultModel
    ) throws -> GoogleAIConfiguration {
        guard let rawKey = environment[keyName] else {
            throw GoogleAIError.missingAPIKey
        }
        return try GoogleAIConfiguration(
            apiKey: rawKey,
            provider: provider,
            model: model
        )
    }

    /// Construye la URL del endpoint `generateContent` según el proveedor y modelo configurados.
    public func endpointURL() throws -> URL {
        let urlString: String
        switch provider {
        case .aiStudio:
            urlString = "https://generativelanguage.googleapis.com/v1beta/models/\(model):generateContent"
        case .vertexExpress:
            urlString = "https://aiplatform.googleapis.com/v1/publishers/google/models/\(model):generateContent"
        case let .custom(baseURL):
            var base = baseURL.absoluteString
            while base.hasSuffix("/") {
                base.removeLast()
            }
            urlString = "\(base)/models/\(model):generateContent"
        }

        guard
            let url = URL(string: urlString),
            let scheme = url.scheme?.lowercased(),
            scheme == "https" || scheme == "http"
        else {
            throw GoogleAIError.invalidURL
        }
        return url
    }

    public var description: String {
        "GoogleAIConfiguration(provider: \(provider), model: \(model), apiKey: [REDACTED])"
    }

    public var debugDescription: String {
        description
    }
}

/// Cliente ligero para la API REST nativa de Google AI (Gemini).
///
/// Envía la clave de API en la cabecera `x-goog-api-key`, compatible tanto con
/// claves estándar como con las nuevas *Authentication Keys* (`AQ.`).
/// No guardes claves reales en el repositorio; léelas desde entorno, Keychain
/// o usa un proxy en tu propio backend para producción.
public struct GoogleAIClient: Sendable {
    public typealias DataLoader = @Sendable (URLRequest) async throws -> (Data, URLResponse)

    public let configuration: GoogleAIConfiguration
    private let dataLoader: DataLoader

    public init(
        configuration: GoogleAIConfiguration,
        dataLoader: @escaping DataLoader = { try await URLSession.shared.data(for: $0) }
    ) {
        self.configuration = configuration
        self.dataLoader = dataLoader
    }

    /// Crea un cliente leyendo la clave desde variables de entorno (por defecto `GEMINI_API_KEY`).
    public static func fromEnvironment(
        _ environment: [String: String] = ProcessInfo.processInfo.environment,
        keyName: String = "GEMINI_API_KEY",
        provider: GoogleAIProvider = .aiStudio,
        model: String = GoogleAIConfiguration.defaultModel,
        dataLoader: @escaping DataLoader = { try await URLSession.shared.data(for: $0) }
    ) throws -> GoogleAIClient {
        let config = try GoogleAIConfiguration.fromEnvironment(
            environment,
            keyName: keyName,
            provider: provider,
            model: model
        )
        return GoogleAIClient(configuration: config, dataLoader: dataLoader)
    }

    /// Construye la petición HTTP `POST` para `generateContent`.
    public func makeGenerateContentRequest(
        prompt: String,
        systemInstruction: String? = nil
    ) throws -> URLRequest {
        let trimmedPrompt = prompt.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedPrompt.isEmpty else {
            throw GoogleAIError.emptyPrompt
        }

        let trimmedSystemInstruction = systemInstruction?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let instructionPayload: GenerateContentRequest.Instruction?
        if let trimmedSystemInstruction, !trimmedSystemInstruction.isEmpty {
            instructionPayload = GenerateContentRequest.Instruction(
                parts: [.init(text: trimmedSystemInstruction)]
            )
        } else {
            instructionPayload = nil
        }

        let payload = GenerateContentRequest(
            systemInstruction: instructionPayload,
            contents: [
                .init(
                    role: "user",
                    parts: [.init(text: trimmedPrompt)]
                )
            ]
        )

        var request = URLRequest(url: try configuration.endpointURL())
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue(configuration.apiKey, forHTTPHeaderField: "x-goog-api-key")
        request.httpBody = try JSONEncoder().encode(payload)
        return request
    }

    /// Envía un prompt a Gemini y devuelve el texto generado por el primer candidato.
    public func generateText(
        prompt: String,
        systemInstruction: String? = nil
    ) async throws -> String {
        let request = try makeGenerateContentRequest(
            prompt: prompt,
            systemInstruction: systemInstruction
        )
        let (data, response) = try await dataLoader(request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw GoogleAIError.invalidResponse
        }

        guard (200...299).contains(httpResponse.statusCode) else {
            let apiError = try? JSONDecoder().decode(APIErrorEnvelope.self, from: data)
            throw GoogleAIError.httpError(
                statusCode: httpResponse.statusCode,
                message: apiError?.error.message
            )
        }

        let decoded = try JSONDecoder().decode(GenerateContentResponse.self, from: data)
        let text = decoded.candidates?
            .first?
            .content?
            .parts?
            .compactMap(\.text)
            .joined() ?? ""

        guard !text.isEmpty else {
            throw GoogleAIError.emptyContent
        }
        return text
    }
}

private struct GenerateContentRequest: Encodable {
    struct Part: Encodable {
        let text: String
    }

    struct Instruction: Encodable {
        let parts: [Part]
    }

    struct Content: Encodable {
        let role: String
        let parts: [Part]
    }

    let systemInstruction: Instruction?
    let contents: [Content]
}

private struct GenerateContentResponse: Decodable {
    struct Part: Decodable {
        let text: String?
    }

    struct Content: Decodable {
        let parts: [Part]?
    }

    struct Candidate: Decodable {
        let content: Content?
    }

    let candidates: [Candidate]?
}

private struct APIErrorEnvelope: Decodable {
    struct APIError: Decodable {
        let message: String?
    }

    let error: APIError
}

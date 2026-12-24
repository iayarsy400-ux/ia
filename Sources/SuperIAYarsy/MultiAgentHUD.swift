import Foundation

/// Identificador de cada nodo del diagrama multi-agente de IA Yarsy.
public enum MultiAgentNodeID: String, CaseIterable, Equatable, Hashable, Sendable {
    // 01 Interacción
    case chat
    case voice
    // 02 Orquestación
    case orchestrator
    case knowledge
    case behavior
    case registry
    // 03 Colaboración
    case agentEx = "agent-ex"
    case mcpServer = "mcp-server"
    case agentX = "agent-x"
    case agentY = "agent-y"
    case agentZ = "agent-z"
    // 04 Catálogo
    case toolFlows = "tool-flows"
    case toolDocs = "tool-docs"
    case toolAuto = "tool-auto"
    case toolCode = "tool-code"
    case toolSQL = "tool-sql"
    case toolWeb = "tool-web"
}

/// Metadatos visibles en el inspector para cada nodo del HUD.
public struct MultiAgentNodeInfo: Identifiable, Equatable, Hashable, Sendable {
    public let id: MultiAgentNodeID
    public let name: String
    public let role: String
    public let description: String
    public let tags: [String]

    public init(
        id: MultiAgentNodeID,
        name: String,
        role: String,
        description: String,
        tags: [String]
    ) {
        self.id = id
        self.name = name
        self.role = role
        self.description = description
        self.tags = tags
    }
}

/// Resultado del enrutamiento local de una orden dentro del HUD.
public struct MultiAgentRoute: Equatable, Hashable, Sendable {
    public let label: String
    public let steps: [MultiAgentNodeID]
    public let reply: String
    public let simulatedLatencyMs: Int

    public init(
        label: String,
        steps: [MultiAgentNodeID],
        reply: String,
        simulatedLatencyMs: Int
    ) {
        self.label = label
        self.steps = steps
        self.reply = reply
        self.simulatedLatencyMs = simulatedLatencyMs
    }
}

/// Entrada mostrada en la consola de eventos del HUD.
public struct MultiAgentLogEntry: Identifiable, Equatable, Sendable {
    public enum Tone: Equatable, Sendable {
        case system
        case success
        case warning
        case error
    }

    public let id: UUID
    public let timestamp: String
    public let message: String
    public let tone: Tone

    public init(
        id: UUID = UUID(),
        timestamp: String,
        message: String,
        tone: Tone
    ) {
        self.id = id
        self.timestamp = timestamp
        self.message = message
        self.tone = tone
    }
}

/// Catálogo estático de nodos y enrutamiento para la interfaz multi-agente de IA Yarsy.
public enum MultiAgentCatalog {
    public static let quickCommands: [(title: String, command: String)] = [
        ("Resumir tareas", "Resumir mis tareas con Gemini"),
        ("MCP Externo", "Ejecutar herramienta externa vía MCP"),
        ("CRM + SQL", "Consultar datos CRM y SQL"),
        ("Políticas / SOPs", "Revisar políticas y SOPs"),
        ("Automatización", "Automatizar flujo de reporte")
    ]

    public static func info(for id: MultiAgentNodeID) -> MultiAgentNodeInfo {
        switch id {
        case .chat:
            return MultiAgentNodeInfo(
                id: id,
                name: "Chat",
                role: "01 · Interacción",
                description: "Canal principal activo donde envías solicitudes o tareas en lenguaje natural hacia el núcleo IA Yarsy.",
                tags: ["Bidireccional", "Activo"]
            )
        case .voice:
            return MultiAgentNodeInfo(
                id: id,
                name: "Voz",
                role: "01 · Interacción",
                description: "Canal de voz opcional. Toca este nodo para alternar su activación visual con onda de audio.",
                tags: ["Opcional", "Alternable"]
            )
        case .orchestrator:
            return MultiAgentNodeInfo(
                id: id,
                name: "IA Yarsy Core (Gemini)",
                role: "02 · Orquestación",
                description: "Coordina toda la arquitectura: evalúa tu intención, consulta tareas y reglas, y delega al agente correcto o a Google AI (Gemini).",
                tags: ["Enrutamiento", "Contexto", "Gemini"]
            )
        case .knowledge:
            return MultiAgentNodeInfo(
                id: id,
                name: "Conocimiento",
                role: "02 · Documentos",
                description: "Base documental y lista actual de tareas disponibles para fundamentar decisiones antes de delegar.",
                tags: ["Tareas", "Catálogo", "SOPs", "Políticas", "CRM + PNR"]
            )
        case .behavior:
            return MultiAgentNodeInfo(
                id: id,
                name: "Comportamiento y Reglas",
                role: "02 · Políticas de control",
                description: "Define directrices condicionales (\"Si X → haz Y\") y prioriza el canal activo (Chat o Voz).",
                tags: ["Si X → Y", "x-goog-api-key"]
            )
        case .registry:
            return MultiAgentNodeInfo(
                id: id,
                name: "Registro de Agentes",
                role: "02 · Delegación",
                description: "Lista los agentes especialistas disponibles que IA Yarsy puede invocar según el tipo de orden.",
                tags: ["Externo", "Agente X", "Agente Y", "Agente Z"]
            )
        case .agentEx:
            return MultiAgentNodeInfo(
                id: id,
                name: "Agente Ex (mcp-proxy)",
                role: "03 · Puente externo",
                description: "Agente puente con mcp-proxy para comunicarse de forma segura mediante el protocolo MCP con servidores externos.",
                tags: ["mcp-proxy", "MCP protocol"]
            )
        case .mcpServer:
            return MultiAgentNodeInfo(
                id: id,
                name: "Servidor MCP",
                role: "Nube independiente",
                description: "Entorno de ejecución aislado que expone herramientas externas (Tool A y Tool B) mediante MCP.",
                tags: ["Tool A", "Tool B", "Cloud aislado"]
            )
        case .agentX:
            return MultiAgentNodeInfo(
                id: id,
                name: "Agente X · Datos",
                role: "03 · Especialista",
                description: "Agente enfocado en tareas operativas y consulta de datos internos mediante las herramientas 6 y 7.",
                tags: ["Tool 6", "Tool 7", "SQL"]
            )
        case .agentY:
            return MultiAgentNodeInfo(
                id: id,
                name: "Agente Y · Flujos",
                role: "03 · Especialista",
                description: "Agente conectado a Tool 1, Tool 2 y Tool 3 para flujos guiados y automatización.",
                tags: ["Tool 1", "Tool 2", "Tool 3"]
            )
        case .agentZ:
            return MultiAgentNodeInfo(
                id: id,
                name: "Agente Z · Tareas",
                role: "03 · Especialista",
                description: "Agente vinculado a GoogleAIClient para resumir, priorizar y sugerir tareas en SuperIAYarsy.",
                tags: ["Tool 5", "Gemini", "AppFeature"]
            )
        case .toolFlows:
            return MultiAgentNodeInfo(
                id: id,
                name: "Flujos y diálogos",
                role: "04 · Catálogo",
                description: "Acciones guiadas y flujos conversacionales listos para vincularse a cualquier agente.",
                tags: ["Discovery & binding"]
            )
        case .toolDocs:
            return MultiAgentNodeInfo(
                id: id,
                name: "Documentos",
                role: "04 · Catálogo",
                description: "Conectores de lectura y recuperación semántica sobre repositorios documentales.",
                tags: ["RAG", "Conocimiento"]
            )
        case .toolAuto:
            return MultiAgentNodeInfo(
                id: id,
                name: "Automatización",
                role: "04 · Catálogo",
                description: "Flujos de automatización que disparan procesos o integraciones en sistemas externos.",
                tags: ["Workflows"]
            )
        case .toolCode:
            return MultiAgentNodeInfo(
                id: id,
                name: "Código Pro",
                role: "04 · Catálogo",
                description: "Herramientas personalizadas escritas en código para lógica avanzada o transformaciones.",
                tags: ["Pro-code", "Swift"]
            )
        case .toolSQL:
            return MultiAgentNodeInfo(
                id: id,
                name: "Datos (SQL)",
                role: "04 · Catálogo",
                description: "Consultas estructuradas a bases de datos y fuentes empresariales.",
                tags: ["SQL", "CRM"]
            )
        case .toolWeb:
            return MultiAgentNodeInfo(
                id: id,
                name: "Web / Gemini API",
                role: "04 · Catálogo",
                description: "Conexión REST nativa a Google AI (Gemini) con cabecera x-goog-api-key y entorno seguro.",
                tags: ["AI Studio", "Vertex Express"]
            )
        }
    }

    /// Determina la ruta visual de nodos a partir de una orden en lenguaje natural.
    public static func pickRoute(for command: String, voiceEnabled: Bool = false) -> MultiAgentRoute {
        let query = command.lowercased()
        let entry: MultiAgentNodeID = voiceEnabled ? .voice : .chat

        if containsAny(query, ["mcp", "extern", "nube", "proxy", "tool a", "tool b"]) {
            return MultiAgentRoute(
                label: "MCP Externo",
                steps: [entry, .orchestrator, .agentEx, .mcpServer],
                reply: "Agente Ex enlazó con Servidor MCP externo vía mcp-proxy (Tool A / B).",
                simulatedLatencyMs: 340
            )
        }

        if containsAny(query, ["sql", "crm", "dato", "base", "pedido", "pnr"]) {
            return MultiAgentRoute(
                label: "Agente X → SQL",
                steps: [entry, .orchestrator, .knowledge, .agentX, .toolSQL],
                reply: "Orquestador consultó CRM+PNR y delegó en Agente X con Datos (SQL).",
                simulatedLatencyMs: 215
            )
        }

        if containsAny(query, ["auto", "flujo", "reporte", "workflow", "tool 3"]) {
            return MultiAgentRoute(
                label: "Agente Y → Flujo",
                steps: [entry, .orchestrator, .behavior, .agentY, .toolAuto],
                reply: "Regla activada. Agente Y ejecutó Tool 3 sobre el catálogo de Automatización.",
                simulatedLatencyMs: 268
            )
        }

        if containsAny(query, ["política", "politica", "sop", "doc", "guía", "guia", "catálogo", "catalogo"]) {
            return MultiAgentRoute(
                label: "Agente Z → Docs",
                steps: [entry, .orchestrator, .knowledge, .agentZ, .toolDocs],
                reply: "Agente Z recuperó la política correspondiente desde el catálogo de Documentos.",
                simulatedLatencyMs: 182
            )
        }

        if containsAny(query, ["tarea", "resum", "suger", "gemini", "prioridad"]) {
            return MultiAgentRoute(
                label: "Agente Z → Gemini",
                steps: [entry, .orchestrator, .knowledge, .agentZ, .toolWeb],
                reply: "Agente Z enrutó las tareas hacia Google AI (Gemini) con x-goog-api-key.",
                simulatedLatencyMs: 290
            )
        }

        return MultiAgentRoute(
            label: "Agente Y → Web/API",
            steps: [entry, .orchestrator, .registry, .agentY, .toolWeb],
            reply: "IA Yarsy evaluó la orden y delegó en Agente Y usando Web / Gemini API.",
            simulatedLatencyMs: 245
        )
    }

    private static func containsAny(_ text: String, _ keywords: [String]) -> Bool {
        keywords.contains { text.contains($0) }
    }
}

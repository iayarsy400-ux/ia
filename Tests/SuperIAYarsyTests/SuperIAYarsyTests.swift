import XCTest
import Clocks
import ComposableArchitecture
@testable import SuperIAYarsy

final class SuperIAYarsyTests: XCTestCase {
    func testTaskManagerAddAndRemove() {
        let manager = TaskManager()
        let fixedID = UUID(uuidString: "00000000-0000-0000-0000-000000000001")!

        let added = manager.addTask(description: "Primera tarea", id: fixedID)
        XCTAssertEqual(added, TaskItem(id: fixedID, description: "Primera tarea"))
        XCTAssertEqual(manager.tasks.count, 1)

        manager.removeTask(id: fixedID)
        XCTAssertTrue(manager.tasks.isEmpty)
    }

    @MainActor
    func testAppFeatureAddAndRemoveTask() async {
        let fixedID = UUID(uuidString: "00000000-0000-0000-0000-000000000001")!
        let store = TestStore(initialState: AppFeature.State()) {
            AppFeature()
        } withDependencies: {
            $0.uuid = .constant(fixedID)
        }

        await store.send(.addTask("  Comprar leche  ")) {
            $0.tasks.append(TaskItem(id: fixedID, description: "Comprar leche"))
        }

        await store.send(.removeTask(fixedID)) {
            $0.tasks.remove(id: fixedID)
        }
    }

    @MainActor
    func testAppFeatureIgnoresBlankTask() async {
        let store = TestStore(initialState: AppFeature.State()) {
            AppFeature()
        }

        await store.send(.addTask("   "))
    }

    func testAppRouterMatchesHomeAndTask() throws {
        XCTAssertEqual(try appRouter.match(path: "/home"), .home)

        let taskID = UUID(uuidString: "11111111-2222-3333-4444-555555555555")!
        XCTAssertEqual(try appRouter.match(path: "/tasks/\(taskID.uuidString)"), .task(taskID))
    }

    func testConcurrentTasksReturnsSortedSquares() async throws {
        let runner = ConcurrentTasks(clock: ImmediateClock())
        let results = try await runner.executeTasks(count: 5, delay: .seconds(1))
        XCTAssertEqual(results, [1, 4, 9, 16, 25])
    }

    func testMonetizationManagerRejectsEmptyKey() {
        let manager = MonetizationManager()
        XCTAssertFalse(manager.configure(apiKey: "   "))
        XCTAssertFalse(manager.isConfigured)
    }

    func testGoogleAIConfigurationRejectsEmptyKeyAndInvalidModel() {
        XCTAssertThrowsError(try GoogleAIConfiguration(apiKey: "   ")) { error in
            XCTAssertEqual(error as? GoogleAIError, .missingAPIKey)
        }

        XCTAssertThrowsError(try GoogleAIConfiguration(apiKey: "test-key", model: "bad/model")) { error in
            XCTAssertEqual(error as? GoogleAIError, .invalidModel("bad/model"))
        }
    }

    func testGoogleAIConfigurationReadsEnvironmentAndRedactsKey() throws {
        let config = try GoogleAIConfiguration.fromEnvironment(["GEMINI_API_KEY": "  AQ.example-placeholder  "])
        XCTAssertEqual(config.apiKey, "AQ.example-placeholder")
        XCTAssertEqual(config.provider, .aiStudio)
        XCTAssertFalse(config.description.contains("AQ.example-placeholder"))
        XCTAssertTrue(config.description.contains("[REDACTED]"))
    }

    func testGoogleAIClientBuildsAIStudioAndVertexExpressRequests() throws {
        let aiStudioConfig = try GoogleAIConfiguration(
            apiKey: "AQ.example-placeholder",
            provider: .aiStudio,
            model: "gemini-3.5-flash-lite"
        )
        let aiStudioClient = GoogleAIClient(configuration: aiStudioConfig)
        let aiStudioRequest = try aiStudioClient.makeGenerateContentRequest(
            prompt: "  Hola Gemini  ",
            systemInstruction: "Responde breve"
        )

        XCTAssertEqual(
            aiStudioRequest.url?.absoluteString,
            "https://generativelanguage.googleapis.com/v1beta/models/gemini-3.5-flash-lite:generateContent"
        )
        XCTAssertEqual(aiStudioRequest.httpMethod, "POST")
        XCTAssertEqual(aiStudioRequest.value(forHTTPHeaderField: "x-goog-api-key"), "AQ.example-placeholder")
        XCTAssertNil(aiStudioRequest.value(forHTTPHeaderField: "Authorization"))
        XCTAssertEqual(aiStudioRequest.value(forHTTPHeaderField: "Content-Type"), "application/json")

        let vertexConfig = try GoogleAIConfiguration(
            apiKey: "AQ.example-placeholder",
            provider: .vertexExpress,
            model: "gemini-3.8-flash"
        )
        let vertexRequest = try GoogleAIClient(configuration: vertexConfig).makeGenerateContentRequest(prompt: "Hola")
        XCTAssertEqual(
            vertexRequest.url?.absoluteString,
            "https://aiplatform.googleapis.com/v1/publishers/google/models/gemini-3.8-flash:generateContent"
        )
        XCTAssertEqual(vertexRequest.value(forHTTPHeaderField: "x-goog-api-key"), "AQ.example-placeholder")
    }

    func testGoogleAIClientDecodesResponseAndHandlesErrors() async throws {
        let config = try GoogleAIConfiguration(apiKey: "test-placeholder-key")
        let successJSON = Data(#"{"candidates":[{"content":{"parts":[{"text":"Hola "},{"text":"mundo"}]}}]}"#.utf8)

        let successClient = GoogleAIClient(configuration: config) { request in
            let response = HTTPURLResponse(
                url: request.url!,
                statusCode: 200,
                httpVersion: nil,
                headerFields: nil
            )!
            return (successJSON, response)
        }

        let text = try await successClient.generateText(prompt: "Di hola mundo")
        XCTAssertEqual(text, "Hola mundo")

        let errorJSON = Data(#"{"error":{"message":"API key invalid"}}"#.utf8)
        let errorClient = GoogleAIClient(configuration: config) { request in
            let response = HTTPURLResponse(
                url: request.url!,
                statusCode: 401,
                httpVersion: nil,
                headerFields: nil
            )!
            return (errorJSON, response)
        }

        do {
            _ = try await errorClient.generateText(prompt: "Di hola")
            XCTFail("Se esperaba un error HTTP 401")
        } catch let error as GoogleAIError {
            XCTAssertEqual(error, .httpError(statusCode: 401, message: "API key invalid"))
        }
    }

    func testGoogleAIClientRejectsEmptyPromptAndEmptyCandidates() async throws {
        let config = try GoogleAIConfiguration(apiKey: "test-placeholder-key")
        let emptyClient = GoogleAIClient(configuration: config) { request in
            let response = HTTPURLResponse(
                url: request.url!,
                statusCode: 200,
                httpVersion: nil,
                headerFields: nil
            )!
            return (Data(#"{"candidates":[]}"#.utf8), response)
        }

        do {
            _ = try await emptyClient.generateText(prompt: "   ")
            XCTFail("Se esperaba emptyPrompt")
        } catch let error as GoogleAIError {
            XCTAssertEqual(error, .emptyPrompt)
        }

        do {
            _ = try await emptyClient.generateText(prompt: "Hola")
            XCTFail("Se esperaba emptyContent")
        } catch let error as GoogleAIError {
            XCTAssertEqual(error, .emptyContent)
        }
    }

    @MainActor
    func testAppFeatureSummarizeTasks() async {
        let initialTask = TaskItem(
            id: UUID(uuidString: "00000000-0000-0000-0000-000000000001")!,
            description: "Preparar presentación"
        )
        let store = TestStore(initialState: AppFeature.State(tasks: [initialTask])) {
            AppFeature()
        } withDependencies: {
            $0.googleAI = GoogleAIDependency { _, _ in
                "Prioridad 1: Preparar presentación"
            }
        }

        await store.send(.summarizeTasks) {
            $0.isLoadingAI = true
        }

        await store.receive(.aiSummaryResponse("Prioridad 1: Preparar presentación")) {
            $0.isLoadingAI = false
            $0.aiResponse = "Prioridad 1: Preparar presentación"
        }

        await store.send(.clearAIMessage) {
            $0.aiResponse = nil
        }
    }

    @MainActor
    func testAppFeatureSuggestTasksParsesAndAppendsItems() async {
        let store = TestStore(initialState: AppFeature.State()) {
            AppFeature()
        } withDependencies: {
            $0.uuid = .incrementing
            $0.googleAI = GoogleAIDependency { _, _ in
                "1. Definir objetivo\n- Investigar opciones\n• Hacer plan"
            }
        }

        await store.send(.suggestTasks("Lanzar app")) {
            $0.isLoadingAI = true
        }

        let expectedSuggestions = ["Definir objetivo", "Investigar opciones", "Hacer plan"]
        await store.receive(.suggestedTasksResponse(expectedSuggestions)) {
            $0.isLoadingAI = false
            $0.tasks = [
                TaskItem(id: UUID(uuidString: "00000000-0000-0000-0000-000000000000")!, description: "Definir objetivo"),
                TaskItem(id: UUID(uuidString: "00000000-0000-0000-0000-000000000001")!, description: "Investigar opciones"),
                TaskItem(id: UUID(uuidString: "00000000-0000-0000-0000-000000000002")!, description: "Hacer plan")
            ]
            $0.aiResponse = "Se agregaron 3 tareas sugeridas por Gemini."
        }
    }

    @MainActor
    func testAppFeatureHandlesAIError() async {
        let task = TaskItem(
            id: UUID(uuidString: "00000000-0000-0000-0000-000000000001")!,
            description: "Revisar correo"
        )
        let store = TestStore(initialState: AppFeature.State(tasks: [task])) {
            AppFeature()
        } withDependencies: {
            $0.googleAI = GoogleAIDependency { _, _ in
                throw GoogleAIError.missingAPIKey
            }
        }

        await store.send(.summarizeTasks) {
            $0.isLoadingAI = true
        }

        await store.receive(.aiRequestFailed(GoogleAIError.missingAPIKey.localizedDescription)) {
            $0.isLoadingAI = false
            $0.aiErrorMessage = GoogleAIError.missingAPIKey.localizedDescription
        }
    }

    func testParseTaskSuggestionsStripsBulletsAndNumbering() {
        let raw = """
        - Primera tarea
        * Segunda tarea
        • Tercera tarea
        1. Cuarta tarea
        2) Quinta tarea

           
        """
        XCTAssertEqual(
            AppFeature.parseTaskSuggestions(from: raw),
            ["Primera tarea", "Segunda tarea", "Tercera tarea", "Cuarta tarea", "Quinta tarea"]
        )
    }

    func testAppRouterMatchesHUD() throws {
        XCTAssertEqual(try appRouter.match(path: "/hud"), .hud)
    }

    func testMultiAgentCatalogCoversAllNodesAndRoutes() {
        for nodeID in MultiAgentNodeID.allCases {
            let info = MultiAgentCatalog.info(for: nodeID)
            XCTAssertEqual(info.id, nodeID)
            XCTAssertFalse(info.name.isEmpty)
            XCTAssertFalse(info.description.isEmpty)
        }

        let mcpRoute = MultiAgentCatalog.pickRoute(for: "Ejecutar herramienta MCP", voiceEnabled: false)
        XCTAssertEqual(mcpRoute.label, "MCP Externo")
        XCTAssertEqual(mcpRoute.steps, [.chat, .orchestrator, .agentEx, .mcpServer])

        let voiceGeminiRoute = MultiAgentCatalog.pickRoute(for: "Resumir mis tareas", voiceEnabled: true)
        XCTAssertEqual(voiceGeminiRoute.label, "Agente Z → Gemini")
        XCTAssertEqual(voiceGeminiRoute.steps.first, .voice)
        XCTAssertEqual(voiceGeminiRoute.steps.last, .toolWeb)

        let sqlRoute = MultiAgentCatalog.pickRoute(for: "Consultar datos SQL CRM")
        XCTAssertEqual(sqlRoute.label, "Agente X → SQL")

        let autoRoute = MultiAgentCatalog.pickRoute(for: "Automatizar flujo de reporte")
        XCTAssertEqual(autoRoute.label, "Agente Y → Flujo")

        let docsRoute = MultiAgentCatalog.pickRoute(for: "Revisar políticas y SOPs")
        XCTAssertEqual(docsRoute.label, "Agente Z → Docs")
    }

    @MainActor
    func testAppFeatureRunAICommandIncludesTasksContext() async {
        let task = TaskItem(
            id: UUID(uuidString: "00000000-0000-0000-0000-000000000001")!,
            description: "Enviar cotización"
        )
        let store = TestStore(initialState: AppFeature.State(tasks: [task])) {
            AppFeature()
        } withDependencies: {
            $0.googleAI = GoogleAIDependency { prompt, _ in
                prompt.contains("Enviar cotización") ? "Ruta completada" : "Falta contexto"
            }
        }

        await store.send(.runAICommand("Resumir pendientes")) {
            $0.isLoadingAI = true
        }

        await store.receive(.aiSummaryResponse("Ruta completada")) {
            $0.isLoadingAI = false
            $0.aiResponse = "Ruta completada"
        }
    }
}

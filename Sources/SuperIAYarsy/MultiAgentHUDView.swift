import SwiftUI
import ComposableArchitecture

private enum HUDPalette {
    static let background = Color(red: 4 / 255, green: 8 / 255, blue: 14 / 255)
    static let panel = Color(red: 8 / 255, green: 18 / 255, blue: 28 / 255, opacity: 0.85)
    static let card = Color(red: 10 / 255, green: 24 / 255, blue: 38 / 255, opacity: 0.78)
    static let consoleBg = Color(red: 2 / 255, green: 6 / 255, blue: 12 / 255, opacity: 0.9)
    static let cyan = Color(red: 0 / 255, green: 229 / 255, blue: 255 / 255)
    static let teal = Color(red: 0 / 255, green: 245 / 255, blue: 196 / 255)
    static let amber = Color(red: 255 / 255, green: 184 / 255, blue: 77 / 255)
    static let violet = Color(red: 167 / 255, green: 139 / 255, blue: 250 / 255)
    static let text = Color(red: 230 / 255, green: 247 / 255, blue: 255 / 255)
    static let muted = Color(red: 108 / 255, green: 147 / 255, blue: 165 / 255)
    static let border = Color(red: 0 / 255, green: 229 / 255, blue: 255 / 255, opacity: 0.2)
}

/// Interfaz HUD multi-agente para SuperIAYarsy inspirada en la arquitectura WxO.
/// Incluye visualización de rutas, alternancia de voz, inspector de nodos y
/// consola de comandos con modo simulación o Gemini real (`GEMINI_API_KEY`).
public struct MultiAgentHUDView: View {
    public let store: StoreOf<AppFeature>

    @State private var selectedNode: MultiAgentNodeID = .orchestrator
    @State private var activeNodes: Set<MultiAgentNodeID> = []
    @State private var voiceEnabled = false
    @State private var useLiveGemini = false
    @State private var hudStateText = "EN ESPERA"
    @State private var hudRouteText = "—"
    @State private var hudLatencyText = "0 ms"
    @State private var commandInput = ""
    @State private var logs: [MultiAgentLogEntry] = [
        MultiAgentLogEntry(
            timestamp: "INIT",
            message: "Núcleo IA Yarsy listo. Selecciona un comando para trazar la ruta.",
            tone: .system
        )
    ]
    @State private var outerRotation = 0.0
    @State private var innerRotation = 0.0
    @State private var waveActive = false
    @State private var routeTask: _Concurrency.Task<Void, Never>?
    @State private var lastCommandStart: Date?

    public init(store: StoreOf<AppFeature>) {
        self.store = store
    }

    public var body: some View {
        WithPerceptionTracking {
            ZStack {
                HUDPalette.background.ignoresSafeArea()
                RadialGradient(
                    colors: [HUDPalette.cyan.opacity(0.11), .clear],
                    center: .topLeading,
                    startRadius: 20,
                    endRadius: 360
                )
                .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 14) {
                        headerSection
                        interactionPanel
                        orchestrationPanel
                        collaborationPanel
                        catalogPanel
                        inspectorPanel
                        consolePanel
                    }
                    .padding(16)
                }
            }
            .navigationTitle("HUD Multi-Agente")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                withAnimation(.linear(duration: 18).repeatForever(autoreverses: false)) {
                    outerRotation = 360
                }
                withAnimation(.linear(duration: 7).repeatForever(autoreverses: false)) {
                    innerRotation = -360
                }
                withAnimation(.easeInOut(duration: 0.7).repeatForever(autoreverses: true)) {
                    waveActive = true
                }
            }
            .onDisappear {
                routeTask?.cancel()
            }
            .onChange(of: store.aiResponse) { newResponse in
                guard let newResponse, !newResponse.isEmpty else { return }
                hudStateText = "LISTO"
                if let start = lastCommandStart {
                    hudLatencyText = "\(Int(Date().timeIntervalSince(start) * 1000)) ms"
                    lastCommandStart = nil
                }
                appendLog(newResponse, tone: .success)
            }
            .onChange(of: store.aiErrorMessage) { newError in
                guard let newError, !newError.isEmpty else { return }
                hudStateText = "ERROR"
                if let start = lastCommandStart {
                    hudLatencyText = "\(Int(Date().timeIntervalSince(start) * 1000)) ms"
                    lastCommandStart = nil
                }
                appendLog(newError, tone: .error)
            }
        }
    }

    // MARK: - Header

    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Circle()
                    .fill(HUDPalette.cyan)
                    .frame(width: 9, height: 9)
                    .shadow(color: HUDPalette.cyan.opacity(0.9), radius: 6)

                VStack(alignment: .leading, spacing: 2) {
                    Text("IA YARSY // MULTI-AGENT HUD")
                        .font(.system(.subheadline, design: .monospaced))
                        .fontWeight(.semibold)
                        .foregroundStyle(HUDPalette.text)
                    Text("Orquestación Gemini · \(store.tasks.count) tareas")
                        .font(.system(.caption2, design: .monospaced))
                        .foregroundStyle(HUDPalette.muted)
                }
                Spacer()
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    statPill(title: "Estado", value: hudStateText, accent: hudStateText == "ERROR" ? .red : HUDPalette.cyan)
                    statPill(title: "Ruta", value: hudRouteText, accent: HUDPalette.teal)
                    statPill(title: "Latencia", value: hudLatencyText, accent: HUDPalette.cyan)
                }
            }
        }
        .padding(14)
        .background(HUDPalette.panel)
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(HUDPalette.border, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    // MARK: - 01 Interacción

    private var interactionPanel: some View {
        panelContainer(number: "01", title: "Interacción") {
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                nodeCard(
                    id: .chat,
                    title: "Chat",
                    subtitle: "Canal activo",
                    chips: []
                )

                Button {
                    voiceEnabled.toggle()
                    selectedNode = .voice
                    appendLog(
                        voiceEnabled ? "Canal de voz activado." : "Canal de voz en espera.",
                        tone: voiceEnabled ? .warning : .system
                    )
                } label: {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("Voz")
                                .font(.system(.caption, design: .default))
                                .fontWeight(.semibold)
                                .foregroundStyle(HUDPalette.text)
                            Spacer()
                            statusDot(isActive: activeNodes.contains(.voice), isVoiceOn: voiceEnabled)
                        }
                        Text(voiceEnabled ? "Escucha activa" : "Opcional · tocar")
                            .font(.system(.caption2, design: .monospaced))
                            .foregroundStyle(voiceEnabled ? HUDPalette.amber : HUDPalette.muted)
                        if voiceEnabled {
                            waveformView
                        }
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(voiceEnabled ? HUDPalette.amber.opacity(0.12) : HUDPalette.card)
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .stroke(
                                voiceEnabled ? HUDPalette.amber : (selectedNode == .voice ? HUDPalette.cyan : HUDPalette.border),
                                lineWidth: 1
                            )
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var waveformView: some View {
        HStack(spacing: 3) {
            ForEach(0..<5, id: \.self) { index in
                Capsule()
                    .fill(HUDPalette.amber)
                    .frame(width: 3, height: waveActive ? CGFloat(index.isMultiple(of: 2) ? 14 : 8) : 5)
            }
        }
        .frame(height: 16)
    }

    // MARK: - 02 Orquestación

    private var orchestrationPanel: some View {
        panelContainer(number: "02", title: "Orquestación") {
            VStack(spacing: 12) {
                Button {
                    selectedNode = .orchestrator
                } label: {
                    ZStack {
                        Circle()
                            .stroke(
                                HUDPalette.cyan.opacity(0.45),
                                style: StrokeStyle(lineWidth: 1.2, dash: [6, 4])
                            )
                            .frame(width: 118, height: 118)
                            .rotationEffect(.degrees(outerRotation))

                        Circle()
                            .trim(from: 0, to: 0.35)
                            .stroke(activeNodes.contains(.orchestrator) ? HUDPalette.teal : HUDPalette.cyan, lineWidth: 2)
                            .frame(width: 96, height: 96)
                            .rotationEffect(.degrees(innerRotation))

                        Circle()
                            .fill(
                                RadialGradient(
                                    colors: [
                                        (activeNodes.contains(.orchestrator) ? HUDPalette.teal : HUDPalette.cyan).opacity(0.24),
                                        HUDPalette.background
                                    ],
                                    center: .center,
                                    startRadius: 4,
                                    endRadius: 48
                                )
                            )
                            .frame(width: 88, height: 88)
                            .overlay(
                                Circle()
                                    .stroke(
                                        activeNodes.contains(.orchestrator) ? HUDPalette.teal : HUDPalette.cyan.opacity(0.5),
                                        lineWidth: 1
                                    )
                            )

                        VStack(spacing: 2) {
                            Text("IA YARSY")
                                .font(.system(.caption, design: .monospaced))
                                .fontWeight(.bold)
                                .foregroundStyle(activeNodes.contains(.orchestrator) ? HUDPalette.teal : HUDPalette.cyan)
                            Text("Gemini Core")
                                .font(.system(.caption2, design: .default))
                                .foregroundStyle(HUDPalette.muted)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 4)
                }
                .buttonStyle(.plain)

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    nodeCard(
                        id: .knowledge,
                        title: "Conocimiento",
                        subtitle: nil,
                        chips: [("Tareas", HUDPalette.cyan), ("SOPs", HUDPalette.muted), ("Políticas", HUDPalette.muted), ("CRM", HUDPalette.muted)]
                    )
                    nodeCard(
                        id: .behavior,
                        title: "Reglas",
                        subtitle: "Si X → haz Y",
                        chips: [(voiceEnabled ? "Canal: Voz" : "Canal: Chat", voiceEnabled ? HUDPalette.amber : HUDPalette.cyan)]
                    )
                }

                nodeCard(
                    id: .registry,
                    title: "Registro de agentes",
                    subtitle: nil,
                    chips: [("Externo", HUDPalette.teal), ("Agente X", HUDPalette.muted), ("Agente Y", HUDPalette.muted), ("Agente Z", HUDPalette.muted)]
                )
            }
        }
    }

    // MARK: - 03 Colaboración

    private var collaborationPanel: some View {
        panelContainer(number: "03", title: "Colaboración") {
            VStack(spacing: 10) {
                VStack(spacing: 8) {
                    HStack(spacing: 8) {
                        nodeCard(
                            id: .agentEx,
                            title: "Agente Ex",
                            subtitle: "mcp-proxy",
                            chips: []
                        )
                        Text("↔ MCP")
                            .font(.system(.caption2, design: .monospaced))
                            .foregroundStyle(HUDPalette.teal)
                        nodeCard(
                            id: .mcpServer,
                            title: "Servidor MCP",
                            subtitle: "Nube aislada",
                            chips: [("Tool A", HUDPalette.teal), ("Tool B", HUDPalette.teal)]
                        )
                    }
                }
                .padding(8)
                .background(HUDPalette.teal.opacity(0.05))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(HUDPalette.teal.opacity(0.35), lineWidth: 1)
                )
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                nodeCard(
                    id: .agentX,
                    title: "Agente X · Datos",
                    subtitle: nil,
                    chips: [("Tool 6", HUDPalette.muted), ("Tool 7", HUDPalette.muted)]
                )

                nodeCard(
                    id: .agentY,
                    title: "Agente Y · Flujos",
                    subtitle: nil,
                    chips: [("Tool 1", HUDPalette.muted), ("Tool 2", HUDPalette.muted), ("Tool 3", HUDPalette.violet)]
                )

                nodeCard(
                    id: .agentZ,
                    title: "Agente Z · Tareas",
                    subtitle: nil,
                    chips: [("Tool 5", HUDPalette.muted), ("Gemini", HUDPalette.cyan)]
                )
            }
        }
    }

    // MARK: - 04 Catálogo

    private var catalogPanel: some View {
        let items: [(MultiAgentNodeID, String)] = [
            (.toolFlows, "Flujos y diálogos"),
            (.toolDocs, "Documentos"),
            (.toolAuto, "Automatización"),
            (.toolCode, "Código Pro"),
            (.toolSQL, "Datos (SQL)"),
            (.toolWeb, "Web / Gemini API")
        ]

        return panelContainer(number: "04", title: "Catálogo") {
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                ForEach(items, id: \.0) { id, label in
                    nodeCard(id: id, title: label, subtitle: nil, chips: [])
                }
            }
        }
    }

    // MARK: - Inspector

    private var inspectorPanel: some View {
        let info = MultiAgentCatalog.info(for: selectedNode)

        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(info.name)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundStyle(HUDPalette.cyan)
                Spacer()
                Text(info.role)
                    .font(.system(.caption2, design: .monospaced))
                    .foregroundStyle(HUDPalette.muted)
            }
            Text(info.description)
                .font(.caption)
                .foregroundStyle(HUDPalette.text.opacity(0.9))
            chipWrap(info.tags.map { ($0, HUDPalette.cyan) })
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(HUDPalette.panel)
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(HUDPalette.border, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    // MARK: - Consola de comandos

    private var consolePanel: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("CONSOLA DE COMANDOS")
                    .font(.system(.caption2, design: .monospaced))
                    .foregroundStyle(HUDPalette.cyan)
                Spacer()
                Toggle("Gemini real", isOn: $useLiveGemini)
                    .font(.system(.caption2, design: .monospaced))
                    .foregroundStyle(HUDPalette.text)
                    .tint(HUDPalette.teal)
                    .labelsHidden()
                Text(useLiveGemini ? "Gemini real" : "Simulación")
                    .font(.system(.caption2, design: .monospaced))
                    .foregroundStyle(useLiveGemini ? HUDPalette.teal : HUDPalette.muted)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(MultiAgentCatalog.quickCommands, id: \.title) { item in
                        Button {
                            commandInput = item.command
                            executeCommand(item.command)
                        } label: {
                            Text(item.title)
                                .font(.system(.caption2, design: .monospaced))
                                .foregroundStyle(HUDPalette.text)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(HUDPalette.cyan.opacity(0.08))
                                .overlay(
                                    Capsule().stroke(HUDPalette.border, lineWidth: 1)
                                )
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            VStack(alignment: .leading, spacing: 5) {
                ForEach(logs) { entry in
                    HStack(alignment: .top, spacing: 6) {
                        Text("[\(entry.timestamp)]")
                            .foregroundStyle(HUDPalette.muted)
                        Text(entry.message)
                            .foregroundStyle(logColor(for: entry.tone))
                    }
                    .font(.system(.caption2, design: .monospaced))
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(10)
            .background(HUDPalette.consoleBg)
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(HUDPalette.border, lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

            if store.isLoadingAI {
                HStack(spacing: 8) {
                    ProgressView()
                        .tint(HUDPalette.teal)
                    Text("Consultando a Gemini...")
                        .font(.system(.caption2, design: .monospaced))
                        .foregroundStyle(HUDPalette.teal)
                }
            }

            HStack(spacing: 8) {
                TextField("Escribe una orden para IA Yarsy...", text: $commandInput)
                    .font(.system(.caption, design: .monospaced))
                    .foregroundStyle(HUDPalette.text)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 9)
                    .background(HUDPalette.consoleBg)
                    .overlay(
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .stroke(HUDPalette.border, lineWidth: 1)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .onSubmit {
                        executeCommand(commandInput)
                    }

                Button("Ejecutar") {
                    executeCommand(commandInput)
                }
                .font(.system(.caption, design: .monospaced))
                .fontWeight(.semibold)
                .foregroundStyle(HUDPalette.cyan)
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .background(HUDPalette.cyan.opacity(0.14))
                .overlay(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .stroke(HUDPalette.cyan, lineWidth: 1)
                )
                .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
            }
        }
        .padding(14)
        .background(HUDPalette.panel)
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(HUDPalette.border, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    // MARK: - Helpers

    private func panelContainer<Content: View>(
        number: String,
        title: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(number)
                    .foregroundStyle(HUDPalette.cyan)
                Spacer()
                Text(title.uppercased())
                    .foregroundStyle(HUDPalette.muted)
            }
            .font(.system(.caption2, design: .monospaced))
            .padding(.bottom, 6)
            .overlay(
                Rectangle()
                    .fill(HUDPalette.cyan.opacity(0.15))
                    .frame(height: 1),
                alignment: .bottom
            )

            content()
        }
        .padding(14)
        .background(HUDPalette.panel)
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(HUDPalette.border, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func nodeCard(
        id: MultiAgentNodeID,
        title: String,
        subtitle: String?,
        chips: [(String, Color)]
    ) -> some View {
        let isSelected = selectedNode == id
        let isActive = activeNodes.contains(id)

        return Button {
            selectedNode = id
        } label: {
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 6) {
                    Text(title)
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundStyle(HUDPalette.text)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                    Spacer(minLength: 2)
                    statusDot(isActive: isActive, isVoiceOn: false)
                }

                if let subtitle {
                    Text(subtitle)
                        .font(.system(.caption2, design: .monospaced))
                        .foregroundStyle(HUDPalette.muted)
                }

                if !chips.isEmpty {
                    chipWrap(chips)
                }
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(isActive ? HUDPalette.teal.opacity(0.12) : (isSelected ? HUDPalette.cyan.opacity(0.08) : HUDPalette.card))
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(isActive ? HUDPalette.teal : (isSelected ? HUDPalette.cyan : HUDPalette.border), lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func chipWrap(_ chips: [(String, Color)]) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 4) {
                ForEach(Array(chips.enumerated()), id: \.offset) { _, chip in
                    Text(chip.0)
                        .font(.system(.caption2, design: .monospaced))
                        .foregroundStyle(chip.1)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(chip.1.opacity(0.1))
                        .overlay(
                            RoundedRectangle(cornerRadius: 4, style: .continuous)
                                .stroke(chip.1.opacity(0.35), lineWidth: 0.8)
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
                }
            }
        }
    }

    private func statPill(title: String, value: String, accent: Color) -> some View {
        HStack(spacing: 6) {
            Text(title)
                .foregroundStyle(HUDPalette.muted)
            Text(value)
                .foregroundStyle(accent)
                .fontWeight(.semibold)
        }
        .font(.system(.caption2, design: .monospaced))
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(HUDPalette.card)
        .overlay(Capsule().stroke(HUDPalette.border, lineWidth: 1))
        .clipShape(Capsule())
    }

    private func statusDot(isActive: Bool, isVoiceOn: Bool) -> some View {
        Circle()
            .fill(isActive ? HUDPalette.teal : (isVoiceOn ? HUDPalette.amber : HUDPalette.muted.opacity(0.5)))
            .frame(width: 7, height: 7)
            .shadow(color: isActive ? HUDPalette.teal : (isVoiceOn ? HUDPalette.amber : .clear), radius: 4)
    }

    private func logColor(for tone: MultiAgentLogEntry.Tone) -> Color {
        switch tone {
        case .system: return HUDPalette.cyan
        case .success: return HUDPalette.teal
        case .warning: return HUDPalette.amber
        case .error: return .red
        }
    }

    private func appendLog(_ message: String, tone: MultiAgentLogEntry.Tone) {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss"
        let entry = MultiAgentLogEntry(
            timestamp: formatter.string(from: Date()),
            message: message,
            tone: tone
        )
        logs.append(entry)
        if logs.count > 16 {
            logs.removeFirst(logs.count - 16)
        }
    }

    private func executeCommand(_ rawCommand: String) {
        let clean = rawCommand.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }
        commandInput = ""

        routeTask?.cancel()
        activeNodes = []

        let route = MultiAgentCatalog.pickRoute(for: clean, voiceEnabled: voiceEnabled)
        hudStateText = "ENRUTANDO"
        hudRouteText = route.label
        hudLatencyText = "..."
        appendLog("> \"\(clean)\"", tone: .system)

        let liveMode = useLiveGemini
        lastCommandStart = liveMode ? Date() : nil
        if liveMode {
            store.send(.runAICommand(clean))
        }

        routeTask = _Concurrency.Task {
            for step in route.steps {
                if _Concurrency.Task.isCancelled { return }
                await MainActor.run {
                    activeNodes.insert(step)
                    selectedNode = step
                }
                try? await _Concurrency.Task.sleep(nanoseconds: 280_000_000)
            }

            if _Concurrency.Task.isCancelled { return }
            if !liveMode {
                await MainActor.run {
                    hudStateText = "LISTO"
                    hudLatencyText = "\(route.simulatedLatencyMs) ms"
                    appendLog(route.reply, tone: .success)
                }
            }
        }
    }
}

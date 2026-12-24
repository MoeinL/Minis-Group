import Foundation
import Combine

@MainActor
final class GroupChatStore: ObservableObject {
    static let shared = GroupChatStore()
    static let maxParticipants = 10

    @Published var personas: [GroupAgentPersona] = []
    @Published var threads: [GroupChatThread] = []
    @Published private(set) var activeSendingThreadIds: Set<UUID> = []

    private var activeTasks: [UUID: Task<Void, Never>] = [:]
    private let fileURL: URL

    private init() {
        let fm = FileManager.default
        let base = (try? fm.url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true))
            ?? fm.temporaryDirectory
        let dir = base.appendingPathComponent("MinisGroupChat", isDirectory: true)
        try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
        self.fileURL = dir.appendingPathComponent("group_chat_v1.json")
        load()
    }

    // MARK: - Persistence

    private func load() {
        guard let data = try? Data(contentsOf: fileURL),
              let snap = try? JSONDecoder().decode(GroupChatSnapshot.self, from: data) else {
            self.personas = GroupAgentPersona.starterPersonas()
            self.threads = []
            save()
            return
        }
        self.personas = snap.personas.isEmpty ? GroupAgentPersona.starterPersonas() : snap.personas
        self.threads = snap.threads.map { thread in
            var t = thread
            t.messages = t.messages.map { m in
                var msg = m
                if msg.isStreaming {
                    msg.isStreaming = false
                    if msg.text.isEmpty && msg.errorText == nil {
                        msg.errorText = "上次生成已中断"
                    }
                }
                return msg
            }
            return t
        }
    }

    private func save() {
        let snap = GroupChatSnapshot(personas: personas, threads: threads)
        guard let data = try? JSONEncoder().encode(snap) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }

    // MARK: - Personas CRUD

    func persona(for id: UUID) -> GroupAgentPersona? {
        personas.first(where: { $0.id == id })
    }

    func upsertPersona(_ persona: GroupAgentPersona) {
        if let idx = personas.firstIndex(where: { $0.id == persona.id }) {
            personas[idx] = persona
        } else {
            personas.append(persona)
        }
        save()
    }

    func deletePersonas(at offsets: IndexSet) {
        let removedIds = Set(offsets.map { personas[$0].id })
        personas.remove(atOffsets: offsets)
        for i in threads.indices {
            threads[i].participantIds.removeAll { removedIds.contains($0) }
        }
        save()
    }

    // MARK: - Threads CRUD

    @discardableResult
    func createThread(title: String, participantIds: [UUID]) -> GroupChatThread {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let capped = Array(participantIds.prefix(Self.maxParticipants))
        let names = capped.compactMap { persona(for: $0)?.name }
        let autoTitle: String
        if !trimmed.isEmpty {
            autoTitle = trimmed
        } else if names.isEmpty {
            autoTitle = "新群聊"
        } else if names.count <= 3 {
            autoTitle = names.joined(separator: "、")
        } else {
            autoTitle = "\(names.prefix(2).joined(separator: "、"))等\(names.count)人"
        }
        let thread = GroupChatThread(title: autoTitle, participantIds: capped)
        threads.insert(thread, at: 0)
        save()
        return thread
    }

    func deleteThreads(at offsets: IndexSet) {
        for idx in offsets {
            let id = threads[idx].id
            stopSending(threadId: id)
        }
        threads.remove(atOffsets: offsets)
        save()
    }

    func updateParticipants(threadId: UUID, participantIds: [UUID]) {
        guard let idx = threads.firstIndex(where: { $0.id == threadId }) else { return }
        threads[idx].participantIds = Array(participantIds.prefix(Self.maxParticipants))
        threads[idx].updatedAt = Date()
        save()
    }

    func clearMessages(threadId: UUID) {
        stopSending(threadId: threadId)
        guard let idx = threads.firstIndex(where: { $0.id == threadId }) else { return }
        threads[idx].messages = []
        threads[idx].updatedAt = Date()
        save()
    }

    func stopSending(threadId: UUID) {
        activeTasks[threadId]?.cancel()
        activeTasks[threadId] = nil
        activeSendingThreadIds.remove(threadId)
        if let idx = threads.firstIndex(where: { $0.id == threadId }) {
            for mIdx in threads[idx].messages.indices where threads[idx].messages[mIdx].isStreaming {
                threads[idx].messages[mIdx].isStreaming = false
                if threads[idx].messages[mIdx].text.isEmpty && threads[idx].messages[mIdx].errorText == nil {
                    threads[idx].messages[mIdx].errorText = "已停止"
                }
            }
        }
        save()
    }

    // MARK: - Sending & Concurrent Multi-Agent Execution

    func sendMessage(threadId: UUID, text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty,
              let tIdx = threads.firstIndex(where: { $0.id == threadId }) else { return }

        // Stop previous active turn in the same thread cleanly.
        stopSending(threadId: threadId)

        let userMsg = GroupChatMessage(
            role: .user,
            senderPersonaId: nil,
            senderName: "我",
            senderEmoji: "👤",
            senderColorHex: "#8E8E93",
            text: trimmed
        )
        threads[tIdx].messages.append(userMsg)
        threads[tIdx].updatedAt = Date()

        let members = threads[tIdx].participantIds.compactMap { persona(for: $0) }
        guard !members.isEmpty else {
            save()
            return
        }

        // Targeted @mention filtering: if user mentions one or more members, only they reply.
        let mentioned = members.filter { trimmed.contains("@\($0.name)") }
        let responders = mentioned.isEmpty ? members : mentioned

        // Snapshot history before appending placeholders.
        let historySnapshot = Array(threads[tIdx].messages.suffix(24))

        // Append streaming placeholder message for each responding persona in order.
        var placeholderIds: [(persona: GroupAgentPersona, messageId: UUID)] = []
        for member in responders {
            let msg = GroupChatMessage(
                role: .assistant,
                senderPersonaId: member.id,
                senderName: member.name,
                senderEmoji: member.emoji,
                senderColorHex: member.colorHex,
                text: "",
                modelLabel: nil,
                errorText: nil,
                isStreaming: true
            )
            threads[tIdx].messages.append(msg)
            placeholderIds.append((persona: member, messageId: msg.id))
        }
        save()

        activeSendingThreadIds.insert(threadId)

        let task = Task { [weak self] in
            guard let self else { return }
            let memberNames = members.map { $0.name }.joined(separator: "、")

            await withTaskGroup(of: Void.self) { group in
                for item in placeholderIds {
                    group.addTask {
                        await self.runPersonaReply(
                            threadId: threadId,
                            messageId: item.messageId,
                            persona: item.persona,
                            memberNames: memberNames,
                            history: historySnapshot
                        )
                    }
                }
            }

            await MainActor.run {
                self.activeSendingThreadIds.remove(threadId)
                self.activeTasks[threadId] = nil
                self.save()
            }
        }
        activeTasks[threadId] = task
    }

    private func runPersonaReply(
        threadId: UUID,
        messageId: UUID,
        persona: GroupAgentPersona,
        memberNames: String,
        history: [GroupChatMessage]
    ) async {
        let candidates = resolveCandidateEntryIds(for: persona, sessionId: "\(threadId.uuidString)-\(persona.id.uuidString)")
        guard !candidates.isEmpty else {
            updateMessage(threadId: threadId, messageId: messageId) { msg in
                msg.isStreaming = false
                msg.errorText = "还没有可用的 AI 模型，请先到 OpenMinis「设定 → AI 服务商」添加 Key 或登录。"
            }
            return
        }

        let systemPrompt = buildSystemPrompt(for: persona, memberNames: memberNames)
        let llmMessages = buildLLMMessages(history: history, currentPersona: persona)
        var lastError = "全部候选模型均调用失败"

        for entryId in candidates {
            if Task.isCancelled { return }
            let store = ProviderConfigStore.shared
            guard let entry = store.entry(for: entryId) else { continue }
            let instLabel = store.instance(for: entry.providerInstanceId)?.label ?? ""
            let label = instLabel.isEmpty ? entry.model.displayName : "\(instLabel) · \(entry.model.displayName)"

            updateMessage(threadId: threadId, messageId: messageId) { msg in
                msg.modelLabel = label
                msg.errorText = nil
                msg.text = ""
                msg.isStreaming = true
            }

            do {
                let provider = try await LLMProviderFactory.makeProvider(for: entry, sessionId: threadId.uuidString)
                let stream = try await provider.streamMessage(
                    messages: llmMessages,
                    systemPrompt: systemPrompt,
                    maxTokens: 2048,
                    temperature: nil
                )
                var accumulated = ""
                for try await chunk in stream {
                    if Task.isCancelled { return }
                    if case .text(let delta) = chunk {
                        accumulated += delta
                        let snapshot = accumulated
                        updateMessage(threadId: threadId, messageId: messageId) { msg in
                            msg.text = snapshot
                        }
                    }
                }
                let finalTrimmed = accumulated.trimmingCharacters(in: .whitespacesAndNewlines)
                if finalTrimmed.isEmpty {
                    lastError = "\(label)：返回了空内容"
                    continue
                }
                updateMessage(threadId: threadId, messageId: messageId) { msg in
                    msg.text = finalTrimmed
                    msg.isStreaming = false
                    msg.errorText = nil
                }
                return
            } catch {
                if Task.isCancelled { return }
                lastError = "\(label)：\(error.localizedDescription)"
                continue
            }
        }

        updateMessage(threadId: threadId, messageId: messageId) { msg in
            msg.isStreaming = false
            msg.errorText = lastError
        }
    }

    private func updateMessage(
        threadId: UUID,
        messageId: UUID,
        _ mutate: (inout GroupChatMessage) -> Void
    ) {
        guard let tIdx = threads.firstIndex(where: { $0.id == threadId }),
              let mIdx = threads[tIdx].messages.firstIndex(where: { $0.id == messageId }) else { return }
        mutate(&threads[tIdx].messages[mIdx])
        threads[tIdx].updatedAt = Date()
    }

    // MARK: - Candidate Fallback Chain (Directly reusing OpenMinis ProviderConfigStore)

    private func resolveCandidateEntryIds(for persona: GroupAgentPersona, sessionId: String) -> [String] {
        let store = ProviderConfigStore.shared
        var ordered: [String] = []
        var seen: Set<String> = []

        func appendIfAvailable(_ entryId: String) {
            guard !seen.contains(entryId),
                  let entry = store.entry(for: entryId),
                  !entry.isHidden,
                  let inst = store.instance(for: entry.providerInstanceId),
                  inst.isEnabled,
                  inst.hasAnyCredential else { return }
            seen.insert(entryId)
            ordered.append(entryId)
        }

        // 1. Persona's preferred ModelGroup (respecting fallback / loadBalance order).
        if let groupId = persona.preferredModelGroupId,
           let group = store.modelGroups.first(where: { $0.id == groupId }),
           let first = ModelGroupRouter.resolve(group: group, sessionId: sessionId, store: store) {
            appendIfAvailable(first)
            var current = first
            for _ in 0..<group.memberEntryIds.count {
                guard let next = ModelGroupRouter.nextFallback(group: group, currentEntryId: current, store: store),
                      !seen.contains(next) else { break }
                appendIfAvailable(next)
                current = next
            }
        }

        // 2. Persona's preferred single ModelEntry.
        if let entryId = persona.preferredModelEntryId {
            appendIfAvailable(entryId)
        }

        // 3. Fallback across all remaining enabled & credentialed entries in OpenMinis.
        for entry in store.modelEntries {
            appendIfAvailable(entry.id)
        }

        return ordered
    }

    // MARK: - Prompt Builders

    private func buildSystemPrompt(for persona: GroupAgentPersona, memberNames: String) -> String {
        var parts: [String] = []
        parts.append("你正在一个多智能体群聊中，你的名字是「\(persona.name)」。")
        parts.append("本群成员：\(memberNames)。")
        parts.append("只以「\(persona.name)」的身份直接回复，不要在开头自报「\(persona.name)：」。保持简洁、自然、有观点。")

        let soul = persona.soulMarkdown.trimmingCharacters(in: .whitespacesAndNewlines)
        if !soul.isEmpty {
            parts.append("## SOUL\n\(soul)")
        }
        let memory = persona.memoryMarkdown.trimmingCharacters(in: .whitespacesAndNewlines)
        if !memory.isEmpty {
            parts.append("## MEMORY\n\(memory)")
        }
        let user = persona.userMarkdown.trimmingCharacters(in: .whitespacesAndNewlines)
        if !user.isEmpty {
            parts.append("## USER\n\(user)")
        }

        // Inject OpenMinis global memory (GLOBAL.md + latest 3 daily logs) so group chat agents share context with single chats.
        let globalContext = Self.loadOpenMinisGlobalMemoryContext()
        if !globalContext.isEmpty {
            parts.append(globalContext)
        }
        return parts.joined(separator: "\n\n")
    }

    private static func loadOpenMinisGlobalMemoryContext() -> String {
        let memDir: URL = AIChatViewModel.minisMemoryPersistentDir
        let fm = FileManager.default
        var sections: [String] = []

        let globalFile = memDir.appendingPathComponent("GLOBAL.md")
        if fm.fileExists(atPath: globalFile.path),
           let content = try? String(contentsOf: globalFile, encoding: .utf8) {
            let trimmed = content.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines)
            if !trimmed.isEmpty {
                let capped = trimmed.count > 6000 ? String(trimmed.prefix(6000)) + "\n...(truncated)" : trimmed
                sections.append("### GLOBAL.md\n\(capped)")
            }
        }

        if let files = try? fm.contentsOfDirectory(at: memDir, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles]) {
            let mdFiles: [URL] = files.filter { (url: URL) -> Bool in
                url.pathExtension == "md" && url.lastPathComponent != "GLOBAL.md"
            }
            let dailyFiles = mdFiles.sorted { (a: URL, b: URL) -> Bool in
                a.lastPathComponent > b.lastPathComponent
            }.prefix(3)
            for file in dailyFiles {
                guard let content = try? String(contentsOf: file, encoding: .utf8) else { continue }
                let trimmed = content.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines)
                guard !trimmed.isEmpty else { continue }
                let lines = trimmed.components(separatedBy: CharacterSet.newlines)
                let preview = lines.prefix(200).joined(separator: "\n")
                let suffix = lines.count > 200 ? "\n...(truncated)" : ""
                sections.append("### \(file.lastPathComponent)\n\(preview)\(suffix)")
            }
        }

        guard !sections.isEmpty else { return "" }
        return "## 全局记忆（与单聊互通）\n以下是用户在主助手单聊中的全局记忆与最近 3 天日志，仅作为背景上下文参考：\n\n" + sections.joined(separator: "\n\n")
    }

    private func buildLLMMessages(history: [GroupChatMessage], currentPersona: GroupAgentPersona) -> [LLMMessage] {
        var result: [LLMMessage] = []
        for msg in history {
            let cleanText = msg.text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !cleanText.isEmpty else { continue }
            if msg.role == .user {
                result.append(LLMMessage(role: .user, content: cleanText))
            } else if msg.senderPersonaId == currentPersona.id {
                result.append(LLMMessage(role: .assistant, content: cleanText))
            } else {
                // Frame other agents' messages clearly as user-context turns so any provider accepts them.
                result.append(LLMMessage(role: .user, content: "[\(msg.senderName)] \(cleanText)"))
            }
        }
        if result.isEmpty {
            result.append(LLMMessage(role: .user, content: "你好"))
        }
        return result
    }
}

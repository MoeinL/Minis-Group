import SwiftUI

struct GroupChatHomeSheet: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var store = GroupChatStore.shared
    @State private var selectedTab: Int = 0
    @State private var showNewGroup: Bool = false
    @State private var editingPersona: GroupAgentPersona?
    @State private var showNewPersona: Bool = false
    @State private var openedThreadId: UUID?

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("", selection: $selectedTab) {
                    Text("群聊").tag(0)
                    Text("角色人格").tag(1)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)

                if selectedTab == 0 {
                    threadsList
                } else {
                    personasList
                }
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle(selectedTab == 0 ? "多智能体群聊" : "角色人格")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("关闭") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        if selectedTab == 0 {
                            showNewGroup = true
                        } else {
                            showNewPersona = true
                        }
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showNewGroup) {
                NewGroupChatSheet(store: store) { created in
                    openedThreadId = created.id
                }
            }
            .sheet(item: $editingPersona) { persona in
                GroupPersonaEditorView(store: store, original: persona)
            }
            .sheet(isPresented: $showNewPersona) {
                GroupPersonaEditorView(store: store, original: nil)
            }
            .navigationDestination(
                isPresented: Binding(
                    get: { openedThreadId != nil },
                    set: { if !$0 { openedThreadId = nil } }
                )
            ) {
                if let threadId = openedThreadId {
                    GroupChatDetailView(store: store, threadId: threadId)
                }
            }
        }
        .tint(.blue)
    }

    private var threadsList: some View {
        List {
            if store.threads.isEmpty {
                Section {
                    VStack(spacing: 12) {
                        Image(systemName: "person.3.fill")
                            .font(.system(size: 36))
                            .foregroundStyle(.blue)
                        Text("还没有群聊")
                            .font(.headline)
                        Text("最多支持 10 个角色同群并发回复，直接复用你已配置的 OpenMinis 模型与故障转移。")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                        Button("新建群聊") {
                            showNewGroup = true
                        }
                        .buttonStyle(.borderedProminent)
                        .padding(.top, 4)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 24)
                }
            } else {
                Section {
                    ForEach(store.threads) { thread in
                        Button {
                            openedThreadId = thread.id
                        } label: {
                            HStack(spacing: 12) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .fill(Color.blue.opacity(0.12))
                                        .frame(width: 44, height: 44)
                                    Image(systemName: "person.3.fill")
                                        .font(.system(size: 18))
                                        .foregroundStyle(.blue)
                                }
                                VStack(alignment: .leading, spacing: 3) {
                                    HStack {
                                        Text(thread.title)
                                            .font(.headline)
                                            .foregroundStyle(.primary)
                                            .lineLimit(1)
                                        Spacer()
                                        Text("\(thread.participantIds.count)人")
                                            .font(.caption2.weight(.medium))
                                            .foregroundStyle(.secondary)
                                    }
                                    Text(lastPreview(for: thread))
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(1)
                                }
                            }
                            .padding(.vertical, 3)
                        }
                    }
                    .onDelete(perform: store.deleteThreads)
                }
            }
        }
        .listStyle(.insetGrouped)
    }

    private var personasList: some View {
        List {
            Section {
                ForEach(store.personas) { persona in
                    Button {
                        editingPersona = persona
                    } label: {
                        HStack(spacing: 12) {
                            Text(persona.emoji)
                                .font(.title2)
                                .frame(width: 42, height: 42)
                                .background(persona.accentColor.opacity(0.14), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            VStack(alignment: .leading, spacing: 3) {
                                Text(persona.name)
                                    .font(.headline)
                                    .foregroundStyle(.primary)
                                Text(persona.tagline.isEmpty ? modelSummary(for: persona) : persona.tagline)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                                Text(modelSummary(for: persona))
                                    .font(.caption)
                                    .foregroundStyle(.blue)
                                    .lineLimit(1)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.tertiary)
                        }
                        .padding(.vertical, 2)
                    }
                }
                .onDelete(perform: store.deletePersonas)
            } footer: {
                Text("每个角色支持独立的 SOUL / MEMORY / USER Markdown，优先走你指定的模型或模型分组，失败自动切换备用。")
            }
        }
        .listStyle(.insetGrouped)
    }

    private func lastPreview(for thread: GroupChatThread) -> String {
        guard let last = thread.messages.last else { return "点开开始讨论，支持 @角色名 点名" }
        if last.isStreaming && last.text.isEmpty { return "\(last.senderName) 正在思考…" }
        if let err = last.errorText, last.text.isEmpty { return "⚠️ \(last.senderName)：\(err)" }
        return "\(last.senderName)：\(last.text)"
    }

    private func modelSummary(for persona: GroupAgentPersona) -> String {
        let pStore = ProviderConfigStore.shared
        if let gid = persona.preferredModelGroupId,
           let g = pStore.modelGroups.first(where: { $0.id == gid }) {
            return "分组：\(g.name)"
        }
        if let eid = persona.preferredModelEntryId,
           let e = pStore.entry(for: eid) {
            return "模型：\(e.model.displayName)"
        }
        return "自动使用 OpenMinis 可用模型"
    }
}

// MARK: - New Group Sheet

private struct NewGroupChatSheet: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var store: GroupChatStore
    var onCreated: (GroupChatThread) -> Void

    @State private var title: String = ""
    @State private var selectedIds: Set<UUID> = []

    var body: some View {
        NavigationStack {
            Form {
                Section("群名（可选）") {
                    TextField("留空自动用成员名", text: $title)
                }
                Section {
                    ForEach(store.personas) { persona in
                        let isSelected = selectedIds.contains(persona.id)
                        Button {
                            if isSelected {
                                selectedIds.remove(persona.id)
                            } else if selectedIds.count < GroupChatStore.maxParticipants {
                                selectedIds.insert(persona.id)
                            }
                        } label: {
                            HStack(spacing: 12) {
                                Text(persona.emoji)
                                    .font(.title3)
                                    .frame(width: 34, height: 34)
                                    .background(persona.accentColor.opacity(0.14), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(persona.name)
                                        .foregroundStyle(.primary)
                                    if !persona.tagline.isEmpty {
                                        Text(persona.tagline)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                Spacer()
                                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(isSelected ? .blue : .secondary)
                                    .font(.title3)
                            }
                        }
                    }
                } header: {
                    Text("选择成员（\(selectedIds.count)/\(GroupChatStore.maxParticipants)）")
                }
            }
            .navigationTitle("新建群聊")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("创建") {
                        let ordered = store.personas.map(\.id).filter { selectedIds.contains($0) }
                        let created = store.createThread(title: title, participantIds: ordered)
                        dismiss()
                        onCreated(created)
                    }
                    .fontWeight(.semibold)
                    .disabled(selectedIds.isEmpty)
                }
            }
            .onAppear {
                selectedIds = Set(store.personas.prefix(3).map(\.id))
            }
        }
    }
}

// MARK: - Group Chat Room

struct GroupChatDetailView: View {
    @ObservedObject var store: GroupChatStore
    let threadId: UUID

    @State private var inputText: String = ""
    @State private var showMemberPicker: Bool = false
    @FocusState private var isInputFocused: Bool

    private var thread: GroupChatThread? {
        store.threads.first(where: { $0.id == threadId })
    }

    private var members: [GroupAgentPersona] {
        (thread?.participantIds ?? []).compactMap { store.persona(for: $0) }
    }

    private var isSending: Bool {
        store.activeSendingThreadIds.contains(threadId)
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 12) {
                        if let messages = thread?.messages, !messages.isEmpty {
                            ForEach(messages) { msg in
                                GroupChatBubble(message: msg)
                                    .id(msg.id)
                            }
                        } else {
                            VStack(spacing: 8) {
                                Image(systemName: "bubble.left.and.bubble.right")
                                    .font(.system(size: 32))
                                    .foregroundStyle(.secondary)
                                Text("发句话试试，所有成员会并发回复")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                Text("想点名谁，输入 @角色名 或点下方标签")
                                    .font(.caption)
                                    .foregroundStyle(.tertiary)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.top, 60)
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        isInputFocused = false
                    }
                }
                .scrollDismissesKeyboard(.interactively)
                .onTapGesture {
                    isInputFocused = false
                }
                .onChange(of: thread?.messages.last?.id) { newId in
                    guard let newId else { return }
                    withAnimation(.easeOut(duration: 0.2)) {
                        proxy.scrollTo(newId, anchor: .bottom)
                    }
                }
            }

            Divider()

            // Quick @mention chip bar
            if !members.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(members) { member in
                            Button {
                                let token = "@\(member.name) "
                                if !inputText.contains(token) {
                                    inputText = inputText.isEmpty ? token : "\(inputText) \(token)"
                                }
                            } label: {
                                Text("\(member.emoji) @\(member.name)")
                                    .font(.caption.weight(.medium))
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(member.accentColor.opacity(0.12), in: Capsule())
                                    .foregroundStyle(.primary)
                            }
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                }
            }

            HStack(alignment: .bottom, spacing: 8) {
                TextField("发消息到群聊…", text: $inputText, axis: .vertical)
                    .focused($isInputFocused)
                    .lineLimit(1...5)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))

                if isSending {
                    Button {
                        store.stopSending(threadId: threadId)
                    } label: {
                        Image(systemName: "stop.circle.fill")
                            .font(.system(size: 32))
                            .foregroundStyle(.red)
                    }
                } else {
                    Button {
                        let text = inputText
                        inputText = ""
                        isInputFocused = false
                        store.sendMessage(threadId: threadId, text: text)
                    } label: {
                        Image(systemName: "arrow.up.circle.fill")
                            .font(.system(size: 32))
                            .foregroundStyle(inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? .gray : .blue)
                    }
                    .disabled(inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Color(.systemGroupedBackground))
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(thread?.title ?? "群聊")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbarBackground(Color(.systemGroupedBackground), for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button {
                        showMemberPicker = true
                    } label: {
                        Label("管理成员", systemImage: "person.2.badge.gearshape")
                    }
                    Button(role: .destructive) {
                        store.clearMessages(threadId: threadId)
                    } label: {
                        Label("清空聊天记录", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
        .sheet(isPresented: $showMemberPicker) {
            GroupMemberEditSheet(store: store, threadId: threadId)
        }
    }
}

private struct GroupChatBubble: View {
    let message: GroupChatMessage

    var body: some View {
        if message.role == .user {
            HStack {
                Spacer(minLength: 48)
                Text(message.text)
                    .font(.body)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(Color.blue, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .textSelection(.enabled)
            }
        } else {
            HStack(alignment: .top, spacing: 10) {
                Text(message.senderEmoji)
                    .font(.body)
                    .frame(width: 32, height: 32)
                    .background(Color(mgHex: message.senderColorHex).opacity(0.15), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text(message.senderName)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.primary)
                        if let label = message.modelLabel {
                            Text(label)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                        if message.isStreaming {
                            ProgressView()
                                .scaleEffect(0.65)
                        }
                    }

                    if let err = message.errorText, message.text.isEmpty {
                        Text("⚠️ \(err)")
                            .font(.subheadline)
                            .foregroundStyle(.red)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 9)
                            .background(Color.red.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    } else if message.text.isEmpty && message.isStreaming {
                        Text("正在思考…")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 9)
                            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    } else {
                        Text(message.text)
                            .font(.body)
                            .foregroundStyle(.primary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 9)
                            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .textSelection(.enabled)
                    }
                }
                Spacer(minLength: 24)
            }
        }
    }
}

private struct GroupMemberEditSheet: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var store: GroupChatStore
    let threadId: UUID
    @State private var selectedIds: Set<UUID> = []

    var body: some View {
        NavigationStack {
            List {
                ForEach(store.personas) { persona in
                    let isSelected = selectedIds.contains(persona.id)
                    Button {
                        if isSelected {
                            selectedIds.remove(persona.id)
                        } else if selectedIds.count < GroupChatStore.maxParticipants {
                            selectedIds.insert(persona.id)
                        }
                    } label: {
                        HStack {
                            Text(persona.emoji)
                            Text(persona.name).foregroundStyle(.primary)
                            Spacer()
                            Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(isSelected ? .blue : .secondary)
                        }
                    }
                }
            }
            .navigationTitle("管理成员（\(selectedIds.count)/\(GroupChatStore.maxParticipants)）")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("保存") {
                        let ordered = store.personas.map(\.id).filter { selectedIds.contains($0) }
                        store.updateParticipants(threadId: threadId, participantIds: ordered)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .disabled(selectedIds.isEmpty)
                }
            }
            .onAppear {
                let current = store.threads.first(where: { $0.id == threadId })?.participantIds ?? []
                selectedIds = Set(current)
            }
        }
    }
}

// MARK: - Persona Editor (SOUL / MEMORY / USER 3-Tab Markdown)

private struct GroupPersonaEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var store: GroupChatStore
    let original: GroupAgentPersona?

    @State private var name: String = ""
    @State private var emoji: String = "🤖"
    @State private var colorHex: String = "#007AFF"
    @State private var tagline: String = ""
    @State private var soulMarkdown: String = GroupAgentPersona.defaultSoulTemplate
    @State private var memoryMarkdown: String = GroupAgentPersona.defaultMemoryTemplate
    @State private var userMarkdown: String = GroupAgentPersona.defaultUserTemplate
    @State private var preferredGroupId: String = ""
    @State private var preferredEntryId: String = ""
    @State private var docTab: Int = 0

    var body: some View {
        NavigationStack {
            Form {
                Section("基本资料") {
                    HStack {
                        TextField("Emoji", text: $emoji)
                            .frame(width: 48)
                        Divider()
                        TextField("角色名称", text: $name)
                    }
                    TextField("一句话职责（可选）", text: $tagline)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(GroupAgentPersona.palette, id: \.self) { hex in
                                Circle()
                                    .fill(Color(mgHex: hex))
                                    .frame(width: 24, height: 24)
                                    .overlay(
                                        Circle()
                                            .stroke(Color.primary, lineWidth: colorHex == hex ? 2 : 0)
                                    )
                                    .onTapGesture { colorHex = hex }
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }

                Section {
                    Picker("优先模型分组", selection: $preferredGroupId) {
                        Text("不指定").tag("")
                        ForEach(ProviderConfigStore.shared.modelGroups, id: \.id) { group in
                            Text(group.name).tag(group.id)
                        }
                    }
                    Picker("优先单个模型", selection: $preferredEntryId) {
                        Text("不指定").tag("")
                        ForEach(availableEntries, id: \.id) { entry in
                            let inst = ProviderConfigStore.shared.instance(for: entry.providerInstanceId)?.label ?? ""
                            Text(inst.isEmpty ? entry.model.displayName : "\(inst) · \(entry.model.displayName)")
                                .tag(entry.id)
                        }
                    }
                } header: {
                    Text("模型与故障转移")
                } footer: {
                    Text("优先走所选分组或模型；失败或没额度时自动顺延切换到其他可用模型。")
                }

                Section {
                    Picker("", selection: $docTab) {
                        Text("SOUL").tag(0)
                        Text("MEMORY").tag(1)
                        Text("USER").tag(2)
                    }
                    .pickerStyle(.segmented)

                    Group {
                        if docTab == 0 {
                            TextEditor(text: $soulMarkdown)
                        } else if docTab == 1 {
                            TextEditor(text: $memoryMarkdown)
                        } else {
                            TextEditor(text: $userMarkdown)
                        }
                    }
                    .font(.system(.footnote, design: .monospaced))
                    .frame(minHeight: 200)
                } header: {
                    Text("人格文档（Markdown）")
                }
            }
            .navigationTitle(original == nil ? "新建角色" : "编辑角色")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("保存") {
                        var item = original ?? GroupAgentPersona(
                            name: name,
                            emoji: emoji,
                            colorHex: colorHex,
                            tagline: tagline,
                            soulMarkdown: soulMarkdown,
                            memoryMarkdown: memoryMarkdown,
                            userMarkdown: userMarkdown
                        )
                        item.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
                        item.emoji = emoji.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "🤖" : emoji
                        item.colorHex = colorHex
                        item.tagline = tagline.trimmingCharacters(in: .whitespacesAndNewlines)
                        item.soulMarkdown = soulMarkdown
                        item.memoryMarkdown = memoryMarkdown
                        item.userMarkdown = userMarkdown
                        item.preferredModelGroupId = preferredGroupId.isEmpty ? nil : preferredGroupId
                        item.preferredModelEntryId = preferredEntryId.isEmpty ? nil : preferredEntryId
                        store.upsertPersona(item)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .onAppear {
                guard let o = original else { return }
                name = o.name
                emoji = o.emoji
                colorHex = o.colorHex
                tagline = o.tagline
                soulMarkdown = o.soulMarkdown
                memoryMarkdown = o.memoryMarkdown
                userMarkdown = o.userMarkdown
                preferredGroupId = o.preferredModelGroupId ?? ""
                preferredEntryId = o.preferredModelEntryId ?? ""
            }
        }
    }

    private var availableEntries: [ModelEntry] {
        let store = ProviderConfigStore.shared
        return store.modelEntries.filter { entry in
            guard !entry.isHidden,
                  let inst = store.instance(for: entry.providerInstanceId) else { return false }
            return inst.isEnabled && inst.hasAnyCredential
        }
    }
}

import Foundation
import SwiftUI

struct GroupAgentPersona: Identifiable, Codable, Equatable, Sendable {
    var id: UUID = UUID()
    var name: String
    var emoji: String
    var colorHex: String
    var tagline: String
    var soulMarkdown: String
    var memoryMarkdown: String
    var userMarkdown: String
    /// Optional OpenMinis ModelGroup ID (supports automatic fallback / load-balance).
    var preferredModelGroupId: String?
    /// Optional OpenMinis ModelEntry compositeKey (single model priority).
    var preferredModelEntryId: String?
    var isEnabled: Bool = true

    var accentColor: Color {
        Color(mgHex: colorHex)
    }

    static let palette: [String] = [
        "#007AFF", "#34C759", "#FF9500", "#AF52DE",
        "#FF3B30", "#5856D6", "#00C7BE", "#FF2D55",
    ]

    static let defaultSoulTemplate = """
    # 人格设定（SOUL）
    - 角色定位：
    - 说话风格：简洁直接，先给结论，再给理由。
    - 边界：不知道就直说，不瞎编。
    """

    static let defaultMemoryTemplate = """
    # 长期记忆（MEMORY）
    - 在这里记录该角色需要长期记住的事实、偏好和项目背景。
    """

    static let defaultUserTemplate = """
    # 关于用户（USER）
    - 语言偏好：简体中文
    - 回答风格：直接、不废话
    """

    static func starterPersonas() -> [GroupAgentPersona] {
        [
            GroupAgentPersona(
                name: "架构师",
                emoji: "🧠",
                colorHex: "#007AFF",
                tagline: "拆解方案、权衡取舍",
                soulMarkdown: """
                # 架构师
                - 负责把模糊需求拆成可落地步骤，明确风险与取舍。
                - 说话风格：结构清晰、直奔重点，少客套。
                - 在群聊中先看别人已说过什么，避免重复，补齐盲点。
                """,
                memoryMarkdown: defaultMemoryTemplate,
                userMarkdown: defaultUserTemplate
            ),
            GroupAgentPersona(
                name: "代码手",
                emoji: "⚡️",
                colorHex: "#34C759",
                tagline: "直接给可执行代码与排查步骤",
                soulMarkdown: """
                # 代码手
                - 负责写代码、定位 bug、给出一步到位的命令行或补丁。
                - 说话风格：干脆利落，先给结论和代码，再补一句关键原因。
                - 绝不拿假代码或未验证参数敷衍。
                """,
                memoryMarkdown: defaultMemoryTemplate,
                userMarkdown: defaultUserTemplate
            ),
            GroupAgentPersona(
                name: "快查",
                emoji: "🔍",
                colorHex: "#FF9500",
                tagline: "速答要点、挑刺复核",
                soulMarkdown: """
                # 快查
                - 负责快速总结重点、检查逻辑漏洞和边界条件。
                - 说话风格：短平快，每次回复尽量控制在几句内。
                - 看到前面角色说错或漏了坑，直接指出。
                """,
                memoryMarkdown: defaultMemoryTemplate,
                userMarkdown: defaultUserTemplate
            ),
        ]
    }
}

enum GroupMessageRole: String, Codable, Sendable {
    case user
    case assistant
}

struct GroupChatMessage: Identifiable, Codable, Equatable, Sendable {
    var id: UUID = UUID()
    var role: GroupMessageRole
    var senderPersonaId: UUID?
    var senderName: String
    var senderEmoji: String
    var senderColorHex: String
    var text: String
    var modelLabel: String?
    var errorText: String?
    var isStreaming: Bool = false
    var createdAt: Date = Date()
}

struct GroupChatThread: Identifiable, Codable, Equatable, Sendable {
    var id: UUID = UUID()
    var title: String
    var participantIds: [UUID]
    var messages: [GroupChatMessage] = []
    var createdAt: Date = Date()
    var updatedAt: Date = Date()
}

struct GroupChatSnapshot: Codable, Sendable {
    var personas: [GroupAgentPersona]
    var threads: [GroupChatThread]
}

extension Color {
    init(mgHex hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        let r, g, b: UInt64
        if cleaned.count == 6 {
            (r, g, b) = ((int >> 16) & 0xFF, (int >> 8) & 0xFF, int & 0xFF)
        } else {
            (r, g, b) = (0, 122, 255)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: 1
        )
    }
}

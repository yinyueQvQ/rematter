import SwiftUI

// MARK: - Scene

struct GameScene: Identifiable {
    let id: String
    let name: String
    let color: Color          // 用于地图占位色块
    let accentColor: Color    // 场景主题色
    let mapPosition: CGPoint  // 在大地图中的相对位置 (0~1)
    let materials: [MaterialTemplate]
    let emoji: String         // 地图上的图标
}

// MARK: - Material Template（场景中可采集的素材定义）

struct MaterialTemplate: Identifiable {
    let id: String
    let name: String
    let icon: String          // SF Symbol
    let rarity: Int           // 1~3，影响采集概率
    let hotspotPosition: CGPoint  // 在场景图中的相对位置 (0~1)
}

// MARK: - Material（背包中的素材实例）

struct Material: Identifiable, Codable, Equatable {
    let id: UUID
    let templateId: String
    let name: String
    let sceneName: String
    let icon: String
    var quantity: Int

    init(from template: MaterialTemplate, sceneName: String, quantity: Int = 1) {
        self.id = UUID()
        self.templateId = template.id
        self.name = template.name
        self.sceneName = sceneName
        self.icon = template.icon
        self.quantity = quantity
    }

    init(id: UUID = UUID(), templateId: String, name: String, sceneName: String, icon: String, quantity: Int = 1) {
        self.id = id
        self.templateId = templateId
        self.name = name
        self.sceneName = sceneName
        self.icon = icon
        self.quantity = quantity
    }
}

// MARK: - Technique（工艺）

struct Technique: Identifiable {
    let id: String
    let name: String
    let promptKeyword: String
    let icon: String
}

// MARK: - CraftedItem（合成物）

struct CraftedItem: Identifiable, Codable {
    let id: UUID
    var name: String
    let imageData: Data?
    let materials: [String]
    let technique: String
    let createdAt: Date
    var isStarred: Bool
    var category: String

    init(id: UUID = UUID(), name: String, imageData: Data?, materials: [String], technique: String, createdAt: Date = Date(), isStarred: Bool = false, category: String = "其他") {
        self.id = id
        self.name = name
        self.imageData = imageData
        self.materials = materials
        self.technique = technique
        self.createdAt = createdAt
        self.isStarred = isStarred
        self.category = category
    }

    var image: UIImage? {
        guard let data = imageData else { return nil }
        return UIImage(data: data)
    }
}

// MARK: - App Color Palette

extension Color {
    static let innoPrimary   = Color(hex: "#6DCFB0")   // 薄荷绿
    static let innoDark      = Color(hex: "#1A3A1A")   // 深绿
    static let innoTabBg     = Color(hex: "#4A9E6A")   // Tab 背景绿
    static let innoAccent    = Color(hex: "#FFD700")   // 金黄（工艺高亮）
    static let innoCardBg    = Color(hex: "#2A4A2A")   // 卡片背景

    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default: (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(.sRGB, red: Double(r) / 255, green: Double(g) / 255, blue: Double(b) / 255, opacity: Double(a) / 255)
    }
}

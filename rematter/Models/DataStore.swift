import SwiftUI
import Combine

final class DataStore: ObservableObject {
    static let shared = DataStore()

    // MARK: - User State
    @AppStorage("username") var username: String = "CREATOR"

    // MARK: - Backpack（背包中的素材）
    @Published var backpack: [Material] = [] {
        didSet { saveMaterials() }
    }

    // MARK: - Crafted History（历史记录）
    @Published var history: [CraftedItem] = [] {
        didSet { saveHistory() }
    }

    // MARK: - Static Data
    let scenes: [GameScene] = DataStore.buildScenes()
    let techniques: [Technique] = DataStore.buildTechniques()
    let itemCategories: [String] = ["乐器", "工具", "生活用品", "武器", "纺织品", "其他"]

    private init() {
        loadMaterials()
        loadHistory()
    }

    // MARK: - Backpack Operations

    func addMaterial(_ template: MaterialTemplate, from scene: GameScene, quantity: Int = 1) {
        if let idx = backpack.firstIndex(where: { $0.templateId == template.id }) {
            backpack[idx].quantity += quantity
        } else {
            backpack.append(Material(from: template, sceneName: scene.name, quantity: quantity))
        }
    }

    func removeMaterial(id: UUID, quantity: Int = 1) {
        guard let idx = backpack.firstIndex(where: { $0.id == id }) else { return }
        if backpack[idx].quantity <= quantity {
            backpack.remove(at: idx)
        } else {
            backpack[idx].quantity -= quantity
        }
    }

    // MARK: - History Operations

    func addCraftedItem(_ item: CraftedItem) {
        history.insert(item, at: 0)
    }

    func toggleStar(id: UUID) {
        if let idx = history.firstIndex(where: { $0.id == id }) {
            history[idx].isStarred.toggle()
        }
    }

    func deleteItem(id: UUID) {
        history.removeAll { $0.id == id }
    }

    // MARK: - Persistence

    private let materialsKey = "backpack_materials"
    private let historyKey   = "crafted_history"

    private func saveMaterials() {
        if let data = try? JSONEncoder().encode(backpack) {
            UserDefaults.standard.set(data, forKey: materialsKey)
        }
    }

    private func loadMaterials() {
        if let data = UserDefaults.standard.data(forKey: materialsKey),
           let items = try? JSONDecoder().decode([Material].self, from: data) {
            backpack = items
        }
    }

    private func saveHistory() {
        if let data = try? JSONEncoder().encode(history) {
            UserDefaults.standard.set(data, forKey: historyKey)
        }
    }

    private func loadHistory() {
        if let data = UserDefaults.standard.data(forKey: historyKey),
           let items = try? JSONDecoder().decode([CraftedItem].self, from: data) {
            history = items
        }
    }

    // MARK: - Static Data Builders

    static func buildScenes() -> [GameScene] {
        [
            GameScene(
                id: "bamboo",
                name: "竹林",
                color: Color(hex: "#2D6A2D"),
                accentColor: Color(hex: "#5CB85C"),
                mapPosition: CGPoint(x: 0.25, y: 0.35),
                materials: [
                    MaterialTemplate(id: "bamboo_node",  name: "竹节",  icon: "rectangle.fill",       rarity: 1, hotspotPosition: CGPoint(x: 0.3, y: 0.5)),
                    MaterialTemplate(id: "bamboo_leaf",  name: "竹叶",  icon: "leaf.fill",              rarity: 1, hotspotPosition: CGPoint(x: 0.6, y: 0.3)),
                    MaterialTemplate(id: "bamboo_root",  name: "竹根",  icon: "figure.wave",            rarity: 2, hotspotPosition: CGPoint(x: 0.5, y: 0.75)),
                    MaterialTemplate(id: "vine",          name: "藤蔓",  icon: "line.diagonal",          rarity: 2, hotspotPosition: CGPoint(x: 0.75, y: 0.55)),
                ],
                emoji: "🎋"
            ),
            GameScene(
                id: "plain",
                name: "平原",
                color: Color(hex: "#8BC34A"),
                accentColor: Color(hex: "#CDDC39"),
                mapPosition: CGPoint(x: 0.55, y: 0.45),
                materials: [
                    MaterialTemplate(id: "wheat_straw",  name: "麦秆",  icon: "allergens",              rarity: 1, hotspotPosition: CGPoint(x: 0.4, y: 0.6)),
                    MaterialTemplate(id: "dry_branch",   name: "枯枝",  icon: "tree",                    rarity: 1, hotspotPosition: CGPoint(x: 0.65, y: 0.4)),
                    MaterialTemplate(id: "stone",         name: "石块",  icon: "circle.fill",            rarity: 2, hotspotPosition: CGPoint(x: 0.3, y: 0.7)),
                    MaterialTemplate(id: "soil",          name: "泥土",  icon: "square.fill",            rarity: 1, hotspotPosition: CGPoint(x: 0.7, y: 0.65)),
                ],
                emoji: "🌾"
            ),
            GameScene(
                id: "hill",
                name: "丘陵",
                color: Color(hex: "#795548"),
                accentColor: Color(hex: "#A1887F"),
                mapPosition: CGPoint(x: 0.7, y: 0.3),
                materials: [
                    MaterialTemplate(id: "rock",          name: "岩石",  icon: "mountain.2.fill",        rarity: 1, hotspotPosition: CGPoint(x: 0.35, y: 0.55)),
                    MaterialTemplate(id: "gravel",        name: "砂石",  icon: "circle.grid.3x3.fill",  rarity: 1, hotspotPosition: CGPoint(x: 0.6, y: 0.4)),
                    MaterialTemplate(id: "moss",          name: "苔藓",  icon: "leaf",                   rarity: 2, hotspotPosition: CGPoint(x: 0.5, y: 0.7)),
                    MaterialTemplate(id: "stream_stone",  name: "溪石",  icon: "oval.fill",              rarity: 3, hotspotPosition: CGPoint(x: 0.75, y: 0.6)),
                ],
                emoji: "⛰️"
            ),
            GameScene(
                id: "ocean",
                name: "海洋",
                color: Color(hex: "#1565C0"),
                accentColor: Color(hex: "#42A5F5"),
                mapPosition: CGPoint(x: 0.15, y: 0.65),
                materials: [
                    MaterialTemplate(id: "shell",         name: "贝壳",  icon: "sunrise.fill",           rarity: 1, hotspotPosition: CGPoint(x: 0.4, y: 0.65)),
                    MaterialTemplate(id: "coral",         name: "珊瑚",  icon: "sparkles",               rarity: 2, hotspotPosition: CGPoint(x: 0.6, y: 0.45)),
                    MaterialTemplate(id: "seaweed",       name: "海藻",  icon: "wind",                   rarity: 1, hotspotPosition: CGPoint(x: 0.3, y: 0.5)),
                    MaterialTemplate(id: "pebble",        name: "鹅卵石", icon: "capsule.fill",           rarity: 1, hotspotPosition: CGPoint(x: 0.7, y: 0.7)),
                ],
                emoji: "🌊"
            ),
            GameScene(
                id: "desert",
                name: "沙漠",
                color: Color(hex: "#F57F17"),
                accentColor: Color(hex: "#FFCA28"),
                mapPosition: CGPoint(x: 0.8, y: 0.65),
                materials: [
                    MaterialTemplate(id: "sand",          name: "沙砾",  icon: "circle.fill",            rarity: 1, hotspotPosition: CGPoint(x: 0.45, y: 0.6)),
                    MaterialTemplate(id: "cactus_thorn",  name: "骆驼刺", icon: "bolt.fill",              rarity: 2, hotspotPosition: CGPoint(x: 0.65, y: 0.4)),
                    MaterialTemplate(id: "mineral",       name: "矿石",  icon: "diamond.fill",           rarity: 3, hotspotPosition: CGPoint(x: 0.3, y: 0.55)),
                    MaterialTemplate(id: "red_clay",      name: "红土",  icon: "square.fill",            rarity: 1, hotspotPosition: CGPoint(x: 0.7, y: 0.65)),
                ],
                emoji: "🏜️"
            ),
            GameScene(
                id: "wetland",
                name: "湿地",
                color: Color(hex: "#558B2F"),
                accentColor: Color(hex: "#9CCC65"),
                mapPosition: CGPoint(x: 0.4, y: 0.7),
                materials: [
                    MaterialTemplate(id: "reed",          name: "芦苇",  icon: "lines.measurement.horizontal", rarity: 1, hotspotPosition: CGPoint(x: 0.35, y: 0.5)),
                    MaterialTemplate(id: "duckweed",      name: "浮萍",  icon: "leaf.circle.fill",      rarity: 1, hotspotPosition: CGPoint(x: 0.6, y: 0.65)),
                    MaterialTemplate(id: "peat",          name: "泥炭",  icon: "square.fill",            rarity: 2, hotspotPosition: CGPoint(x: 0.5, y: 0.75)),
                    MaterialTemplate(id: "water_grass",   name: "水草",  icon: "wind",                   rarity: 1, hotspotPosition: CGPoint(x: 0.7, y: 0.55)),
                ],
                emoji: "🌿"
            ),
            GameScene(
                id: "polar",
                name: "极地",
                color: Color(hex: "#B3E5FC"),
                accentColor: Color(hex: "#E1F5FE"),
                mapPosition: CGPoint(x: 0.5, y: 0.15),
                materials: [
                    MaterialTemplate(id: "ice_crystal",   name: "冰晶",  icon: "snowflake",              rarity: 2, hotspotPosition: CGPoint(x: 0.4, y: 0.45)),
                    MaterialTemplate(id: "pine_wood",     name: "雪松木", icon: "triangle.fill",          rarity: 2, hotspotPosition: CGPoint(x: 0.65, y: 0.4)),
                    MaterialTemplate(id: "frozen_soil",   name: "冻土",  icon: "square.fill",            rarity: 1, hotspotPosition: CGPoint(x: 0.3, y: 0.65)),
                    MaterialTemplate(id: "white_stone",   name: "白石",  icon: "circle.fill",            rarity: 3, hotspotPosition: CGPoint(x: 0.7, y: 0.6)),
                ],
                emoji: "🧊"
            ),
            GameScene(
                id: "forest",
                name: "森林",
                color: Color(hex: "#1B5E20"),
                accentColor: Color(hex: "#43A047"),
                mapPosition: CGPoint(x: 0.35, y: 0.25),
                materials: [
                    MaterialTemplate(id: "pinecone",      name: "松果",  icon: "cone.fill",              rarity: 1, hotspotPosition: CGPoint(x: 0.4, y: 0.55)),
                    MaterialTemplate(id: "bark",          name: "树皮",  icon: "rectangle.fill",        rarity: 1, hotspotPosition: CGPoint(x: 0.6, y: 0.4)),
                    MaterialTemplate(id: "oak_wood",      name: "橡木",  icon: "cylinder.fill",          rarity: 2, hotspotPosition: CGPoint(x: 0.35, y: 0.7)),
                    MaterialTemplate(id: "mushroom",      name: "蘑菇",  icon: "cloud.fill",             rarity: 2, hotspotPosition: CGPoint(x: 0.7, y: 0.6)),
                ],
                emoji: "🌲"
            ),
        ]
    }

    static func buildTechniques() -> [Technique] {
        [
            Technique(id: "cut",    name: "切割", promptKeyword: "precisely cut, sharp clean edges",         icon: "scissors"),
            Technique(id: "carve",  name: "雕刻", promptKeyword: "hand-carved, intricate carved detail",     icon: "pencil.tip"),
            Technique(id: "polish", name: "打磨", promptKeyword: "polished smooth surface, refined finish",  icon: "sparkle"),
            Technique(id: "weave",  name: "编织", promptKeyword: "woven interlaced natural fiber pattern",   icon: "square.grid.3x3"),
            Technique(id: "forge",  name: "锻造", promptKeyword: "forged hammered metal, strong texture",    icon: "hammer.fill"),
        ]
    }
}

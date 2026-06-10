import Foundation
import UIKit
import CoreML
import Combine

#if canImport(StableDiffusion)
import StableDiffusion
#endif

class SDManager: ObservableObject {
    static let shared = SDManager()

    @Published var isReady   = false
    @Published var loadError = ""

    // 用 Any? 规避 @available 不能修饰存储属性的限制
    private var _pipeline: Any? = nil

    private var modelURL: URL {
        let candidates: [URL?] = [
            Bundle.main.url(forResource: "stable_diffusion_models", withExtension: nil),
            FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
                .appendingPathComponent("stable_diffusion_models"),
        ]
        for url in candidates.compactMap({ $0 }) {
            if FileManager.default.fileExists(atPath: url.path) {
                print("📂 使用模型路径: \(url.path)")
                return url
            }
        }
        return FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("stable_diffusion_models")
    }

    private init() {
        load()
    }

    func load() {
        #if canImport(StableDiffusion)
        if #available(iOS 16.2, *) {
            loadPipeline()
        }
        #else
        print("⚠️ StableDiffusion 包未添加，使用占位图。请在 Xcode 中 File → Add Package Dependencies 添加 https://github.com/apple/ml-stable-diffusion")
        #endif
    }

    // MARK: - 加载 Pipeline

    private func loadPipeline() {
        #if canImport(StableDiffusion)
        guard #available(iOS 16.2, *) else { return }
        DispatchQueue.global(qos: .userInitiated).async {
            do {
                guard FileManager.default.fileExists(atPath: self.modelURL.path) else {
                    DispatchQueue.main.async {
                        self.loadError = "模型文件夹不存在: \(self.modelURL.path)"
                    }
                    return
                }
                let config = MLModelConfiguration()
                config.computeUnits = .cpuAndNeuralEngine
                let pipeline = try StableDiffusionPipeline(
                    resourcesAt: self.modelURL,
                    controlNet: [],
                    configuration: config,
                    disableSafety: false,
                    reduceMemory: true
                )
                try pipeline.loadResources()
                DispatchQueue.main.async {
                    self._pipeline = pipeline
                    self.isReady   = true
                    print("✅ Stable Diffusion 加载完成")
                }
            } catch {
                DispatchQueue.main.async {
                    self.loadError = error.localizedDescription
                    print("❌ SD 加载失败: \(error)")
                }
            }
        }
        #endif
    }

    // MARK: - 生成图像

    func generate(
        materials: [String],
        technique: Technique,
        progress: ((Double) -> Void)? = nil,
        completion: @escaping (UIImage?) -> Void
    ) {
        #if canImport(StableDiffusion)
        if #available(iOS 16.2, *),
           let pipeline = _pipeline as? StableDiffusionPipeline {
            runGeneration(pipeline: pipeline,
                          materials: materials,
                          technique: technique,
                          progress: progress,
                          completion: completion)
            return
        }
        #endif
        generatePlaceholder(materials: materials, technique: technique.name, completion: completion)
    }

    private func runGeneration(
        materials: [String],
        technique: Technique,
        progress: ((Double) -> Void)?,
        completion: @escaping (UIImage?) -> Void
    ) {
        #if canImport(StableDiffusion)
        guard #available(iOS 16.2, *),
              let pipeline = _pipeline as? StableDiffusionPipeline else {
            generatePlaceholder(materials: materials, technique: technique.name, completion: completion)
            return
        }
        runGeneration(pipeline: pipeline, materials: materials, technique: technique,
                      progress: progress, completion: completion)
        #endif
    }

    #if canImport(StableDiffusion)
    @available(iOS 16.2, *)
    private func runGeneration(
        pipeline: StableDiffusionPipeline,
        materials: [String],
        technique: Technique,
        progress: ((Double) -> Void)?,
        completion: @escaping (UIImage?) -> Void
    ) {
        let prompt   = buildPrompt(materials: materials, technique: technique)
        let negative = "ugly, blurry, low quality, deformed, watermark, text, nsfw"

        DispatchQueue.global(qos: .userInitiated).async {
            do {
                var config = StableDiffusionPipeline.Configuration(prompt: prompt)
                config.negativePrompt = negative
                config.imageCount     = 1
                config.stepCount      = 20
                config.seed           = UInt32.random(in: 0...UInt32.max)
                config.guidanceScale  = 7.5
                config.disableSafety  = false
                config.schedulerType  = .pndmScheduler
                config.rngType        = .numpyRNG

                let cgImages = try pipeline.generateImages(configuration: config) { info in
                    let p = Double(info.step) / Double(max(info.stepCount, 1))
                    DispatchQueue.main.async { progress?(p) }
                    return true
                }
                let uiImage = cgImages.first.flatMap { $0 }.map { UIImage(cgImage: $0) }
                DispatchQueue.main.async { completion(uiImage) }
            } catch {
                print("❌ SD 生成失败: \(error)")
                DispatchQueue.main.async {
                    self.generatePlaceholder(materials: materials,
                                             technique: technique.name,
                                             completion: completion)
                }
            }
        }
    }
    #endif

    // MARK: - 提示词

    func buildPrompt(materials: [String], technique: Technique) -> String {
        let matEn = materials.map { translateMaterial($0) }.joined(separator: ", ")
        return "\(matEn), \(technique.promptKeyword) handcrafted object, masterpiece, highly detailed, white background, studio product photo"
    }

    private func translateMaterial(_ name: String) -> String {
        let dict: [String: String] = [
            "竹节": "bamboo stem",  "竹叶": "bamboo leaf",   "竹根": "bamboo root", "藤蔓": "vine",
            "麦秆": "wheat straw", "枯枝": "dry branch",    "石块": "stone",       "泥土": "soil",
            "岩石": "rock",        "砂石": "gravel",         "苔藓": "moss",        "溪石": "stream stone",
            "贝壳": "seashell",    "珊瑚": "coral",          "海藻": "seaweed",     "鹅卵石": "pebble",
            "沙砾": "sand",        "骆驼刺": "camel thorn", "矿石": "mineral ore", "红土": "red clay",
            "芦苇": "reed",        "浮萍": "duckweed",      "泥炭": "peat",        "水草": "water grass",
            "冰晶": "ice crystal", "雪松木": "pine wood",   "冻土": "frozen soil", "白石": "white stone",
            "松果": "pinecone",    "树皮": "tree bark",     "橡木": "oak wood",    "蘑菇": "mushroom",
        ]
        return dict[name] ?? name
    }

    // MARK: - 占位图

    func generatePlaceholder(
        materials: [String],
        technique: String,
        completion: @escaping (UIImage?) -> Void
    ) {
        DispatchQueue.global(qos: .userInitiated).asyncAfter(deadline: .now() + 1.2) {
            let size = CGSize(width: 512, height: 512)
            let img = UIGraphicsImageRenderer(size: size).image { ctx in
                let cg  = ctx.cgContext
                let combinedKey = (materials + [technique]).joined()
                let hashVal = abs(combinedKey.hashValue)
                let hue = CGFloat(hashVal % 1000) / 1000.0
                let c1  = UIColor(hue: hue, saturation: 0.35, brightness: 0.92, alpha: 1).cgColor
                let c2  = UIColor(hue: fmod(hue + 0.12, 1.0), saturation: 0.6, brightness: 0.55, alpha: 1).cgColor
                let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                      colors: [c1, c2] as CFArray, locations: [0, 1])!
                cg.drawLinearGradient(grad, start: .zero,
                                      end: CGPoint(x: size.width, y: size.height), options: [])

                UIColor.white.withAlphaComponent(0.88).setFill()
                UIBezierPath(roundedRect: CGRect(x: 60, y: 80, width: 392, height: 352),
                             cornerRadius: 28).fill()

                let matAttrs: [NSAttributedString.Key: Any] = [
                    .font: UIFont.boldSystemFont(ofSize: 22),
                    .foregroundColor: UIColor(hue: hue, saturation: 0.7, brightness: 0.4, alpha: 1)
                ]
                let matText = materials.joined(separator: " + ") as NSString
                matText.draw(
                    at: CGPoint(x: size.width / 2 - matText.size(withAttributes: matAttrs).width / 2, y: 150),
                    withAttributes: matAttrs)

                let techAttrs: [NSAttributedString.Key: Any] = [
                    .font: UIFont.systemFont(ofSize: 16), .foregroundColor: UIColor.gray
                ]
                let techStr = "[\(technique)]" as NSString
                techStr.draw(
                    at: CGPoint(x: size.width / 2 - techStr.size(withAttributes: techAttrs).width / 2, y: 192),
                    withAttributes: techAttrs)

                let emojis: [String: String] = [
                    "竹": "🎋", "木": "🪵", "贝": "🐚", "冰": "🔮",
                    "石": "🪨", "草": "🌿", "叶": "🍃",
                ]
                let emoji = emojis.first(where: { materials.joined().contains($0.key) })?.value ?? "✨"
                (emoji as NSString).draw(at: CGPoint(x: size.width / 2 - 45, y: 230),
                                          withAttributes: [.font: UIFont.systemFont(ofSize: 90)])

                let hint = (self.isReady ? "AI 生成中..." : "添加 SPM 包后启用 AI 生图") as NSString
                let hintAttrs: [NSAttributedString.Key: Any] = [
                    .font: UIFont.systemFont(ofSize: 12), .foregroundColor: UIColor.lightGray
                ]
                hint.draw(
                    at: CGPoint(x: size.width / 2 - hint.size(withAttributes: hintAttrs).width / 2, y: 460),
                    withAttributes: hintAttrs)
            }
            DispatchQueue.main.async { completion(img) }
        }
    }
}

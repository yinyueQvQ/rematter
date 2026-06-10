import Foundation
import CoreML
import UIKit
import CoreImage

// MARK: - AIForgeManager
// 使用 AnimeGAN（风格迁移）+ IS-Net（图像分割）合成物品图片

class AIForgeManager {
    static let shared = AIForgeManager()
    private init() {}

    // MARK: - 主入口

    func generate(
        materials: [String],
        materialObjects: [Material] = [],
        technique: Technique,
        progress: ((Double) -> Void)?,
        completion: @escaping (UIImage?) -> Void
    ) {
        DispatchQueue.global(qos: .userInitiated).async {
            progress?(0.1)

            // 1. 根据材料 + 工艺生成基础图
            let base = self.generateBaseImage(
                materials: materials,
                materialObjects: materialObjects,
                technique: technique
            )
            progress?(0.35)

            // 2. AnimeGAN 风格迁移
            let styled = self.applyStyleTransfer(to: base) ?? base
            progress?(0.75)

            // 3. IS-Net 分割 → 白底抠图
            let final = self.applySegmentationCleanup(to: styled) ?? styled
            progress?(1.0)

            DispatchQueue.main.async { completion(final) }
        }
    }

    // MARK: - 基础图生成

    private func generateBaseImage(
        materials: [String],
        materialObjects: [Material],
        technique: Technique
    ) -> UIImage {
        let size = CGSize(width: 512, height: 512)
        let colors = materialColors(from: materialObjects, materials: materials)
        let primary   = colors.first  ?? UIColor(red: 0.25, green: 0.55, blue: 0.30, alpha: 1)
        let secondary = colors.count > 1 ? colors[1] : primary.withAlphaComponent(0.6)
        let seed = abs((materials + [technique.id]).joined().hashValue)

        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { ctx in
            let cg = ctx.cgContext
            drawBackground(cg: cg, size: size, primary: primary, secondary: secondary, seed: seed)
            switch technique.id {
            case "weave":  drawWeavePattern(cg: cg, size: size, colors: colors, seed: seed)
            case "carve":  drawCarvePattern(cg: cg, size: size, colors: colors, seed: seed)
            case "cut":    drawCutPattern(cg: cg, size: size, colors: colors, seed: seed)
            case "polish": drawPolishPattern(cg: cg, size: size, colors: colors, seed: seed)
            case "forge":  drawForgePattern(cg: cg, size: size, colors: colors, seed: seed)
            default:       drawWeavePattern(cg: cg, size: size, colors: colors, seed: seed)
            }
            drawMaterialLabel(ctx: ctx, size: size, materials: materials)
        }
    }

    // MARK: - 场景色映射

    private func materialColors(from materialObjects: [Material], materials: [String]) -> [UIColor] {
        let map: [String: UIColor] = [
            "竹林": UIColor(red: 0.18, green: 0.55, blue: 0.18, alpha: 1),
            "平原": UIColor(red: 0.72, green: 0.65, blue: 0.25, alpha: 1),
            "丘陵": UIColor(red: 0.55, green: 0.38, blue: 0.28, alpha: 1),
            "海洋": UIColor(red: 0.12, green: 0.35, blue: 0.78, alpha: 1),
            "沙漠": UIColor(red: 0.88, green: 0.58, blue: 0.18, alpha: 1),
            "湿地": UIColor(red: 0.28, green: 0.52, blue: 0.18, alpha: 1),
            "极地": UIColor(red: 0.65, green: 0.88, blue: 0.98, alpha: 1),
            "森林": UIColor(red: 0.08, green: 0.28, blue: 0.08, alpha: 1),
        ]
        if !materialObjects.isEmpty {
            let scenes = Array(Set(materialObjects.map { $0.sceneName })).sorted()
            let result = scenes.compactMap { map[$0] }
            if !result.isEmpty { return result }
        }
        // 回退：从材料名 hash 推色
        return materials.map { name in
            let h = CGFloat(abs(name.hashValue) % 1000) / 1000.0
            return UIColor(hue: h, saturation: 0.55, brightness: 0.75, alpha: 1)
        }
    }

    // MARK: - 背景渐变

    private func drawBackground(cg: CGContext, size: CGSize, primary: UIColor, secondary: UIColor, seed: Int) {
        cg.setFillColor(UIColor.white.cgColor)
        cg.fill(CGRect(origin: .zero, size: size))

        let angle = CGFloat(seed % 8) * .pi / 4
        let cx = size.width / 2, cy = size.height / 2
        let r  = sqrt(cx * cx + cy * cy)
        let colors = [primary.withAlphaComponent(0.35).cgColor,
                      secondary.withAlphaComponent(0.75).cgColor] as CFArray
        guard let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                    colors: colors, locations: [0, 1]) else { return }
        cg.drawLinearGradient(
            grad,
            start: CGPoint(x: cx + cos(angle) * r, y: cy + sin(angle) * r),
            end:   CGPoint(x: cx - cos(angle) * r, y: cy - sin(angle) * r),
            options: []
        )
    }

    // MARK: - 编织图案

    private func drawWeavePattern(cg: CGContext, size: CGSize, colors: [UIColor], seed: Int) {
        let c1 = colors.first ?? UIColor(red: 0.3, green: 0.6, blue: 0.3, alpha: 1)
        let c2 = colors.count > 1 ? colors[1] : c1
        let sp: CGFloat = 30, lw: CGFloat = 7

        cg.setLineWidth(lw)
        cg.setLineCap(.round)

        // 横向编织线
        cg.setStrokeColor(c1.withAlphaComponent(0.65).cgColor)
        var y: CGFloat = sp / 2
        while y < size.height {
            cg.move(to: CGPoint(x: 0, y: y))
            var x: CGFloat = 0
            while x < size.width {
                let up = (Int(x / sp) % 2 == 0)
                let ctrl = CGPoint(x: x + sp / 2, y: y + (up ? -lw * 1.6 : lw * 1.6))
                cg.addQuadCurve(to: CGPoint(x: x + sp, y: y), control: ctrl)
                x += sp
            }
            cg.strokePath()
            y += sp
        }

        // 纵向编织线
        cg.setStrokeColor(c2.withAlphaComponent(0.65).cgColor)
        var x: CGFloat = sp / 2
        while x < size.width {
            cg.move(to: CGPoint(x: x, y: 0))
            var cy: CGFloat = 0
            while cy < size.height {
                let left = (Int(cy / sp) % 2 == 0)
                let ctrl = CGPoint(x: x + (left ? lw * 1.6 : -lw * 1.6), y: cy + sp / 2)
                cg.addQuadCurve(to: CGPoint(x: x, y: cy + sp), control: ctrl)
                cy += sp
            }
            cg.strokePath()
            x += sp
        }

        // 中央高亮球
        let center = CGPoint(x: size.width / 2, y: size.height / 2)
        let r: CGFloat = 65
        cg.setFillColor(c1.withAlphaComponent(0.88).cgColor)
        cg.fillEllipse(in: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2))
        cg.setFillColor(UIColor.white.withAlphaComponent(0.28).cgColor)
        cg.fillEllipse(in: CGRect(x: center.x - 22, y: center.y - 26, width: 22, height: 13))
    }

    // MARK: - 雕刻图案

    private func drawCarvePattern(cg: CGContext, size: CGSize, colors: [UIColor], seed: Int) {
        let c1 = colors.first ?? UIColor(red: 0.45, green: 0.30, blue: 0.18, alpha: 1)
        let cx = size.width / 2, cy = size.height / 2

        // 同心圆
        for i in 1...9 {
            let r = CGFloat(i) * 22 + 18
            cg.setStrokeColor(c1.withAlphaComponent(0.12 + CGFloat(i) * 0.04).cgColor)
            cg.setLineWidth(2.5)
            cg.strokeEllipse(in: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2))
        }

        // 放射线
        let rays = 14 + seed % 6
        for i in 0..<rays {
            let a = CGFloat(i) / CGFloat(rays) * 2 * .pi
            cg.move(to: CGPoint(x: cx + cos(a) * 28, y: cy + sin(a) * 28))
            cg.addLine(to: CGPoint(x: cx + cos(a) * 220, y: cy + sin(a) * 220))
            cg.setStrokeColor(c1.withAlphaComponent(0.14).cgColor)
            cg.setLineWidth(1.5)
            cg.strokePath()
        }

        // 六边形主体
        let motifR: CGFloat = 65
        let path = UIBezierPath()
        for i in 0..<6 {
            let a = CGFloat(i) / 6 * 2 * .pi - .pi / 2
            let p = CGPoint(x: cx + cos(a) * motifR, y: cy + sin(a) * motifR)
            i == 0 ? path.move(to: p) : path.addLine(to: p)
        }
        path.close()
        cg.setFillColor(c1.withAlphaComponent(0.88).cgColor)
        cg.addPath(path.cgPath)
        cg.fillPath()
        cg.setStrokeColor(UIColor.white.withAlphaComponent(0.35).cgColor)
        cg.setLineWidth(2)
        cg.addPath(path.cgPath)
        cg.strokePath()

        cg.setFillColor(UIColor.white.withAlphaComponent(0.28).cgColor)
        cg.fillEllipse(in: CGRect(x: cx - 22, y: cy - 27, width: 22, height: 13))
    }

    // MARK: - 切割图案

    private func drawCutPattern(cg: CGContext, size: CGSize, colors: [UIColor], seed: Int) {
        let c1 = colors.first ?? UIColor(red: 0.3, green: 0.5, blue: 0.7, alpha: 1)
        let cx = size.width / 2, cy = size.height / 2
        let outerR: CGFloat = 165, innerR: CGFloat = 85
        let facets = 6 + seed % 4

        for i in 0..<facets {
            let a1 = CGFloat(i)     / CGFloat(facets) * 2 * .pi - .pi / 2
            let a2 = CGFloat(i + 1) / CGFloat(facets) * 2 * .pi - .pi / 2
            let p1 = CGPoint(x: cx + cos(a1) * outerR, y: cy + sin(a1) * outerR)
            let p2 = CGPoint(x: cx + cos(a2) * outerR, y: cy + sin(a2) * outerR)
            let p3 = CGPoint(x: cx + cos(a1) * innerR, y: cy + sin(a1) * innerR)
            let p4 = CGPoint(x: cx + cos(a2) * innerR, y: cy + sin(a2) * innerR)

            // 外圈面
            let outer = UIBezierPath()
            outer.move(to: CGPoint(x: cx, y: cy))
            outer.addLine(to: p1); outer.addLine(to: p2); outer.close()
            cg.setFillColor(c1.withAlphaComponent(0.55 + CGFloat(i % 2) * 0.28).cgColor)
            cg.addPath(outer.cgPath); cg.fillPath()
            cg.setStrokeColor(UIColor.white.withAlphaComponent(0.45).cgColor)
            cg.setLineWidth(1.5)
            cg.addPath(outer.cgPath); cg.strokePath()

            // 内圈面
            let inner = UIBezierPath()
            inner.move(to: p3); inner.addLine(to: p4)
            inner.addLine(to: p2); inner.addLine(to: p1); inner.close()
            cg.setFillColor(c1.withAlphaComponent(0.75 + CGFloat(i % 2) * 0.18).cgColor)
            cg.addPath(inner.cgPath); cg.fillPath()
            cg.setStrokeColor(UIColor.white.withAlphaComponent(0.3).cgColor)
            cg.addPath(inner.cgPath); cg.strokePath()
        }

        cg.setFillColor(UIColor.white.withAlphaComponent(0.55).cgColor)
        cg.fillEllipse(in: CGRect(x: cx - 17, y: cy - 21, width: 17, height: 10))
    }

    // MARK: - 打磨图案

    private func drawPolishPattern(cg: CGContext, size: CGSize, colors: [UIColor], seed: Int) {
        let c1 = colors.first ?? UIColor(red: 0.5, green: 0.5, blue: 0.6, alpha: 1)
        let cx = size.width / 2, cy = size.height / 2
        let r: CGFloat = 155

        let gColors = [UIColor.white.withAlphaComponent(0.92).cgColor,
                       c1.cgColor,
                       c1.withAlphaComponent(0.25).cgColor] as CFArray
        if let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                 colors: gColors, locations: [0, 0.48, 1]) {
            cg.saveGState()
            cg.addEllipse(in: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2))
            cg.clip()
            cg.drawRadialGradient(
                grad,
                startCenter: CGPoint(x: cx - r * 0.32, y: cy - r * 0.38), startRadius: 0,
                endCenter: CGPoint(x: cx, y: cy), endRadius: r, options: []
            )
            cg.restoreGState()
        }

        cg.setStrokeColor(UIColor.white.withAlphaComponent(0.35).cgColor)
        cg.setLineWidth(4)
        cg.strokeEllipse(in: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2))

        for i in 0..<5 {
            let a = CGFloat(i) * .pi / 2.5 + CGFloat(seed % 5) * 0.2
            let px = cx + cos(a) * r * 0.5, py = cy + sin(a) * r * 0.5
            cg.setStrokeColor(UIColor.white.withAlphaComponent(0.12).cgColor)
            cg.setLineWidth(1)
            cg.strokeEllipse(in: CGRect(x: px - 22, y: py - 8, width: 44, height: 16))
        }
    }

    // MARK: - 锻造图案

    private func drawForgePattern(cg: CGContext, size: CGSize, colors: [UIColor], seed: Int) {
        let c1 = colors.first ?? UIColor(red: 0.5, green: 0.35, blue: 0.20, alpha: 1)
        var rng = SeededRandom(seed: seed)
        let cx = size.width / 2, cy = size.height / 2

        for _ in 0..<22 {
            let px = CGFloat(rng.next()) * size.width
            let py = CGFloat(rng.next()) * size.height
            let pr = CGFloat(rng.next()) * 55 + 18
            let br = CGFloat(rng.next()) * 0.4 + 0.5
            cg.setFillColor(c1.withAlphaComponent(br).cgColor)
            cg.fillEllipse(in: CGRect(x: px - pr, y: py - pr, width: pr * 2, height: pr * 2))
        }

        let sw: CGFloat = 115, sh: CGFloat = 155
        let shape = UIBezierPath(roundedRect: CGRect(x: cx - sw / 2, y: cy - sh / 2, width: sw, height: sh), cornerRadius: 14)
        cg.setFillColor(c1.withAlphaComponent(0.92).cgColor)
        cg.addPath(shape.cgPath); cg.fillPath()
        cg.setStrokeColor(UIColor(red: 1, green: 0.62, blue: 0.12, alpha: 0.45).cgColor)
        cg.setLineWidth(8)
        cg.addPath(shape.cgPath); cg.strokePath()
        cg.setFillColor(UIColor.white.withAlphaComponent(0.28).cgColor)
        cg.fillEllipse(in: CGRect(x: cx - 28, y: cy - 48, width: 22, height: 13))
    }

    private func drawMaterialLabel(ctx: UIGraphicsImageRendererContext, size: CGSize, materials: [String]) {
        let text = materials.prefix(3).joined(separator: " · ") as NSString
        let attrs: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 13, weight: .semibold),
            .foregroundColor: UIColor.white.withAlphaComponent(0.75)
        ]
        let tw = text.size(withAttributes: attrs).width
        text.draw(at: CGPoint(x: (size.width - tw) / 2, y: size.height - 34), withAttributes: attrs)
    }

    // MARK: - AnimeGAN 风格迁移（输入 256×256）

    private func applyStyleTransfer(to image: UIImage) -> UIImage? {
        let resized = image.aiResized(to: CGSize(width: 256, height: 256))
        guard let buf = resized.toCVPixelBuffer(width: 256, height: 256),
              let model = try? animeganPaprika(configuration: MLModelConfiguration()),
              let output = try? model.prediction(input: animeganPaprikaInput(test__0: buf)),
              let outBuf = output.image as? CVPixelBuffer,
              let result = UIImage(cvPixelBuffer: outBuf) else { return nil }
        return result.aiResized(to: CGSize(width: 512, height: 512))
    }

    // MARK: - IS-Net 分割清底（输入 1024×1024）

    private func applySegmentationCleanup(to image: UIImage) -> UIImage? {
        let resized = image.aiResized(to: CGSize(width: 1024, height: 1024))
        guard let buf = resized.toCVPixelBuffer(width: 1024, height: 1024),
              let model = try? is_net_genral_use(configuration: MLModelConfiguration()),
              let output = try? model.prediction(input: is_net_genral_useInput(x_1: buf)),
              let maskBuf = output.activation_out as? CVPixelBuffer,
              let mask = maskUIImage(from: maskBuf) else { return nil }

        let result = blendWithWhite(image: resized, mask: mask)
        return result.aiResized(to: CGSize(width: 512, height: 512))
    }

    private func maskUIImage(from buffer: CVPixelBuffer) -> UIImage? {
        CVPixelBufferLockBaseAddress(buffer, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(buffer, .readOnly) }
        let w = CVPixelBufferGetWidth(buffer)
        let h = CVPixelBufferGetHeight(buffer)
        guard let base = CVPixelBufferGetBaseAddress(buffer) else { return nil }
        let bpr = CVPixelBufferGetBytesPerRow(buffer)
        let fmt = CVPixelBufferGetPixelFormatType(buffer)

        let renderer = UIGraphicsImageRenderer(size: CGSize(width: w, height: h))
        return renderer.image { _ in
            for y in 0..<h {
                for x in 0..<w {
                    let off = y * bpr + x * (fmt == kCVPixelFormatType_OneComponent8 ? 1 : 4)
                    let val: UInt8
                    if fmt == kCVPixelFormatType_OneComponent8 {
                        val = base.load(fromByteOffset: off, as: UInt8.self)
                    } else {
                        val = UInt8(min(max(base.load(fromByteOffset: off, as: Float.self) * 255, 0), 255))
                    }
                    UIColor(white: CGFloat(val) / 255, alpha: 1).setFill()
                    UIRectFill(CGRect(x: x, y: y, width: 1, height: 1))
                }
            }
        }
    }

    private func blendWithWhite(image: UIImage, mask: UIImage) -> UIImage {
        guard let ci = CIImage(image: image), let cm = CIImage(image: mask),
              let f = CIFilter(name: "CIBlendWithMask") else { return image }
        f.setValue(ci, forKey: kCIInputImageKey)
        f.setValue(CIImage(color: .white).cropped(to: ci.extent), forKey: kCIInputBackgroundImageKey)
        f.setValue(cm, forKey: kCIInputMaskImageKey)
        guard let out = f.outputImage,
              let cg = CIContext().createCGImage(out, from: out.extent) else { return image }
        return UIImage(cgImage: cg)
    }
}

// MARK: - Seeded Random

private struct SeededRandom {
    private var state: UInt64
    init(seed: Int) { state = UInt64(bitPattern: Int64(seed &+ 1)) }
    mutating func next() -> Double {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        return Double(state >> 33) / Double(UInt64.max >> 33)
    }
}

// MARK: - UIImage 扩展

extension UIImage {
    func aiResized(to size: CGSize) -> UIImage {
        UIGraphicsImageRenderer(size: size).image { _ in
            draw(in: CGRect(origin: .zero, size: size))
        }
    }

    func toCVPixelBuffer(width: Int, height: Int) -> CVPixelBuffer? {
        var buf: CVPixelBuffer?
        guard CVPixelBufferCreate(
            kCFAllocatorDefault, width, height,
            kCVPixelFormatType_32BGRA,
            [kCVPixelBufferIOSurfacePropertiesKey: [:]] as CFDictionary,
            &buf
        ) == kCVReturnSuccess, let buffer = buf else { return nil }

        CVPixelBufferLockBaseAddress(buffer, [])
        defer { CVPixelBufferUnlockBaseAddress(buffer, []) }

        guard let ctx = CGContext(
            data: CVPixelBufferGetBaseAddress(buffer),
            width: width, height: height,
            bitsPerComponent: 8,
            bytesPerRow: CVPixelBufferGetBytesPerRow(buffer),
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue
        ) else { return nil }

        if let cg = cgImage {
            ctx.draw(cg, in: CGRect(x: 0, y: 0, width: width, height: height))
        }
        return buffer
    }

    convenience init?(cvPixelBuffer: CVPixelBuffer) {
        let ci = CIImage(cvPixelBuffer: cvPixelBuffer)
        guard let cg = CIContext().createCGImage(ci, from: ci.extent) else { return nil }
        self.init(cgImage: cg)
    }
}

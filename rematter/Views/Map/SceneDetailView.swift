import SwiftUI

struct SceneDetailView: View {
    let scene: GameScene
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: DataStore
    @State private var explorationDepth: Double = 0.33  // 捏合控制
    @State private var panOffset: Double = 0             // 滑动条横向控制 0~1
    @State private var lastScale: CGFloat = 1.0
    @State private var showBackpack = false
    @State private var collectedNotice: String? = nil
    @State private var particleEffect: [ParticleData] = []

    var body: some View {
        GeometryReader { geo in
            let imageWidth  = geo.size.width * 2.2
            let maxShift    = imageWidth - geo.size.width          // 最大可移动量
            let imageOffset = -panOffset * maxShift                 // 负值：图片向左偏移

            ZStack(alignment: .topLeading) {
                // 背景图，宽度 2.2x，高度撑满屏幕
                SceneBackgroundView(scene: scene)
                    .frame(width: imageWidth, height: geo.size.height)
                    .offset(x: imageOffset)
                    .ignoresSafeArea()

                // 素材热点：跟随图片偏移
                ForEach(availableMaterials) { template in
                    let hx = template.hotspotPosition.x * imageWidth + imageOffset
                    let hy = template.hotspotPosition.y * (geo.size.height - 150)
                    if hx > 20 && hx < geo.size.width - 20 {
                        MaterialHotspot(
                            template: template,
                            scene: scene,
                            explorationDepth: explorationDepth
                        ) { collect(template) }
                        .position(x: hx, y: hy)
                    }
                }

                // 粒子
                ForEach(particleEffect) { p in
                    Text(p.emoji)
                        .font(.system(size: 24))
                        .position(p.position)
                        .opacity(p.opacity)
                }

                VStack(spacing: 0) {
                    // 顶部导航
                    HStack {
                        Button { dismiss() } label: {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundColor(.white)
                                .padding(10)
                                .background(Color.black.opacity(0.35))
                                .clipShape(Circle())
                        }
                        Spacer()
                        Text(scene.name)
                            .font(.system(size: 22, weight: .bold))
                            .foregroundColor(.white)
                            .shadow(color: .black.opacity(0.5), radius: 4)
                        Spacer()
                        BackpackBadgeButton(count: store.backpack.count) {
                            showBackpack = true
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 56)
                    .padding(.bottom, 16)
                    .background(
                        LinearGradient(
                            colors: [Color.black.opacity(0.5), Color.clear],
                            startPoint: .top, endPoint: .bottom
                        )
                    )

                    Spacer()

                    // 底部控制区
                    VStack(spacing: 12) {
                        // 采集通知
                        if let notice = collectedNotice {
                            Text(notice)
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 20)
                                .padding(.vertical, 10)
                                .background(Color.black.opacity(0.6))
                                .clipShape(Capsule())
                                .transition(.move(edge: .bottom).combined(with: .opacity))
                        }

                        // 探索深度提示（捏合控制）
                        HStack {
                            Image(systemName: "hand.pinch")
                                .font(.system(size: 13))
                                .foregroundColor(.white.opacity(0.7))
                            Text("捏合调整深度")
                                .font(.system(size: 13))
                                .foregroundColor(.white.opacity(0.8))
                            Spacer()
                            Text(depthLabel)
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(scene.accentColor)
                        }
                        .padding(.horizontal, 24)

                        // 横向滑动条
                        HStack(spacing: 10) {
                            Image(systemName: "arrow.left")
                                .font(.system(size: 10))
                                .foregroundColor(.white.opacity(0.5))
                                .frame(width: 16)
                            Slider(value: $panOffset, in: 0...1)
                                .tint(scene.accentColor)
                            Image(systemName: "arrow.right")
                                .font(.system(size: 10))
                                .foregroundColor(.white.opacity(0.5))
                                .frame(width: 16)
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 14)
                        .background(Capsule().fill(.ultraThinMaterial))
                        .padding(.horizontal, 20)
                        .padding(.bottom, 100)
                    }
                    .background(
                        LinearGradient(
                            colors: [Color.clear, Color.black.opacity(0.6)],
                            startPoint: .top, endPoint: .bottom
                        )
                    )
                }
                .frame(width: geo.size.width)
            }
            // 捏合手势控制探索深度
            .gesture(
                MagnificationGesture()
                    .onChanged { scale in
                        let delta = Double(scale / lastScale)
                        lastScale = scale
                        let change = (delta - 1.0) * 0.8
                        explorationDepth = min(1, max(0, explorationDepth + change))
                    }
                    .onEnded { _ in lastScale = 1.0 }
            )
        }
        .ignoresSafeArea()
        .sheet(isPresented: $showBackpack) { BackpackView() }
    }

    // MARK: - Computed

    private var availableMaterials: [MaterialTemplate] {
        scene.materials.filter { t in
            if explorationDepth < 0.33 { return t.rarity == 1 }
            if explorationDepth < 0.66 { return t.rarity <= 2 }
            return true
        }
    }

    private var depthLabel: String {
        if explorationDepth < 0.33 { return "浅层探索" }
        if explorationDepth < 0.66 { return "中层探索" }
        return "深度探索"
    }

    // MARK: - Actions

    private func collect(_ template: MaterialTemplate) {
        store.addMaterial(template, from: scene)
        let impact = UIImpactFeedbackGenerator(style: .medium)
        impact.impactOccurred()
        withAnimation(.spring()) {
            collectedNotice = "✓ 采集到 \(template.name) ×1"
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
            withAnimation { collectedNotice = nil }
        }
        spawnParticles(near: template.hotspotPosition)
    }

    private func spawnParticles(near relPos: CGPoint) {
        let screenW = UIScreen.main.bounds.width
        let imageW  = screenW * 2.2
        let maxShift = imageW - screenW
        let ox = relPos.x * imageW - panOffset * maxShift
        let oy = relPos.y * (UIScreen.main.bounds.height - 150)
        let origin = CGPoint(x: ox, y: oy)
        let emojis = ["✨", "🌟", "💫", "⭐"]
        for i in 0..<6 {
            let p = ParticleData(id: UUID(), emoji: emojis[i % emojis.count], position: origin, opacity: 1)
            particleEffect.append(p)
            withAnimation(.easeOut(duration: 0.8)) {
                if let idx = particleEffect.firstIndex(where: { $0.id == p.id }) {
                    particleEffect[idx].position = CGPoint(
                        x: origin.x + CGFloat.random(in: -60...60),
                        y: origin.y - CGFloat.random(in: 40...100)
                    )
                    particleEffect[idx].opacity = 0
                }
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) {
            particleEffect.removeAll()
        }
    }
}

// MARK: - Scene Background

struct SceneBackgroundView: View {
    let scene: GameScene

    var body: some View {
        ZStack {
            // 渐变兜底色
            LinearGradient(
                colors: [scene.color, scene.accentColor.opacity(0.6), scene.color.opacity(0.4)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            // 场景图（有同名 Asset 则显示）
            Image(scene.name)
                .resizable()
                .scaledToFill()
                .overlay(Color.black.opacity(0.1))
        }
    }
}

// MARK: - Material Hotspot

struct MaterialHotspot: View {
    let template: MaterialTemplate
    let scene: GameScene
    let explorationDepth: Double
    let onTap: () -> Void

    @State private var bounce = false
    @State private var tapped = false

    var body: some View {
        Button(action: {
            tapped = true
            onTap()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { tapped = false }
        }) {
            ZStack {
                Circle()
                    .fill(scene.color.opacity(0.85))
                    .frame(width: 50, height: 50)
                    .overlay(Circle().stroke(Color.white.opacity(0.6), lineWidth: 1.5))
                    .shadow(color: scene.accentColor.opacity(0.7), radius: 8)

                Image(systemName: template.icon)
                    .font(.system(size: 20))
                    .foregroundColor(.white)
            }
        }
        .scaleEffect(tapped ? 1.3 : (bounce ? 1.05 : 1.0))
        .animation(.spring(response: 0.3, dampingFraction: 0.5), value: tapped)
        .animation(.easeInOut(duration: 1.4).repeatForever(autoreverses: true), value: bounce)
        .onAppear { bounce = true }
    }
}

// MARK: - Particle Data

struct ParticleData: Identifiable {
    let id: UUID
    let emoji: String
    var position: CGPoint
    var opacity: Double
}

// MARK: - Comparable clamp helper

extension Comparable {
    func clamped(to range: ClosedRange<Self>) -> Self {
        min(max(self, range.lowerBound), range.upperBound)
    }
}

#Preview {
    SceneDetailView(scene: DataStore.shared.scenes[0])
        .environmentObject(DataStore.shared)
}

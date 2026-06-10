import SwiftUI

struct WorldMapView: View {
    @EnvironmentObject private var store: DataStore
    @State private var selectedScene: GameScene? = nil
    @State private var showScene = false
    @State private var showBackpack = false

    // 地图拖拽 & 缩放状态
    @State private var offset: CGSize = .zero
    @State private var lastOffset: CGSize = .zero
    @State private var scale: CGFloat = 1.0
    @State private var lastScale: CGFloat = 1.0

    var body: some View {
        GeometryReader { geo in
            let screenW = geo.size.width
            let screenH = geo.size.height
            let mapW = screenW * 2.2
            let mapH = screenH * 2.2   // 高度也用 2.2 确保图片撑满不留边

            ZStack {
                // 世界大地图（可拖拽/缩放）
                ZStack {
                    MapBackgroundView()
                        .frame(width: mapW, height: mapH)

                    ForEach(store.scenes) { scene in
                        SceneMarkerButton(scene: scene) {
                            selectedScene = scene
                            showScene = true
                        }
                        .position(
                            x: scene.mapPosition.x * mapW,
                            y: scene.mapPosition.y * mapH
                        )
                    }
                }
                .scaleEffect(scale)
                .offset(offset)
                .gesture(
                    SimultaneousGesture(
                        DragGesture()
                            .onChanged { v in
                                let proposed = CGSize(
                                    width: lastOffset.width + v.translation.width,
                                    height: lastOffset.height + v.translation.height
                                )
                                offset = clampedOffset(proposed, mapW: mapW, mapH: mapH, screenW: screenW, screenH: screenH)
                            }
                            .onEnded { _ in lastOffset = offset },
                        MagnificationGesture()
                            .onChanged { v in
                                scale = max(0.6, min(2.5, lastScale * v))
                                offset = clampedOffset(offset, mapW: mapW, mapH: mapH, screenW: screenW, screenH: screenH)
                            }
                            .onEnded { _ in
                                lastScale = scale
                                lastOffset = offset
                            }
                    )
                )
                .animation(.interactiveSpring(), value: offset)

                // 顶部 HUD
                VStack {
                    HStack {
                        Text("探索地图")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundColor(.white)
                        Spacer()
                        BackpackBadgeButton(count: store.backpack.count) {
                            showBackpack = true
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 56)
                    .padding(.bottom, 12)
                    .background(
                        LinearGradient(
                            colors: [Color.innoDark.opacity(0.7), Color.innoDark.opacity(0)],
                            startPoint: .top, endPoint: .bottom
                        )
                    )
                    Spacer()
                }
            }
            // 明确给 ZStack 设 frame 再 clip，四边全部裁剪
            .frame(width: screenW, height: screenH)
            .clipped()
        }
        .ignoresSafeArea()
        .fullScreenCover(item: $selectedScene) { scene in
            SceneDetailView(scene: scene)
        }
        .sheet(isPresented: $showBackpack) {
            BackpackView()
        }
    }

    private func clampedOffset(_ proposed: CGSize, mapW: CGFloat, mapH: CGFloat, screenW: CGFloat, screenH: CGFloat) -> CGSize {
        let scaledW = mapW * scale
        let scaledH = mapH * scale
        let maxX = max(0, (scaledW - screenW) / 2)
        let maxY = max(0, (scaledH - screenH) / 2)
        return CGSize(
            width:  proposed.width.clamped(to: -maxX...maxX),
            height: proposed.height.clamped(to: -maxY...maxY)
        )
    }
}

// MARK: - Map Background

struct MapBackgroundView: View {
    var body: some View {
        ZStack {
            // 主页背景图
            Image("主页")
                .resizable()
                .scaledToFill()

            // 各地形色彩光晕
            ForEach(DataStore.shared.scenes) { scene in
                Circle()
                    .fill(scene.color.opacity(0.4))
                    .frame(width: 120, height: 120)
                    .blur(radius: 30)
                    .position(x: scene.mapPosition.x * 700, y: scene.mapPosition.y * 600)
            }
        }
    }
}

// MARK: - Scene Marker Button

struct SceneMarkerButton: View {
    let scene: GameScene
    let action: () -> Void
    @State private var pulse = false

    var body: some View {
        Button(action: action) {
            ZStack {
                // 脉冲动画
                Circle()
                    .fill(scene.accentColor.opacity(0.3))
                    .frame(width: pulse ? 72 : 56, height: pulse ? 72 : 56)
                    .animation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true), value: pulse)

                Circle()
                    .fill(scene.color)
                    .frame(width: 52, height: 52)
                    .overlay(
                        Circle().stroke(Color.white.opacity(0.5), lineWidth: 2)
                    )

                VStack(spacing: 2) {
                    Text(scene.emoji)
                        .font(.system(size: 22))
                    Text(scene.name)
                        .font(.system(size: 9, weight: .bold))
                        .foregroundColor(.white)
                }
            }
        }
        .onAppear { pulse = true }
    }
}

// MARK: - Backpack Badge Button

struct BackpackBadgeButton: View {
    let count: Int
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack(alignment: .topTrailing) {
                Image(systemName: "bag.fill")
                    .font(.system(size: 22))
                    .foregroundColor(.white)
                    .padding(8)
                    .background(Color.black.opacity(0.4))
                    .clipShape(Circle())

                if count > 0 {
                    Text("\(min(count, 99))")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(.white)
                        .padding(4)
                        .background(Color.red)
                        .clipShape(Circle())
                        .offset(x: 4, y: -4)
                }
            }
        }
    }
}

#Preview {
    WorldMapView()
        .environmentObject(DataStore.shared)
}

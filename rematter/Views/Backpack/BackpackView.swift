import SwiftUI

// MARK: - BackpackView

struct BackpackView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: DataStore
    @State private var searchText = ""

    private var filtered: [Material] {
        guard !searchText.isEmpty else { return store.backpack }
        return store.backpack.filter {
            $0.name.contains(searchText) || $0.sceneName.contains(searchText)
        }
    }

    private var grouped: [(scene: String, items: [Material])] {
        let dict = Dictionary(grouping: filtered, by: { $0.sceneName })
        return dict.keys.sorted().map { (scene: $0, items: dict[$0] ?? []) }
    }

    var body: some View {
        ZStack {
            // 背景
            LinearGradient(
                colors: [Color(hex: "#0D2010"), Color(hex: "#162814"), Color(hex: "#1A3A1A")],
                startPoint: .top, endPoint: .bottom
            )
            .ignoresSafeArea()

            Circle()
                .fill(Color.innoPrimary.opacity(0.10))
                .frame(width: 280, height: 280)
                .blur(radius: 55)
                .offset(x: 80, y: -120)

            VStack(spacing: 0) {
                // 顶部栏
                HStack {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundColor(.white.opacity(0.7))
                            .frame(width: 32, height: 32)
                            .background(Color.white.opacity(0.1))
                            .clipShape(Circle())
                    }
                    Spacer()
                    VStack(spacing: 2) {
                        Text("背包")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(.white)
                        Text("\(store.backpack.count) 种素材")
                            .font(.system(size: 11))
                            .foregroundColor(Color.innoPrimary.opacity(0.8))
                    }
                    Spacer()
                    // 占位平衡
                    Color.clear.frame(width: 32, height: 32)
                }
                .padding(.horizontal, 20)
                .padding(.top, 20)
                .padding(.bottom, 14)

                // 搜索栏
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 13))
                        .foregroundColor(Color.innoPrimary.opacity(0.7))
                    TextField("", text: $searchText)
                        .placeholder(when: searchText.isEmpty) {
                            Text("搜索素材或场景…")
                                .foregroundColor(.white.opacity(0.3))
                                .font(.system(size: 13))
                        }
                        .font(.system(size: 13))
                        .foregroundColor(.white)
                        .autocapitalization(.none)
                    if !searchText.isEmpty {
                        Button { searchText = "" } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(.white.opacity(0.3))
                                .font(.system(size: 13))
                        }
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 9)
                .background(Color.white.opacity(0.07))
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.white.opacity(0.1), lineWidth: 1))
                .padding(.horizontal, 20)
                .padding(.bottom, 14)

                // 内容
                if store.backpack.isEmpty {
                    Spacer()
                    VStack(spacing: 14) {
                        Image(systemName: "bag")
                            .font(.system(size: 52))
                            .foregroundColor(.white.opacity(0.15))
                        Text("背包是空的")
                            .font(.system(size: 17, weight: .medium))
                            .foregroundColor(.white.opacity(0.35))
                        Text("去探索场景采集素材吧")
                            .font(.system(size: 13))
                            .foregroundColor(.white.opacity(0.2))
                    }
                    Spacer()
                } else {
                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 20) {
                            ForEach(grouped, id: \.scene) { group in
                                VStack(alignment: .leading, spacing: 10) {
                                    // 场景标题
                                    HStack(spacing: 6) {
                                        Text(sceneEmoji(group.scene))
                                            .font(.system(size: 14))
                                        Text(group.scene)
                                            .font(.system(size: 13, weight: .semibold))
                                            .foregroundColor(Color.innoPrimary)
                                        Text("·  \(group.items.count) 种")
                                            .font(.system(size: 11))
                                            .foregroundColor(.white.opacity(0.3))
                                        Spacer()
                                    }
                                    .padding(.horizontal, 4)

                                    // 4列素材网格
                                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 4), spacing: 10) {
                                        ForEach(group.items) { mat in
                                            BackpackMaterialCard(material: mat)
                                        }
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.bottom, 40)
                    }
                }
            }
        }
    }

    private func sceneEmoji(_ name: String) -> String {
        DataStore.shared.scenes.first { $0.name == name }?.emoji ?? "📦"
    }
}

// MARK: - BackpackMaterialCard

struct BackpackMaterialCard: View {
    let material: Material
    @EnvironmentObject private var store: DataStore
    @State private var pressed = false

    var body: some View {
        VStack(spacing: 5) {
            ZStack(alignment: .topTrailing) {
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.white.opacity(0.07))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.innoPrimary.opacity(0.25), lineWidth: 1)
                    )
                    .frame(height: 68)

                Image(systemName: material.icon)
                    .font(.system(size: 26))
                    .foregroundColor(Color.innoPrimary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding(.top, 8)

                // 数量角标
                Text("×\(material.quantity)")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 2)
                    .background(Color.innoTabBg)
                    .clipShape(Capsule())
                    .padding(4)
            }
            .frame(height: 68)

            Text(material.name)
                .font(.system(size: 10, weight: .medium))
                .foregroundColor(.white.opacity(0.75))
                .lineLimit(1)
        }
        .scaleEffect(pressed ? 0.92 : 1)
        .animation(.spring(response: 0.22), value: pressed)
        .onLongPressGesture(minimumDuration: 0.1,
            pressing: { p in pressed = p },
            perform: {}
        )
        .contextMenu {
            Button(role: .destructive) {
                store.removeMaterial(id: material.id)
            } label: {
                Label("丢弃", systemImage: "trash")
            }
        }
    }
}

// MARK: - BackpackPickerView（合成台选材用）

struct BackpackPickerView: View {
    @EnvironmentObject private var store: DataStore
    @Environment(\.dismiss) private var dismiss
    let onSelect: (Material) -> Void

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(hex: "#0D2010"), Color(hex: "#1A3A1A")],
                startPoint: .top, endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                // 标题
                HStack {
                    Text("选择素材")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(.white)
                    Spacer()
                    Button { dismiss() } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 20))
                            .foregroundColor(.white.opacity(0.4))
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 16)

                if store.backpack.isEmpty {
                    Spacer()
                    Text("背包为空，先去探索场景采集素材")
                        .font(.system(size: 14))
                        .foregroundColor(.white.opacity(0.3))
                        .multilineTextAlignment(.center)
                        .padding()
                    Spacer()
                } else {
                    ScrollView(showsIndicators: false) {
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 3), spacing: 12) {
                            ForEach(store.backpack) { mat in
                                Button { onSelect(mat) } label: {
                                    VStack(spacing: 6) {
                                        ZStack(alignment: .topTrailing) {
                                            RoundedRectangle(cornerRadius: 14)
                                                .fill(Color.white.opacity(0.08))
                                                .overlay(
                                                    RoundedRectangle(cornerRadius: 14)
                                                        .stroke(Color.innoPrimary.opacity(0.3), lineWidth: 1)
                                                )
                                                .frame(height: 76)

                                            Image(systemName: mat.icon)
                                                .font(.system(size: 28))
                                                .foregroundColor(Color.innoPrimary)
                                                .frame(maxWidth: .infinity, maxHeight: .infinity)

                                            Text("×\(mat.quantity)")
                                                .font(.system(size: 10, weight: .bold))
                                                .foregroundColor(.white)
                                                .padding(.horizontal, 5)
                                                .padding(.vertical, 2)
                                                .background(Color.innoTabBg)
                                                .clipShape(Capsule())
                                                .padding(5)
                                        }
                                        .frame(height: 76)

                                        Text(mat.name)
                                            .font(.system(size: 11, weight: .medium))
                                            .foregroundColor(.white.opacity(0.8))
                                            .lineLimit(1)
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.bottom, 40)
                    }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }
}

// MARK: - TextField placeholder helper

extension View {
    func placeholder<Content: View>(
        when shouldShow: Bool,
        @ViewBuilder placeholder: () -> Content
    ) -> some View {
        ZStack(alignment: .leading) {
            if shouldShow { placeholder() }
            self
        }
    }
}

#Preview {
    BackpackView()
        .environmentObject(DataStore.shared)
}

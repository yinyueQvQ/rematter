import SwiftUI

struct ForgeView: View {
    @EnvironmentObject private var store: DataStore
    @State private var slots: [Material?] = [nil, nil, nil]
    @State private var selectedTechniqueId: String = "carve"
    @State private var craftedItem: CraftedItem? = nil
    @State private var isGenerating = false
    @State private var generationProgress: Double = 0
    @State private var arrowAnimating = false
    @State private var showBackpackPicker = false
    @State private var pickingSlot = 0
    @State private var showResult = false

    private var selectedTechnique: Technique {
        store.techniques.first { $0.id == selectedTechniqueId } ?? store.techniques[0]
    }

    private var canForge: Bool {
        slots.compactMap { $0 }.count >= 1 && !isGenerating
    }

    var body: some View {
        ZStack {
            // 深绿背景
            LinearGradient(
                colors: [Color(hex: "#0D2010"), Color(hex: "#162814"), Color(hex: "#1A3A1A")],
                startPoint: .top, endPoint: .bottom
            )
            .ignoresSafeArea()

            // 背景光晕
            Circle()
                .fill(Color.innoPrimary.opacity(0.12))
                .frame(width: 320, height: 320)
                .blur(radius: 60)
                .offset(y: -80)

            VStack(spacing: 0) {
                // 顶部标题
                HStack {
                    Image(systemName: "square.on.square.intersection.dashed")
                        .foregroundColor(.innoPrimary)
                    Text("合成台")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(.white)
                    Spacer()
                }
                .padding(.horizontal, 24)
                .padding(.top, 4)
                .padding(.bottom, 8)

                // 结果展示区
                ResultDisplayArea(
                    craftedItem: craftedItem,
                    isGenerating: isGenerating,
                    progress: generationProgress
                )
                .padding(.horizontal, 20)
                .padding(.top, 8)

                // 向上箭头动画
                VStack(spacing: 4) {
                    ForEach(0..<3) { i in
                        Image(systemName: "chevron.up")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(.innoPrimary.opacity(arrowAnimating ? 1 : 0.3 + Double(i) * 0.2))
                            .offset(y: arrowAnimating ? -CGFloat(i) * 4 : 0)
                    }
                }
                .padding(.vertical, 12)
                .onAppear {
                    withAnimation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true)) {
                        arrowAnimating = true
                    }
                }

                // 三个素材槽
                HStack(spacing: 14) {
                    ForEach(0..<3, id: \.self) { i in
                        MaterialSlotView(
                            material: slots[i],
                            index: i
                        ) {
                            pickingSlot = i
                            showBackpackPicker = true
                        } onRemove: {
                            slots[i] = nil
                        }
                    }
                }
                .padding(.horizontal, 20)

                // 槽位标签
                HStack(spacing: 14) {
                    ForEach(0..<3, id: \.self) { _ in
                        Text("材料")
                            .font(.system(size: 11))
                            .foregroundColor(.white.opacity(0.4))
                            .frame(maxWidth: .infinity)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 6)

                // 工艺选择（撑满宽度）
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(store.techniques) { t in
                            Button {
                                selectedTechniqueId = t.id
                            } label: {
                                HStack(spacing: 4) {
                                    Image(systemName: t.icon)
                                        .font(.system(size: 11))
                                    Text(t.name)
                                        .font(.system(size: 12, weight: .semibold))
                                }
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .background(selectedTechniqueId == t.id ? Color.innoPrimary : Color.white.opacity(0.1))
                                .foregroundColor(selectedTechniqueId == t.id ? .white : .white.opacity(0.6))
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                }
                .padding(.top, 10)

                Spacer()

                // 合成按钮
                Button {
                    forge()
                } label: {
                    HStack(spacing: 10) {
                        if isGenerating {
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                .scaleEffect(0.85)
                            Text("合成中...")
                        } else {
                            Image(systemName: "sparkles")
                            Text("合 成")
                        }
                    }
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(canForge ? .white : .white.opacity(0.4))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 18)
                    .background(
                        canForge
                        ? LinearGradient(colors: [Color.innoPrimary, Color(hex: "#3DAA7A")], startPoint: .leading, endPoint: .trailing)
                        : LinearGradient(colors: [Color.gray.opacity(0.3), Color.gray.opacity(0.3)], startPoint: .leading, endPoint: .trailing)
                    )
                    .clipShape(Capsule())
                    .shadow(color: canForge ? Color.innoPrimary.opacity(0.4) : .clear, radius: 12, y: 4)
                }
                .disabled(!canForge)
                .padding(.horizontal, 28)
                .padding(.bottom, 100)
            }
        }
        .sheet(isPresented: $showBackpackPicker) {
            BackpackPickerView { material in
                slots[pickingSlot] = material
                showBackpackPicker = false
            }
        }
        .sheet(isPresented: $showResult) {
            if let item = craftedItem {
                CraftResultView(item: item) {
                    showResult = false
                    // 清空槽位准备下一次
                    slots = [nil, nil, nil]
                }
            }
        }
    }

    // MARK: - Forge Logic

    private func forge() {
        guard canForge else { return }
        isGenerating = true
        generationProgress = 0

        let materialNames = slots.compactMap { $0?.name }
        let techniqueKeyword = selectedTechnique.promptKeyword
        let techniqueName = selectedTechnique.name

        // 生成提示词
        let prompt = "\(materialNames.joined(separator: ", ")), \(techniqueKeyword) crafted handmade object, masterpiece, high quality, studio lighting, white background"

        // 模拟进度（真实 SD 会通过回调更新）
        let progressTimer = Timer.scheduledTimer(withTimeInterval: 0.12, repeats: true) { t in
            DispatchQueue.main.async {
                if generationProgress < 0.9 {
                    generationProgress += 0.025
                } else {
                    t.invalidate()
                }
            }
        }

        // 调用 AI 生图（占位：使用 StableDiffusionManager 若可用，否则生成占位图）
        generateImage(prompt: prompt, materialNames: materialNames, techniqueName: techniqueName) { image in
            progressTimer.invalidate()
            DispatchQueue.main.async {
                generationProgress = 1.0
                let imageData = image?.jpegData(compressionQuality: 0.85)
                let name = "\(techniqueName)\(materialNames.first ?? "物品")"
                let item = CraftedItem(
                    name: name,
                    imageData: imageData,
                    materials: materialNames,
                    technique: techniqueName,
                    category: guessCategory(materials: materialNames)
                )
                craftedItem = item
                store.addCraftedItem(item)
                isGenerating = false
                showResult = true
            }
        }
    }

    private func generateImage(prompt: String, materialNames: [String], techniqueName: String, completion: @escaping (UIImage?) -> Void) {
        let materialObjects = slots.compactMap { $0 }
        AIForgeManager.shared.generate(
            materials: materialNames,
            materialObjects: materialObjects,
            technique: selectedTechnique,
            progress: { p in
                DispatchQueue.main.async { self.generationProgress = 0.05 + p * 0.9 }
            },
            completion: completion
        )
    }

    private func guessCategory(materials: [String]) -> String {
        let woodMaterials = ["竹节", "竹根", "橡木", "树皮", "雪松木"]
        let stringMaterials = ["藤蔓", "麦秆", "芦苇", "水草"]
        if materials.contains(where: { woodMaterials.contains($0) }) && materials.contains(where: { stringMaterials.contains($0) }) {
            return "乐器"
        }
        if materials.contains(where: { ["岩石", "矿石", "砂石"].contains($0) }) { return "工具" }
        if materials.contains(where: { ["贝壳", "珊瑚", "冰晶"].contains($0) }) { return "生活用品" }
        return "其他"
    }
}

// MARK: - Result Display Area

struct ResultDisplayArea: View {
    let craftedItem: CraftedItem?
    let isGenerating: Bool
    let progress: Double

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 20)
                .fill(Color.white.opacity(0.07))
                .overlay(RoundedRectangle(cornerRadius: 20).stroke(Color.white.opacity(0.12), lineWidth: 1))

            if isGenerating {
                VStack(spacing: 14) {
                    ProgressView(value: progress)
                        .tint(Color.innoPrimary)
                        .padding(.horizontal, 40)
                    Text("AI 正在合成...")
                        .font(.system(size: 14))
                        .foregroundColor(.white.opacity(0.7))
                }
            } else if let item = craftedItem, let img = item.image {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFit()
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .padding(12)
            } else {
                VStack(spacing: 10) {
                    Image(systemName: "cube.transparent")
                        .font(.system(size: 48))
                        .foregroundColor(.white.opacity(0.2))
                    Text("合成")
                        .font(.system(size: 22, weight: .medium))
                        .foregroundColor(.white.opacity(0.3))
                }
            }
        }
        .frame(height: 200)
    }
}

// MARK: - Material Slot View

struct MaterialSlotView: View {
    let material: Material?
    let index: Int
    let onTap: () -> Void
    let onRemove: () -> Void

    var body: some View {
        Button(action: onTap) {
            ZStack {
                RoundedRectangle(cornerRadius: 14)
                    .fill(Color.white.opacity(0.08))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .stroke(
                                material != nil ? Color.innoPrimary.opacity(0.6) : Color.white.opacity(0.15),
                                style: StrokeStyle(lineWidth: 1.5, dash: material != nil ? [] : [6, 4])
                            )
                    )
                    .frame(height: 90)

                if let m = material {
                    VStack(spacing: 4) {
                        Image(systemName: m.icon)
                            .font(.system(size: 24))
                            .foregroundColor(.innoPrimary)
                        Text(m.name)
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(.white)
                            .lineLimit(1)
                    }
                } else {
                    VStack(spacing: 4) {
                        Image(systemName: "plus")
                            .font(.system(size: 18))
                            .foregroundColor(.white.opacity(0.3))
                        Text("放入材料")
                            .font(.system(size: 10))
                            .foregroundColor(.white.opacity(0.3))
                    }
                }
            }
        }
        .simultaneousGesture(
            LongPressGesture(minimumDuration: 0.5).onEnded { _ in onRemove() }
        )
    }
}

// MARK: - Slot Technique Label

struct SlotTechniqueLabel: View {
    let index: Int
    @Binding var selectedId: String
    let techniques: [Technique]

    // 只有中间槽位（index==1）全量显示工艺，两侧简化
    var body: some View {
        if index == 1 {
            // 工艺选择滚动
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(techniques) { t in
                        Button {
                            selectedId = t.id
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: t.icon)
                                    .font(.system(size: 11))
                                Text(t.name)
                                    .font(.system(size: 12, weight: .semibold))
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(selectedId == t.id ? Color.innoPrimary : Color.white.opacity(0.1))
                            .foregroundColor(selectedId == t.id ? .white : .white.opacity(0.6))
                            .clipShape(Capsule())
                        }
                    }
                }
            }
        } else {
            let label = index == 0 ? "材料" : "材料"
            Text(label)
                .font(.system(size: 11))
                .foregroundColor(.white.opacity(0.4))
                .frame(maxWidth: .infinity)
        }
    }
}

// MARK: - Craft Result View

struct CraftResultView: View {
    let item: CraftedItem
    let onDone: () -> Void

    var body: some View {
        ZStack {
            Color.innoDark.ignoresSafeArea()

            VStack(spacing: 24) {
                Text("合成成功！")
                    .font(.system(size: 26, weight: .bold))
                    .foregroundColor(.white)

                if let img = item.image {
                    Image(uiImage: img)
                        .resizable()
                        .scaledToFit()
                        .frame(maxWidth: 280, maxHeight: 280)
                        .clipShape(RoundedRectangle(cornerRadius: 20))
                        .shadow(color: Color.innoPrimary.opacity(0.5), radius: 20)
                }

                Text(item.name)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundColor(.white)

                HStack(spacing: 8) {
                    ForEach(item.materials, id: \.self) { m in
                        Text(m)
                            .font(.system(size: 12))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Color.innoPrimary.opacity(0.3))
                            .foregroundColor(.white)
                            .clipShape(Capsule())
                    }
                    Text(item.technique)
                        .font(.system(size: 12))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Color.innoAccent.opacity(0.3))
                        .foregroundColor(.white)
                        .clipShape(Capsule())
                }

                Button(action: onDone) {
                    Text("继续合成")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(Color.innoPrimary)
                        .clipShape(Capsule())
                }
                .padding(.horizontal, 40)
            }
            .padding(24)
        }
    }
}

#Preview {
    ForgeView()
        .environmentObject(DataStore.shared)
}

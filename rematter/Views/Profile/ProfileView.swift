import SwiftUI

struct ProfileView: View {
    @EnvironmentObject private var store: DataStore

    @State private var showHistory    = false
    @State private var showFavorite   = false
    @State private var showHelp       = false
    @State private var showSettings   = false
    @State private var showSwitchAccount = false
    @State private var showLogout     = false

    @State private var avatar: Image = Image("icon")
    @State private var showImagePicker = false
    @State private var inputImage: UIImage?
    @State private var name: String = "CREATOR"
    @State private var signature: String = "创想造物，开启一段探索未知的旅程"
    @State private var editingName      = false
    @State private var editingSignature = false
    @State private var tempInput        = ""

    var body: some View {
        ZStack {
            Image("用户页")
                .resizable()
                .scaledToFill()
                .frame(
                    width: UIScreen.main.bounds.width,
                    height: UIScreen.main.bounds.height
                )
                .edgesIgnoringSafeArea(.all)

            VStack(spacing: 0) {
                // 头部信息卡片
                VStack(alignment: .leading, spacing: 0) {
                    HStack(alignment: .top, spacing: 20) {
                        // 头像
                        Button(action: {
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            showImagePicker = true
                        }) {
                            avatar
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                                .frame(width: 100, height: 100)
                                .clipShape(Circle())
                                .overlay(Circle().stroke(Color.white, lineWidth: 4))
                                .shadow(radius: 6)
                        }
                        .buttonStyle(PressableButtonStyle())
                        .sheet(isPresented: $showImagePicker, onDismiss: loadImage) {
                            ProfileImagePicker(image: $inputImage)
                        }

                        // 用户信息
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(alignment: .center, spacing: 8) {
                                Text(name)
                                    .font(.system(size: 28, weight: .bold))
                                    .foregroundColor(.black)
                                Button(action: {
                                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                    tempInput = name
                                    editingName = true
                                }) {
                                    Image(systemName: "square.and.pencil")
                                        .font(.system(size: 16))
                                        .foregroundColor(.black)
                                }
                                .buttonStyle(PressableButtonStyle(scaleAmount: 0.9))
                            }
                            HStack(alignment: .center, spacing: 8) {
                                Text(signature)
                                    .font(.system(size: 16))
                                    .foregroundColor(.black)
                                Button(action: {
                                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                    tempInput = signature
                                    editingSignature = true
                                }) {
                                    Image(systemName: "square.and.pencil")
                                        .font(.system(size: 16))
                                        .foregroundColor(.black)
                                }
                                .buttonStyle(PressableButtonStyle(scaleAmount: 0.9))
                            }
                            .lineLimit(2)
                        }
                        .padding(.top, 20)
                        Spacer()
                    }
                    .padding(.horizontal, 24)
                    .padding(.vertical, 20)
                }
                .padding(.horizontal, 20)
                .padding(.top, 120)

                Spacer()

                // 主菜单列表
                VStack(spacing: 12) {
                    ProfileMenuButton(icon: "clock.arrow.circlepath", title: "历史记录") { showHistory  = true }
                    ProfileMenuButton(icon: "star",                   title: "收藏")     { showFavorite = true }
                    ProfileMenuButton(icon: "questionmark.circle",    title: "用户帮助") { showHelp     = true }
                    ProfileMenuButton(icon: "gearshape",              title: "设置")     { showSettings = true }
                }
                .padding(.horizontal, 20)
                .padding(.top, -170)

                Spacer()
            }
        }
        .alert("编辑姓名", isPresented: $editingName) {
            TextField("姓名", text: $tempInput)
            Button("确定") { name = tempInput }
            Button("取消", role: .cancel) {}
        }
        .alert("编辑签名", isPresented: $editingSignature) {
            TextField("签名", text: $tempInput)
            Button("确定") { signature = tempInput }
            Button("取消", role: .cancel) {}
        }
        .sheet(isPresented: $showHistory)  { HistoryView().environmentObject(store) }
        .sheet(isPresented: $showFavorite) { CollectionView().environmentObject(store) }
        .sheet(isPresented: $showHelp)     { HelpView() }
        .sheet(isPresented: $showSettings) { SettingsView() }
    }
    func loadImage() {
        guard let img = inputImage else { return }
        avatar = Image(uiImage: img)
    }
}

// MARK: - Menu Button

struct ProfileMenuButton: View {
    let icon: String
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: icon)
                    .font(.system(size: 18))
                    .foregroundColor(Color.innoDark)
                    .frame(width: 28)
                Text(title)
                    .font(.system(size: 16))
                    .foregroundColor(.primary)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 13))
                    .foregroundColor(.gray.opacity(0.5))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 16)
            .background(Color.clear)
            .clipShape(RoundedRectangle(cornerRadius: 14))
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Pressable Button Style

struct PressableButtonStyle: ButtonStyle {
    var scaleAmount: CGFloat = 0.95
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? scaleAmount : 1)
            .animation(.spring(response: 0.2), value: configuration.isPressed)
    }
}

// MARK: - Image Picker

struct ProfileImagePicker: UIViewControllerRepresentable {
    @Binding var image: UIImage?
    @Environment(\.dismiss) private var dismiss

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.delegate = context.coordinator
        picker.allowsEditing = true
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: ProfileImagePicker
        init(_ p: ProfileImagePicker) { parent = p }

        func imagePickerController(_ picker: UIImagePickerController,
                                   didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            parent.image = (info[.editedImage] ?? info[.originalImage]) as? UIImage
            parent.dismiss()
        }
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }
    }
}

// MARK: - Help View

struct HelpView: View {
    @Environment(\.dismiss) private var dismiss

    private let faqs: [(q: String, a: String)] = [
        ("如何采集素材？", "进入探索地图，点击场景标记进入场景。点击场景中的发光圆圈即可采集素材，长按可查看素材详情。"),
        ("如何合成物品？", "前往合成台，将背包中的素材拖入素材槽，选择合适的工艺后点击合成按钮，AI 将为你生成专属物品。"),
        ("星标有什么用？", "在收藏页为物品添加星标，可通过星标筛选快速找到你最喜欢的作品。"),
        ("物品图片消失了怎么办？", "物品图片存储在本地，卸载 App 后会丢失。建议在合成后截图保存重要作品。"),
        ("可以重复使用同一种素材吗？", "可以！同一素材可多次放入不同槽位，不同组合会产生不同的合成效果。"),
    ]

    @State private var expandedIndex: Int? = nil

    var body: some View {
        NavigationView {
            ZStack {
                LinearGradient(
                    colors: [Color(hex: "#E8F5E9"), Color(hex: "#F0F8F0")],
                    startPoint: .top, endPoint: .bottom
                )
                .ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        // 顶部图标
                        VStack(spacing: 10) {
                            Image(systemName: "questionmark.bubble.fill")
                                .font(.system(size: 48))
                                .foregroundColor(Color.innoPrimary)
                            Text("常见问题")
                                .font(.system(size: 18, weight: .bold))
                                .foregroundColor(Color.innoDark)
                            Text("遇到问题？这里可能有你需要的答案")
                                .font(.system(size: 13))
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                        }
                        .padding(.top, 20)
                        .padding(.bottom, 8)

                        // FAQ 列表
                        VStack(spacing: 10) {
                            ForEach(faqs.indices, id: \.self) { i in
                                FAQCard(
                                    question: faqs[i].q,
                                    answer: faqs[i].a,
                                    isExpanded: expandedIndex == i
                                ) {
                                    withAnimation(.spring(response: 0.35)) {
                                        expandedIndex = expandedIndex == i ? nil : i
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, 16)

                        // 联系我们
                        VStack(spacing: 10) {
                            Divider().padding(.horizontal, 16)
                            Text("仍有疑问？")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(Color.innoDark)
                            Text("联系开发者：rematter@example.com")
                                .font(.system(size: 13))
                                .foregroundColor(Color.innoPrimary)
                        }
                        .padding(.vertical, 20)
                    }
                    .padding(.bottom, 40)
                }
            }
            .navigationTitle("用户帮助")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("关闭") { dismiss() }
                        .foregroundColor(Color.innoPrimary)
                }
            }
        }
    }
}

struct FAQCard: View {
    let question: String
    let answer: String
    let isExpanded: Bool
    let onTap: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button(action: onTap) {
                HStack {
                    Text(question)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(Color.innoDark)
                        .multilineTextAlignment(.leading)
                    Spacer()
                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(Color.innoPrimary)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
            }

            if isExpanded {
                Text(answer)
                    .font(.system(size: 14))
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 14)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .background(Color.white.opacity(0.7))
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .shadow(color: Color.innoDark.opacity(0.05), radius: 4, y: 2)
    }
}

// MARK: - Settings View

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage("notificationsEnabled") private var notificationsEnabled = true
    @AppStorage("hapticEnabled") private var hapticEnabled = true
    @AppStorage("autoSaveEnabled") private var autoSaveEnabled = true
    @State private var showClearAlert = false

    var body: some View {
        NavigationView {
            ZStack {
                LinearGradient(
                    colors: [Color(hex: "#E8F5E9"), Color(hex: "#F0F8F0")],
                    startPoint: .top, endPoint: .bottom
                )
                .ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 20) {
                        // 通知与交互
                        SettingsSection(title: "通知与交互") {
                            SettingsToggleRow(icon: "bell.fill", iconColor: Color.innoPrimary,
                                             title: "合成完成通知", isOn: $notificationsEnabled)
                            Divider().padding(.leading, 52)
                            SettingsToggleRow(icon: "iphone.radiowaves.left.and.right", iconColor: Color.innoTabBg,
                                             title: "触感反馈", isOn: $hapticEnabled)
                        }

                        // 数据
                        SettingsSection(title: "数据") {
                            SettingsToggleRow(icon: "square.and.arrow.down.fill", iconColor: Color(hex: "#5BA05B"),
                                             title: "自动保存合成结果", isOn: $autoSaveEnabled)
                            Divider().padding(.leading, 52)
                            Button {
                                showClearAlert = true
                            } label: {
                                HStack(spacing: 14) {
                                    Image(systemName: "trash.fill")
                                        .font(.system(size: 16))
                                        .foregroundColor(.white)
                                        .frame(width: 32, height: 32)
                                        .background(Color.red.opacity(0.85))
                                        .clipShape(RoundedRectangle(cornerRadius: 8))
                                    Text("清除本地缓存")
                                        .font(.system(size: 15))
                                        .foregroundColor(.red)
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 12))
                                        .foregroundColor(.gray.opacity(0.4))
                                }
                                .padding(.horizontal, 16)
                                .padding(.vertical, 12)
                            }
                        }

                        // 关于
                        SettingsSection(title: "关于") {
                            SettingsInfoRow(icon: "app.badge.fill", iconColor: Color.innoPrimary,
                                           title: "版本", value: "1.0.0")
                            Divider().padding(.leading, 52)
                            SettingsInfoRow(icon: "doc.text.fill", iconColor: Color(hex: "#7BAE7F"),
                                           title: "用户协议", value: "")
                            Divider().padding(.leading, 52)
                            SettingsInfoRow(icon: "hand.raised.fill", iconColor: Color(hex: "#5BA05B"),
                                           title: "隐私政策", value: "")
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 20)
                    .padding(.bottom, 40)
                }
            }
            .navigationTitle("设置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("关闭") { dismiss() }
                        .foregroundColor(Color.innoPrimary)
                }
            }
            .alert("清除缓存", isPresented: $showClearAlert) {
                Button("确定", role: .destructive) { }
                Button("取消", role: .cancel) { }
            } message: {
                Text("将清除本地临时文件，合成记录不受影响")
            }
        }
    }
}

struct SettingsSection<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title)
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(.secondary)
                .padding(.leading, 6)
                .padding(.bottom, 6)

            VStack(spacing: 0) {
                content
            }
            .background(Color.white.opacity(0.75))
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .shadow(color: Color.innoDark.opacity(0.05), radius: 4, y: 2)
        }
    }
}

struct SettingsToggleRow: View {
    let icon: String
    let iconColor: Color
    let title: String
    @Binding var isOn: Bool

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 15))
                .foregroundColor(.white)
                .frame(width: 32, height: 32)
                .background(iconColor)
                .clipShape(RoundedRectangle(cornerRadius: 8))
            Text(title)
                .font(.system(size: 15))
                .foregroundColor(Color.innoDark)
            Spacer()
            Toggle("", isOn: $isOn)
                .tint(Color.innoPrimary)
                .labelsHidden()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }
}

struct SettingsInfoRow: View {
    let icon: String
    let iconColor: Color
    let title: String
    let value: String

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 15))
                .foregroundColor(.white)
                .frame(width: 32, height: 32)
                .background(iconColor)
                .clipShape(RoundedRectangle(cornerRadius: 8))
            Text(title)
                .font(.system(size: 15))
                .foregroundColor(Color.innoDark)
            Spacer()
            if !value.isEmpty {
                Text(value)
                    .font(.system(size: 14))
                    .foregroundColor(.secondary)
            }
            Image(systemName: "chevron.right")
                .font(.system(size: 12))
                .foregroundColor(.gray.opacity(0.4))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }
}

#Preview {
    ProfileView()
        .environmentObject(DataStore.shared)
}

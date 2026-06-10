import SwiftUI

struct CollectionView: View {
    @EnvironmentObject private var store: DataStore
    @State private var searchText   = ""
    @State private var selectedTab  = 1   // 0=分类 1=全部 2=星标
    @State private var selectedCategory = "乐器"
    @State private var selectedItem: CraftedItem? = nil

    private let knownItems = 12
    private var categories: [String] { store.itemCategories }

    private var filteredItems: [CraftedItem] {
        var base = store.history
        if selectedTab == 2 { base = base.filter { $0.isStarred } }
        if selectedTab == 0 { base = base.filter { $0.category == selectedCategory } }
        if !searchText.isEmpty { base = base.filter { $0.name.contains(searchText) } }
        return base
    }

    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        let screenW = UIScreen.main.bounds.width
        let screenH = UIScreen.main.bounds.height

        ZStack {
            Image("收藏背景")
                .resizable()
                .scaledToFill()
                .frame(width: screenW, height: screenH)
                .clipped()

            Color.white.opacity(0.15)
                .frame(width: screenW, height: screenH)

            VStack(spacing: 0) {                // 顶部栏
                VStack(spacing: 10) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("我的图鉴")
                                .font(.system(size: 20, weight: .bold))
                                .foregroundColor(Color.innoDark)
                            Text("\(store.history.count) / \(knownItems) 件已解锁")
                                .font(.system(size: 12))
                                .foregroundColor(Color.innoTabBg)
                        }
                        Spacer()
                        ZStack {
                            Circle()
                                .stroke(Color.innoPrimary.opacity(0.25), lineWidth: 4)
                            Circle()
                                .trim(from: 0, to: min(CGFloat(store.history.count) / CGFloat(knownItems), 1))
                                .stroke(Color.innoTabBg, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                                .rotationEffect(.degrees(-90))
                            Text("\(store.history.count)")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(Color.innoDark)
                        }
                        .frame(width: 38, height: 38)
                    }
                    .padding(.horizontal, 20)

                    // 搜索栏
                    HStack(spacing: 8) {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 14))
                            .foregroundColor(Color.innoTabBg)
                        TextField("搜索物品…", text: $searchText)
                            .font(.system(size: 14))
                            .autocapitalization(.none)
                        if !searchText.isEmpty {
                            Button { searchText = "" } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundColor(.gray.opacity(0.4))
                                    .font(.system(size: 14))
                            }
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 9)
                    .background(Color.white.opacity(0.8))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .padding(.horizontal, 16)

                    // 分段选择
                    HStack(spacing: 6) {
                        ForEach(["分类", "全部", "星标"].indices, id: \.self) { i in
                            let label = ["分类", "全部", "星标"][i]
                            Button {
                                withAnimation(.easeInOut(duration: 0.2)) { selectedTab = i }
                            } label: {
                                Text(label)
                                    .font(.system(size: 13, weight: selectedTab == i ? .bold : .regular))
                                    .foregroundColor(selectedTab == i ? .white : Color.innoDark)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 7)
                                    .background(selectedTab == i ? Color.innoTabBg : Color.white.opacity(0.5))
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                }
                .padding(.top, 59)
                .padding(.bottom, 10)
                .background(Color.white.opacity(0.6))

                // 内容区
                HStack(spacing: 0) {
                    // 分类侧栏
                    if selectedTab == 0 {
                        ScrollView(showsIndicators: false) {
                            VStack(spacing: 2) {
                                ForEach(categories, id: \.self) { cat in
                                    Button {
                                        withAnimation { selectedCategory = cat }
                                    } label: {
                                        Text(cat)
                                            .font(.system(size: 12, weight: selectedCategory == cat ? .bold : .regular))
                                            .foregroundColor(selectedCategory == cat ? .white : Color.innoDark.opacity(0.8))
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 11)
                                            .background(
                                                selectedCategory == cat
                                                    ? Color.innoTabBg
                                                    : Color.clear
                                            )
                                            .clipShape(RoundedRectangle(cornerRadius: 8))
                                    }
                                }
                            }
                            .padding(.vertical, 8)
                            .padding(.horizontal, 4)
                        }
                        .frame(width: 68)
                        .background(Color.black.opacity(0.08))
                    }

                    // 网格
                    ScrollView(showsIndicators: false) {
                        LazyVGrid(columns: columns, spacing: 12) {
                            ForEach(filteredItems) { item in
                                CollectionItemCard(item: item)
                                    .onTapGesture { selectedItem = item }
                            }
                            ForEach(0..<max(0, knownItems - filteredItems.count), id: \.self) { _ in
                                LockedItemCard()
                            }
                        }
                        .padding(12)
                        .padding(.bottom, 80)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .frame(width: screenW)
        }
        .frame(width: screenW, height: screenH)
        .ignoresSafeArea()
        .sheet(item: $selectedItem) { item in
            ItemDetailSheet(item: item).environmentObject(store)
        }
    }
}

// MARK: - Item Card

struct CollectionItemCard: View {
    let item: CraftedItem
    @EnvironmentObject private var store: DataStore

    var body: some View {
        VStack(spacing: 0) {
            ZStack(alignment: .topTrailing) {
                Group {
                    if let img = item.image {
                        Image(uiImage: img)
                            .resizable()
                            .scaledToFit()
                    } else {
                        Image(systemName: "cube.fill")
                            .font(.system(size: 32))
                            .foregroundColor(Color.innoPrimary.opacity(0.4))
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                }
                .frame(height: 120)
                .frame(maxWidth: .infinity)
                .background(Color(hex: "#EEF7EE"))

                Button {
                    store.toggleStar(id: item.id)
                } label: {
                    Image(systemName: item.isStarred ? "star.fill" : "star")
                        .font(.system(size: 11))
                        .foregroundColor(item.isStarred ? .yellow : .gray.opacity(0.6))
                        .padding(6)
                        .background(Color.white.opacity(0.85))
                        .clipShape(Circle())
                }
                .padding(6)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(item.name)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(Color.innoDark)
                    .lineLimit(1)
                Text(item.technique)
                    .font(.system(size: 10))
                    .foregroundColor(Color.innoTabBg)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(Color.white)
        }
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .shadow(color: Color.black.opacity(0.08), radius: 5, y: 2)
    }
}

// MARK: - Locked Card

struct LockedItemCard: View {
    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                Color(hex: "#EEF7EE")
                Image(systemName: "lock.fill")
                    .font(.system(size: 28))
                    .foregroundColor(Color.innoPrimary.opacity(0.25))
            }
            .frame(height: 120)

            VStack(alignment: .leading, spacing: 2) {
                Text("未解锁")
                    .font(.system(size: 12))
                    .foregroundColor(.gray.opacity(0.5))
                Text("???")
                    .font(.system(size: 10))
                    .foregroundColor(.gray.opacity(0.3))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(Color.white.opacity(0.6))
        }
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .shadow(color: Color.black.opacity(0.04), radius: 4, y: 2)
    }
}

// MARK: - Item Detail Sheet

struct ItemDetailSheet: View {
    let item: CraftedItem
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: DataStore

    var body: some View {
        NavigationView {
            ZStack {
                LinearGradient(
                    colors: [Color(hex: "#E8F5E9"), Color(hex: "#F5FBF5")],
                    startPoint: .top, endPoint: .bottom
                )
                .ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 20) {
                        // 图片
                        Group {
                            if let img = item.image {
                                Image(uiImage: img)
                                    .resizable()
                                    .scaledToFit()
                                    .frame(maxHeight: 260)
                            } else {
                                Image(systemName: "cube.fill")
                                    .font(.system(size: 60))
                                    .foregroundColor(Color.innoPrimary.opacity(0.25))
                                    .frame(height: 180)
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .background(Color.white.opacity(0.8))
                        .clipShape(RoundedRectangle(cornerRadius: 20))
                        .shadow(color: Color.black.opacity(0.06), radius: 10, y: 4)
                        .padding(.horizontal, 20)

                        // 名称 + 星标
                        HStack {
                            Text(item.name)
                                .font(.system(size: 22, weight: .bold))
                                .foregroundColor(Color.innoDark)
                            Spacer()
                            Button {
                                store.toggleStar(id: item.id)
                            } label: {
                                Image(systemName: item.isStarred ? "star.fill" : "star")
                                    .font(.system(size: 20))
                                    .foregroundColor(item.isStarred ? .yellow : Color.innoPrimary.opacity(0.4))
                            }
                        }
                        .padding(.horizontal, 24)

                        // 素材标签
                        VStack(alignment: .leading, spacing: 8) {
                            Text("使用素材")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(.secondary)
                                .padding(.horizontal, 24)
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(item.materials, id: \.self) { m in
                                        Label(m, systemImage: "leaf.fill")
                                            .font(.system(size: 12))
                                            .foregroundColor(Color.innoDark)
                                            .padding(.horizontal, 10)
                                            .padding(.vertical, 5)
                                            .background(Color.innoPrimary.opacity(0.12))
                                            .clipShape(Capsule())
                                    }
                                }
                                .padding(.horizontal, 24)
                            }
                        }

                        // 详情
                        VStack(spacing: 0) {
                            DetailRow(icon: "hammer.fill",  label: "工艺",    value: item.technique)
                            Divider().padding(.leading, 48)
                            DetailRow(icon: "tag.fill",     label: "分类",    value: item.category)
                            Divider().padding(.leading, 48)
                            DetailRow(icon: "calendar",     label: "合成时间",
                                      value: item.createdAt.formatted(date: .abbreviated, time: .shortened))
                        }
                        .background(Color.white.opacity(0.8))
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                        .padding(.horizontal, 20)
                    }
                    .padding(.top, 20)
                    .padding(.bottom, 40)
                }
            }
            .navigationTitle("物品详情")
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

struct DetailRow: View {
    let icon: String
    let label: String
    let value: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 12))
                .foregroundColor(.white)
                .frame(width: 26, height: 26)
                .background(Color.innoPrimary)
                .clipShape(RoundedRectangle(cornerRadius: 7))
            Text(label)
                .font(.system(size: 14))
                .foregroundColor(.secondary)
            Spacer()
            Text(value)
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(Color.innoDark)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }
}

#Preview {
    CollectionView()
        .environmentObject(DataStore.shared)
}

import SwiftUI

struct ContentView: View {
    @StateObject private var store = DataStore.shared
    @State private var showSplash = true
    @State private var selectedTab = 0

    var body: some View {
        ZStack {
            if showSplash {
                SplashView {
                    withAnimation(.easeInOut(duration: 0.4)) {
                        showSplash = false
                    }
                }
            } else {
                MainTabView(selectedTab: $selectedTab)
            }
        }
        .environmentObject(store)
    }
}

// MARK: - Main Tab View

struct MainTabView: View {
    @Binding var selectedTab: Int

    var body: some View {
        ZStack(alignment: .bottom) {
            TabView(selection: $selectedTab) {
                WorldMapView()
                    .tag(0)
                ForgeView()
                    .tag(1)
                CollectionView()
                    .tag(2)
                ProfileView()
                    .tag(3)
            }
            .ignoresSafeArea()
            .tabViewStyle(.page(indexDisplayMode: .never))

            CustomTabBar(selectedTab: $selectedTab)
        }
        .ignoresSafeArea(edges: .bottom)
    }
}

// MARK: - Custom Tab Bar

struct CustomTabBar: View {
    @Binding var selectedTab: Int

    private let items: [(icon: String, label: String)] = [
        ("map.fill",       "探索"),
        ("cube.box.fill",  "合成台"),
        ("star.fill",      "收藏"),
        ("person.fill",    "我的"),
    ]

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                Button {
                    selectedTab = index
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: item.icon)
                            .font(.system(size: 22, weight: selectedTab == index ? .bold : .regular))
                        Text(item.label)
                            .font(.system(size: 10, weight: .medium))
                    }
                    .foregroundColor(selectedTab == index ? .white : .white.opacity(0.55))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                }
            }
        }
        .background(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(Color.innoTabBg)
                .shadow(color: .black.opacity(0.25), radius: 12, y: -4)
        )
        .padding(.horizontal, 16)
        .padding(.bottom, 8)
    }
}

#Preview {
    ContentView()
}

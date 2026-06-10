import SwiftUI

struct HistoryView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: DataStore
    @State private var filterDate: FilterPeriod = .all
    @State private var selectedItem: CraftedItem? = nil

    enum FilterPeriod: String, CaseIterable {
        case all    = "全部"
        case today  = "今天"
        case week   = "本周"
        case month  = "本月"
    }

    private var filtered: [CraftedItem] {
        let now = Date()
        switch filterDate {
        case .all:   return store.history
        case .today:
            return store.history.filter { Calendar.current.isDateInToday($0.createdAt) }
        case .week:
            return store.history.filter {
                guard let weekAgo = Calendar.current.date(byAdding: .weekOfYear, value: -1, to: now) else { return false }
                return $0.createdAt >= weekAgo
            }
        case .month:
            return store.history.filter {
                guard let monthAgo = Calendar.current.date(byAdding: .month, value: -1, to: now) else { return false }
                return $0.createdAt >= monthAgo
            }
        }
    }

    private var grouped: [(String, [CraftedItem])] {
        let calendar = Calendar.current
        var dict: [String: [CraftedItem]] = [:]
        for item in filtered {
            let key: String
            if calendar.isDateInToday(item.createdAt) {
                key = "今天"
            } else {
                let formatter = DateFormatter()
                formatter.dateFormat = "M月d号"
                key = formatter.string(from: item.createdAt)
            }
            dict[key, default: []].append(item)
        }
        return dict.sorted { $0.key > $1.key }
    }

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(hex: "#D4EDDA"), Color(hex: "#F0FAF0")],
                startPoint: .top, endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                // 顶部栏
                HStack {
                    Button { dismiss() } label: {
                        Image(systemName: "arrow.left")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundColor(Color.innoDark)
                    }

                    Text("历史记录")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(Color.innoDark)
                        .frame(maxWidth: .infinity)

                    // 时间筛选
                    Menu {
                        ForEach(FilterPeriod.allCases, id: \.self) { period in
                            Button(period.rawValue) {
                                filterDate = period
                            }
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Text("选择时间")
                                .font(.system(size: 13))
                            Image(systemName: "chevron.down")
                                .font(.system(size: 11))
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(Color.white.opacity(0.7))
                        .clipShape(Capsule())
                        .foregroundColor(Color.innoDark)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 16)

                if filtered.isEmpty {
                    Spacer()
                    VStack(spacing: 16) {
                        Image(systemName: "clock.arrow.circlepath")
                            .font(.system(size: 56))
                            .foregroundColor(.gray.opacity(0.3))
                        Text("暂无合成记录")
                            .font(.title3)
                            .foregroundColor(.gray)
                    }
                    Spacer()
                } else {
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 20, pinnedViews: .sectionHeaders) {
                            ForEach(grouped, id: \.0) { (dateStr, items) in
                                Section {
                                    HistoryGroupGrid(items: items, onTap: { selectedItem = $0 }, onDelete: { store.deleteItem(id: $0.id) })
                                } header: {
                                    Text(dateStr)
                                        .font(.system(size: 17, weight: .semibold))
                                        .foregroundColor(Color.innoDark)
                                        .padding(.horizontal, 20)
                                        .padding(.vertical, 6)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .background(Color(hex: "#D4EDDA").opacity(0.95))
                                }
                            }
                        }
                        .padding(.bottom, 80)
                    }
                }
            }
        }
        .sheet(item: $selectedItem) { item in
            ItemDetailSheet(item: item)
        }
    }
}

// MARK: - History Group Grid

struct HistoryGroupGrid: View {
    let items: [CraftedItem]
    let onTap: (CraftedItem) -> Void
    let onDelete: (CraftedItem) -> Void

    let columns = [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())]

    var body: some View {
        LazyVGrid(columns: columns, spacing: 12) {
            ForEach(items) { item in
                HistoryItemCard(item: item)
                    .onTapGesture { onTap(item) }
                    .contextMenu {
                        Button(role: .destructive) {
                            onDelete(item)
                        } label: {
                            Label("删除", systemImage: "trash")
                        }
                    }
            }
        }
        .padding(.horizontal, 16)
    }
}

// MARK: - History Item Card

struct HistoryItemCard: View {
    let item: CraftedItem

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 14)
                .fill(Color.white)
                .shadow(color: .black.opacity(0.06), radius: 4)

            if let img = item.image {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFill()
                    .clipShape(RoundedRectangle(cornerRadius: 14))
            } else {
                Image(systemName: "cube.fill")
                    .font(.system(size: 32))
                    .foregroundColor(Color.innoPrimary.opacity(0.4))
            }
        }
        .frame(height: 100)
    }
}

#Preview {
    HistoryView()
        .environmentObject(DataStore.shared)
}

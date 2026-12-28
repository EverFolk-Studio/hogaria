import SwiftUI

enum AnalyticsScopeFilter: String, CaseIterable, Sendable {
    case all = "Todos"
    case common = "Comunes"
    case personal = "Personales"
}

struct MerchantBreakdown: Identifiable, Sendable {
    let id: String
    let name: String
    let brand: SupermarketBrand?
    let total: Double
    let count: Int
}

struct CategoryBreakdown: Identifiable, Sendable {
    var id: String { category }
    let category: String
    let total: Double
    let merchants: [MerchantBreakdown]
}

enum AnalyticsBuilder {
    static func build(
        fixed: [FixedExpense],
        expenses: [VariableExpense],
        scopeFilter: AnalyticsScopeFilter
    ) -> [CategoryBreakdown] {
        let filteredFixed = fixed.filter { item in
            switch scopeFilter {
            case .all: return true
            case .common: return item.isShared
            case .personal: return !item.isShared
            }
        }
        let filteredExpenses = expenses.filter { item in
            switch scopeFilter {
            case .all: return true
            case .common: return item.isShared
            case .personal: return !item.isShared
            }
        }

        struct MerchantAcc {
            let name: String
            let brand: SupermarketBrand?
            var total: Double
            var count: Int
        }

        var categoryMap: [String: (total: Double, merchants: [String: MerchantAcc])] = [:]

        func appendEntry(category: String, rawKey: String?, fallbackName: String, amount: Double) {
            let brand = SupermarketCatalog.brand(for: rawKey ?? fallbackName)
            let displayName = brand?.name ?? fallbackName.trimmingCharacters(in: .whitespacesAndNewlines)
            let key = brand?.id ?? displayName.lowercased()

            var catEntry = categoryMap[category] ?? (total: 0, merchants: [:])
            catEntry.total += amount
            var mAcc = catEntry.merchants[key] ?? MerchantAcc(name: displayName, brand: brand, total: 0, count: 0)
            mAcc.total += amount
            mAcc.count += 1
            catEntry.merchants[key] = mAcc
            categoryMap[category] = catEntry
        }

        for item in filteredFixed {
            appendEntry(category: item.category, rawKey: item.bank, fallbackName: item.name, amount: item.monthlyEquivalent)
        }
        for item in filteredExpenses {
            appendEntry(category: item.category, rawKey: item.merchant, fallbackName: item.title, amount: item.amount)
        }

        return categoryMap.map { category, entry in
            let merchants = entry.merchants.map { key, acc in
                MerchantBreakdown(id: key, name: acc.name, brand: acc.brand, total: acc.total, count: acc.count)
            }
            .sorted { $0.total > $1.total }

            return CategoryBreakdown(category: category, total: entry.total, merchants: merchants)
        }
        .sorted { $0.total > $1.total }
    }
}

struct CategoriesAnalyticsView: View {
    @Environment(HouseStore.self) private var store
    @State private var scopeFilter: AnalyticsScopeFilter = .all
    @State private var expandedCategories: Set<String> = ["restaurantes", "supermercado", "suministros", "telecom", "suscripciones", "hipoteca", "prestamo"]

    private var breakdowns: [CategoryBreakdown] {
        AnalyticsBuilder.build(fixed: store.fixedExpenses, expenses: store.expenses, scopeFilter: scopeFilter)
    }

    private var previousBreakdowns: [CategoryBreakdown] {
        AnalyticsBuilder.build(fixed: store.fixedExpenses, expenses: store.previousMonthExpenses, scopeFilter: scopeFilter)
    }

    private var grandTotal: Double {
        breakdowns.reduce(0) { $0 + $1.total }
    }

    private var previousGrandTotal: Double {
        previousBreakdowns.reduce(0) { $0 + $1.total }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    Picker("Filtrar", selection: $scopeFilter) {
                        ForEach(AnalyticsScopeFilter.allCases, id: \.self) { filter in
                            Text(filter.rawValue).tag(filter)
                        }
                    }
                    .pickerStyle(.segmented)

                    // Summary Card
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Gasto total (\(scopeFilter.rawValue.lowercased()))")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.white.opacity(0.85))
                            Spacer()
                            if !store.previousMonthExpenses.isEmpty,
                               let delta = HouseStore.percentDelta(current: grandTotal, previous: previousGrandTotal) {
                                Text(delta >= 0 ? "+\(delta)% vs mes ant." : "\(delta)% vs mes ant.")
                                    .font(.caption2.weight(.semibold))
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(.white.opacity(0.2), in: Capsule())
                            }
                            Text(store.selectedMonth)
                                .font(.caption.weight(.semibold))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(.white.opacity(0.2), in: Capsule())
                        }
                        Text(AppFormatters.formatEUR(grandTotal))
                            .font(.system(.largeTitle, design: .rounded, weight: .bold))
                            .monospacedDigit()

                        if !breakdowns.isEmpty && grandTotal > 0 {
                            GeometryReader { geo in
                                HStack(spacing: 2) {
                                    ForEach(breakdowns.prefix(6)) { cat in
                                        let ratio = max(0.04, cat.total / grandTotal)
                                        RoundedRectangle(cornerRadius: 4)
                                            .fill(categoryColor(cat.category).opacity(0.95))
                                            .frame(width: max(6, (geo.size.width - CGFloat(min(breakdowns.count, 6) * 2)) * ratio))
                                    }
                                }
                            }
                            .frame(height: 10)
                            .padding(.top, 2)
                        }
                    }
                    .foregroundStyle(.white)
                    .padding(18)
                    .background(AppTheme.heroGradient(for: store.selectedScope), in: RoundedRectangle(cornerRadius: 22))

                    if breakdowns.isEmpty {
                        ContentUnavailableView(
                            "Sin gastos en \(store.selectedMonth)",
                            systemImage: "chart.pie",
                            description: Text("Añade fijos o compras para ver el desglose por categorías.")
                        )
                        .padding(.top, 20)
                    } else {
                        ForEach(breakdowns) { cat in
                            let prevCatTotal = store.previousMonthExpenses.isEmpty
                                ? nil
                                : previousBreakdowns.first(where: { $0.category == cat.category })?.total
                            CategoryBreakdownCard(
                                category: cat,
                                grandTotal: grandTotal,
                                previousTotal: prevCatTotal,
                                color: categoryColor(cat.category),
                                icon: categoryIcon(cat.category),
                                isExpanded: Binding(
                                    get: { expandedCategories.contains(cat.category) },
                                    set: { open in
                                        if open {
                                            expandedCategories.insert(cat.category)
                                        } else {
                                            expandedCategories.remove(cat.category)
                                        }
                                    }
                                )
                            )
                        }
                    }
                }
                .padding()
            }
            .background(AppTheme.softBackground)
            .navigationTitle("Análisis")
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button {
                        Task { await store.shiftMonth(by: -1) }
                    } label: {
                        Image(systemName: "chevron.left")
                    }
                    Text(store.selectedMonth)
                        .font(.caption.weight(.semibold))
                        .monospacedDigit()
                    Button {
                        Task { await store.shiftMonth(by: 1) }
                    } label: {
                        Image(systemName: "chevron.right")
                    }
                }
            }
            .refreshable {
                await store.refreshAll()
            }
        }
    }

    private func categoryColor(_ category: String) -> Color {
        switch category {
        case "hipoteca": return .cyan
        case "prestamo": return .indigo
        case "suministros": return .yellow
        case "telecom": return .cyan
        case "suscripciones": return .purple
        case "supermercado": return .green
        case "restaurantes": return .orange
        case "hogar": return .teal
        case "transporte": return .mint
        case "salud": return .pink
        case "seguros": return .blue
        default: return .gray
        }
    }

    private func categoryIcon(_ category: String) -> String {
        switch category {
        case "hipoteca": return "house.fill"
        case "prestamo": return "banknote.fill"
        case "suministros": return "bolt.fill"
        case "telecom": return "antenna.radiowaves.left.and.right"
        case "suscripciones": return "play.tv.fill"
        case "supermercado": return "cart.fill"
        case "restaurantes": return "fork.knife"
        case "hogar": return "sofa.fill"
        case "transporte": return "car.fill"
        case "salud": return "cross.case.fill"
        case "seguros": return "shield.fill"
        default: return "tag.fill"
        }
    }
}

private struct CategoryBreakdownCard: View {
    let category: CategoryBreakdown
    let grandTotal: Double
    let previousTotal: Double?
    let color: Color
    let icon: String
    @Binding var isExpanded: Bool

    private var percentage: Int {
        guard grandTotal > 0 else { return 0 }
        return Int((category.total / grandTotal * 100).rounded())
    }

    private var monthDelta: Int? {
        guard let previousTotal else { return nil }
        return HouseStore.percentDelta(current: category.total, previous: previousTotal)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            DisclosureGroup(isExpanded: $isExpanded) {
                VStack(spacing: 10) {
                    Divider().padding(.top, 4)
                    ForEach(category.merchants) { item in
                        HStack(spacing: 10) {
                            if let brand = item.brand {
                                SupermarketLogoView(brand: brand, size: 34)
                            } else {
                                Circle()
                                    .fill(color.opacity(0.16))
                                    .frame(width: 34, height: 34)
                                    .overlay(
                                        Image(systemName: icon)
                                            .font(.caption.weight(.semibold))
                                            .foregroundStyle(color)
                                    )
                            }

                            VStack(alignment: .leading, spacing: 3) {
                                HStack {
                                    Text(item.name)
                                        .font(.subheadline.weight(.semibold))
                                    Spacer()
                                    Text(AppFormatters.formatEUR(item.total))
                                        .font(.subheadline.weight(.bold))
                                        .monospacedDigit()
                                }
                                HStack(spacing: 8) {
                                    ProgressView(value: category.total > 0 ? item.total / category.total : 0)
                                        .tint(color)
                                    Text(item.count == 1 ? "1 gasto" : "\(item.count) gastos")
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                }
                .padding(.top, 4)
            } label: {
                HStack(spacing: 10) {
                    Circle()
                        .fill(color.opacity(0.16))
                        .frame(width: 34, height: 34)
                        .overlay(
                            Image(systemName: icon)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(color)
                        )
                    VStack(alignment: .leading, spacing: 2) {
                        Text(AppFormatters.categoryLabel(category.category))
                            .font(.headline)
                            .foregroundStyle(.primary)
                        HStack(spacing: 6) {
                            Text("\(percentage)% del gasto · \(category.merchants.count) \(category.merchants.count == 1 ? "sitio" : "sitios")")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            if let delta = monthDelta {
                                Text(delta >= 0 ? "+\(delta)%" : "\(delta)%")
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(delta > 0 ? .orange : .green)
                            }
                        }
                    }
                    Spacer()
                    Text(AppFormatters.formatEUR(category.total))
                        .font(.subheadline.weight(.bold))
                        .monospacedDigit()
                        .foregroundStyle(.primary)
                }
            }
            .tint(.secondary)
        }
        .padding(16)
        .background(AppTheme.softCard, in: RoundedRectangle(cornerRadius: 20))
        .shadow(color: .black.opacity(0.04), radius: 10, y: 4)
    }
}

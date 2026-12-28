import SwiftUI

private enum ExpenseScopeFilter: String, CaseIterable {
    case all = "Todos"
    case common = "Comunes"
    case personal = "Personales"
}

struct FixedLoansView: View {
    @Environment(HouseStore.self) private var store
    @State private var showingAdd = false
    @State private var editingExpense: FixedExpense?
    @State private var feedbackCount = 0
    @State private var selectedFilter: ExpenseScopeFilter = .all
    @State private var searchText = ""

    private var commonMonthlyTotal: Double {
        store.fixedExpenses.filter(\.isShared).reduce(0) { $0 + $1.monthlyEquivalent }
    }

    private var personalMonthlyTotal: Double {
        store.fixedExpenses.filter { !$0.isShared }.reduce(0) { $0 + $1.monthlyEquivalent }
    }

    private var filteredFixed: [FixedExpense] {
        let base: [FixedExpense]
        switch selectedFilter {
        case .all: base = store.fixedExpenses
        case .common: base = store.fixedExpenses.filter(\.isShared)
        case .personal: base = store.fixedExpenses.filter { !$0.isShared }
        }
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return base }
        return base.filter { item in
            item.name.localizedStandardContains(q) ||
            (item.bank?.localizedStandardContains(q) ?? false) ||
            AppFormatters.categoryLabel(item.category).localizedStandardContains(q) ||
            (item.notes?.localizedStandardContains(q) ?? false)
        }
    }

    private var loans: [FixedExpense] {
        filteredFixed.filter(\.isLoan)
    }

    private var bills: [FixedExpense] {
        filteredFixed.filter { !$0.isLoan }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Picker("Filtrar", selection: $selectedFilter) {
                        ForEach(ExpenseScopeFilter.allCases, id: \.self) { filter in
                            Text(filter.rawValue).tag(filter)
                        }
                    }
                    .pickerStyle(.segmented)

                    HStack(spacing: 12) {
                        ScopeSummaryPill(title: "Comunes / mes", value: commonMonthlyTotal, tint: .blue)
                        ScopeSummaryPill(title: "Personales / mes", value: personalMonthlyTotal, tint: .orange)
                    }
                }

                Section("Préstamos e Hipoteca") {
                    if loans.isEmpty {
                        Text("No hay préstamos registrados.")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(loans) { loan in
                            Button {
                                editingExpense = loan
                            } label: {
                                HStack(alignment: .center, spacing: 6) {
                                    if let brand = SupermarketCatalog.brand(for: loan.bank ?? loan.name) {
                                        SupermarketLogoView(brand: brand, size: 36)
                                    }
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(loan.name).font(.headline)
                                        ExpenseTypeBadge(isShared: loan.isShared)
                                        if let notes = loan.notes, !notes.isEmpty {
                                            Label(notes, systemImage: "note.text")
                                                .font(.caption2)
                                                .foregroundStyle(.secondary)
                                                .lineLimit(2)
                                        }
                                    }
                                    Spacer()
                                    Text(AppFormatters.formatEUR(loan.amount) + "/mes")
                                        .font(.subheadline.weight(.semibold))
                                        .monospacedDigit()
                                }
                                .padding(.vertical, 4)
                            }
                            .buttonStyle(.plain)
                            .swipeActions {
                                Button(role: .destructive) {
                                    Task { await store.deleteFixedExpense(id: loan.id) }
                                } label: {
                                    Label("Eliminar", systemImage: "trash")
                                }
                                Button {
                                    editingExpense = loan
                                } label: {
                                    Label("Editar", systemImage: "pencil")
                                }
                                .tint(.blue)
                            }
                        }
                    }
                }

                Section("Suministros y Recibos") {
                    if bills.isEmpty {
                        Text("No hay recibos fijos.")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(bills) { bill in
                            Button {
                                editingExpense = bill
                            } label: {
                                HStack(alignment: .center, spacing: 6) {
                                    if let brand = SupermarketCatalog.brand(for: bill.bank ?? bill.name) {
                                        SupermarketLogoView(brand: brand, size: 36)
                                    }
                                    VStack(alignment: .leading, spacing: 2) {
                                        HStack(spacing: 6) {
                                            Text(bill.name).font(.body.weight(.medium))
                                            ExpenseTypeBadge(isShared: bill.isShared)
                                        }
                                        Text(billScheduleSubtitle(bill))
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                        if let notes = bill.notes, !notes.isEmpty {
                                            Label(notes, systemImage: "note.text")
                                                .font(.caption2)
                                                .foregroundStyle(.secondary)
                                                .lineLimit(2)
                                        }
                                    }
                                    Spacer()
                                    Text(AppFormatters.formatEUR(bill.amount))
                                        .font(.subheadline.weight(.semibold))
                                        .monospacedDigit()
                                }
                            }
                            .buttonStyle(.plain)
                            .swipeActions {
                                Button(role: .destructive) {
                                    Task { await store.deleteFixedExpense(id: bill.id) }
                                } label: {
                                    Label("Eliminar", systemImage: "trash")
                                }
                                Button {
                                    editingExpense = bill
                                } label: {
                                    Label("Editar", systemImage: "pencil")
                                }
                                .tint(.blue)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Fijos y Préstamos")
            .searchable(text: $searchText, prompt: "Buscar por nombre, banco o nota")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingAdd = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showingAdd) {
                FixedExpenseFormSheet(editing: nil, onSaved: { feedbackCount += 1 })
            }
            .sheet(item: $editingExpense) { item in
                FixedExpenseFormSheet(editing: item, onSaved: { feedbackCount += 1 })
            }
            .sensoryFeedback(.success, trigger: feedbackCount)
            .refreshable {
                await store.refreshAll()
            }
        }
    }

    private func billScheduleSubtitle(_ bill: FixedExpense) -> String {
        let freq = AppFormatters.frequencyLabel(bill.frequency)
        if bill.frequency != "monthly", let month = bill.billingMonth, (1...12).contains(month) {
            let monthNames = ["Ene", "Feb", "Mar", "Abr", "May", "Jun", "Jul", "Ago", "Sep", "Oct", "Nov", "Dic"]
            return "Indefinido · \(freq) · \(bill.billingDay) \(monthNames[month - 1])"
        }
        return "Indefinido · \(freq) · Día \(bill.billingDay)"
    }
}

private struct ScopeSummaryPill: View {
    let title: String
    let value: Double
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption2.weight(.medium))
                .foregroundStyle(.secondary)
            Text(AppFormatters.formatEUR(value))
                .font(.subheadline.weight(.bold))
                .monospacedDigit()
                .foregroundStyle(tint)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(tint.opacity(0.10), in: RoundedRectangle(cornerRadius: 12))
    }
}

private struct FixedExpenseFormSheet: View {
    @Environment(HouseStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let editing: FixedExpense?
    let onSaved: () -> Void

    @State private var name: String
    @State private var amountText: String
    @State private var category: String
    @State private var billingDay: Int
    @State private var billingMonth: Int
    @State private var frequency: String
    @State private var isShared: Bool
    @State private var isLoan: Bool
    @State private var endDate: Date
    @State private var totalAmountText: String
    @State private var isSaving = false
    @State private var bank: String?
    @State private var notes: String

    private let categories = ["hipoteca", "prestamo", "suministros", "telecom", "seguros", "suscripciones", "otros"]
    private static let monthNames = [
        "Enero", "Febrero", "Marzo", "Abril", "Mayo", "Junio",
        "Julio", "Agosto", "Septiembre", "Octubre", "Noviembre", "Diciembre"
    ]

    init(editing: FixedExpense?, onSaved: @escaping () -> Void) {
        self.editing = editing
        self.onSaved = onSaved
        _name = State(initialValue: editing?.name ?? "")
        _amountText = State(initialValue: editing.map { String(format: "%.2f", $0.amount) } ?? "")
        _category = State(initialValue: editing?.category ?? "suministros")
        _billingDay = State(initialValue: editing?.billingDay ?? 5)
        _billingMonth = State(initialValue: editing?.billingMonth ?? Calendar.current.component(.month, from: Date()))
        _frequency = State(initialValue: editing?.frequency ?? "monthly")
        _isShared = State(initialValue: editing?.isShared ?? true)
        _isLoan = State(initialValue: editing?.isLoan ?? false)
        _bank = State(initialValue: editing?.bank)
        _notes = State(initialValue: editing?.notes ?? "")
        let parsedEnd: Date? = editing?.endDate.flatMap { iso in
            let f = DateFormatter()
            f.dateFormat = "yyyy-MM-dd"
            return f.date(from: iso)
        }
        _endDate = State(initialValue: parsedEnd ?? (Calendar.current.date(byAdding: .year, value: 3, to: Date()) ?? Date()))
        _totalAmountText = State(initialValue: editing?.totalAmount.map { String(format: "%.2f", $0) } ?? "")
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Datos principales") {
                    TextField("Nombre (ej. Hipoteca, Luz)", text: $name)
                    TextField("Cuota / Importe (€)", text: $amountText)
                        .keyboardType(.decimalPad)
                    Picker("Tipo de gasto", selection: $isShared) {
                        Text("Común").tag(true)
                        Text("Personal").tag(false)
                    }
                    .pickerStyle(.segmented)
                    Picker("Categoría", selection: $category) {
                        ForEach(categories, id: \.self) { cat in
                            Text(AppFormatters.categoryLabel(cat)).tag(cat)
                        }
                    }
                    .onChange(of: category) { oldCat, newCat in
                        // If bank no longer belongs to the new category's brands, reset it
                        if newCat == "suscripciones" {
                            let subs = SupermarketCatalog.brands(for: "suscripciones").map { $0.id }
                            if !subs.contains(bank ?? "") {
                                bank = nil
                            }
                        } else if newCat == "hipoteca" || newCat == "prestamo" {
                            let banks = SupermarketCatalog.bankBrands.map { $0.id }
                            if !banks.contains(bank ?? "") {
                                bank = nil
                            }
                        } else if newCat == "suministros" {
                            let utils = SupermarketCatalog.utilityBrands.map { $0.id }
                            if !utils.contains(bank ?? "") {
                                bank = nil
                            }
                        } else if newCat == "telecom" {
                            let telcos = SupermarketCatalog.telecomBrands.map { $0.id }
                            if !telcos.contains(bank ?? "") {
                                bank = nil
                            }
                        }
                    }
                    Picker("Frecuencia", selection: $frequency) {
                        Text("Mensual").tag("monthly")
                        Text("Bimestral").tag("bimonthly")
                        Text("Trimestral").tag("quarterly")
                        Text("Semestral").tag("semiannual")
                        Text("Anual").tag("annual")
                    }
                    Stepper("Día de cobro: \(billingDay)", value: $billingDay, in: 1...31)
                    if frequency != "monthly" {
                        Picker(frequency == "annual" ? "Mes de cobro" : "Mes de referencia", selection: $billingMonth) {
                            ForEach(1...12, id: \.self) { month in
                                Text(Self.monthNames[month - 1]).tag(month)
                            }
                        }
                    }
                }

                Section("Duración de la cuota") {
                    Picker("Duración", selection: $isLoan) {
                        Text("Indefinido").tag(false)
                        Text("Con fecha fin").tag(true)
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: isLoan) { _, newVal in
                        if newVal && category == "suministros" {
                            category = "prestamo"
                        }
                    }

                    if isLoan {
                        DatePicker("Fecha fin", selection: $endDate, displayedComponents: .date)
                        TextField("Importe inicial (opcional €)", text: $totalAmountText)
                            .keyboardType(.decimalPad)
                    } else {
                        Text("Se cobrará de forma indefinida (luz, agua, internet, etc.).")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Section("Notas") {
                    TextField("Añadir nota (opcional)", text: $notes, axis: .vertical)
                        .lineLimit(2...4)
                }

                if isLoan || category == "hipoteca" || category == "prestamo" || category == "suministros" || category == "telecom" || category == "suscripciones" {
                    let sectionTitle: String = switch category {
                    case "suscripciones": "Suscripción"
                    case "suministros": "Compañía / Suministro"
                    case "telecom": "Operador / Compañía"
                    default: "Banco / Entidad"
                    }
                    let availableBrands: [SupermarketBrand] = switch category {
                    case "suscripciones": SupermarketCatalog.subscriptionBrands
                    case "suministros": SupermarketCatalog.utilityBrands
                    case "telecom": SupermarketCatalog.telecomBrands
                    default: SupermarketCatalog.bankBrands
                    }

                    Section(sectionTitle) {
                        BrandPickerStrip(
                            brands: availableBrands,
                            selectedBrandId: $bank,
                            onSelectBrand: { brand in
                                if name.trimmingCharacters(in: .whitespaces).isEmpty ||
                                    availableBrands.contains(where: { name.localizedStandardContains($0.name) }) {
                                    if category == "hipoteca" {
                                        name = "Hipoteca \(brand.name)"
                                    } else {
                                        name = brand.name
                                    }
                                }
                            },
                            onClearBrand: {
                                if availableBrands.contains(where: { name.localizedStandardContains($0.name) }) {
                                    name = ""
                                }
                            }
                        )
                    }
                }
            }
            .navigationTitle(editing != nil ? "Editar gasto fijo" : "Nuevo gasto fijo")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") {
                        Task { await save() }
                    }
                    .disabled(isSaving || name.trimmingCharacters(in: .whitespaces).isEmpty || (Double(amountText.replacingOccurrences(of: ",", with: ".")) ?? 0) <= 0)
                }
            }
        }
    }

    private func save() async {
        guard let amount = Double(amountText.replacingOccurrences(of: ",", with: ".")), amount > 0,
              let listId = store.activeList?.id else { return }
        isSaving = true
        defer { isSaving = false }

        let totalAmount = Double(totalAmountText.replacingOccurrences(of: ",", with: "."))
        let trimmedNotes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        let payload = CreateFixedExpensePayload(
            listId: listId,
            name: name.trimmingCharacters(in: .whitespaces),
            category: category,
            amount: amount,
            billingDay: billingDay,
            billingMonth: frequency == "monthly" ? nil : billingMonth,
            frequency: frequency,
            memberId: editing?.memberId,
            isShared: isShared,
            isLoan: isLoan,
            startDate: isLoan ? (editing?.startDate ?? AppFormatters.isoDateString(from: Date())) : nil,
            endDate: isLoan ? AppFormatters.isoDateString(from: endDate) : nil,
            totalAmount: isLoan ? totalAmount : nil,
            bank: bank,
            notes: trimmedNotes.isEmpty ? nil : trimmedNotes
        )

        let success: Bool
        if let editing {
            success = await store.updateFixedExpense(id: editing.id, payload: payload)
        } else {
            success = await store.addFixedExpense(payload)
        }
        if success {
            onSaved()
            dismiss()
        }
    }
}

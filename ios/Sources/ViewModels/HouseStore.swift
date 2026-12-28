import CloudKit
import Foundation
import Observation

@MainActor
@Observable
final class HouseStore {
    var serverURL: String {
        didSet { UserDefaults.standard.set(serverURL, forKey: "hogaria_server_url") }
    }
    var authToken: String {
        didSet { KeychainHelper.saveToken(authToken) }
    }

    var currentUser: UserProfile? = nil
    var lists: [ExpenseList] = []
    var invitations: [PendingInvitation] = []
    var selectedListId: Int?
    var selectedMonth: String = AppFormatters.currentMonthString()

    var summary: MonthlySummary?
    var fixedExpenses: [FixedExpense] = []
    var expenses: [VariableExpense] = []
    var previousMonthExpenses: [VariableExpense] = []
    var incomes: [Income] = []
    var isLoading = false
    var errorMessage: String?

    var iCloudStatus: String = "Local"
    var isSyncingCloud = false
    var sharedBundles: [SharedListBundle] = []
    var shareSheetItem: ShareSheetItem?
    var shareErrorMessage: String?

    var isCloudSyncEnabled: Bool {
        didSet { UserDefaults.standard.set(isCloudSyncEnabled, forKey: "hogaria_icloud_enabled") }
    }

    private var vault = LocalHogariaData.initial()

    var activeList: ExpenseList? {
        lists.first(where: { $0.id == selectedListId }) ?? lists.first
    }

    var selectedScope: AppScope {
        activeList?.appScope ?? .casa
    }

    init() {
        self.serverURL = UserDefaults.standard.string(forKey: "hogaria_server_url") ?? ""
        self.authToken = ""
        self.isCloudSyncEnabled = UserDefaults.standard.object(forKey: "hogaria_icloud_enabled") as? Bool ?? true
    }

    func restoreSession() async {
        vault = await LocalHogariaVault.shared.load()
        iCloudStatus = "Local"
        invitations = []
        if let activeId = vault.activeAccountId,
           let account = vault.accounts.first(where: { $0.id == activeId }) {
            currentUser = UserProfile(id: account.id, name: account.name, email: account.email)
        } else {
            currentUser = UserProfile(id: 1, name: "Hogar", email: "local")
        }
        lists = vault.lists
        if selectedListId == nil || !lists.contains(where: { $0.id == selectedListId }) {
            selectedListId = lists.first?.id
        }
        await refreshAll()
        await syncWithCloud()
    }

    func login(email: String, password: String) async -> Bool {
        errorMessage = nil
        vault = await LocalHogariaVault.shared.load()
        let normalized = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard let account = vault.accounts.first(where: { $0.email.lowercased() == normalized }) else {
            errorMessage = "No existe ninguna cuenta con ese email en este dispositivo."
            return false
        }
        let expected = LocalAccount.hashPassword(password, salt: account.salt)
        guard expected == account.passwordHash else {
            errorMessage = "Contraseña incorrecta."
            return false
        }
        vault.activeAccountId = account.id
        await LocalHogariaVault.shared.save(vault)
        currentUser = UserProfile(id: account.id, name: account.name, email: account.email)
        lists = vault.lists
        selectedListId = lists.first?.id
        await refreshAll()
        return true
    }

    func register(name: String, email: String, password: String) async -> Bool {
        errorMessage = nil
        vault = await LocalHogariaVault.shared.load()
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let normalizedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !cleanName.isEmpty, !normalizedEmail.isEmpty, password.count >= 6 else {
            errorMessage = "Introduce nombre, email válido y contraseña de al menos 6 caracteres."
            return false
        }
        if vault.accounts.contains(where: { $0.email.lowercased() == normalizedEmail }) {
            errorMessage = "Ya existe una cuenta con ese email."
            return false
        }
        let newId = vault.nextId
        vault.nextId += 1
        let salt = LocalAccount.makeSalt()
        let account = LocalAccount(
            id: newId,
            name: cleanName,
            email: normalizedEmail,
            salt: salt,
            passwordHash: LocalAccount.hashPassword(password, salt: salt)
        )
        vault.accounts.append(account)
        vault.activeAccountId = newId
        await LocalHogariaVault.shared.save(vault)
        currentUser = UserProfile(id: account.id, name: account.name, email: account.email)
        lists = vault.lists
        selectedListId = lists.first?.id
        await refreshAll()
        return true
    }

    func logout() async {
        vault.activeAccountId = nil
        await LocalHogariaVault.shared.save(vault)
        currentUser = nil
        lists = []
        selectedListId = nil
        summary = nil
    }

    func deleteAccount() async -> Bool {
        vault = await LocalHogariaVault.shared.reset()
        currentUser = UserProfile(id: 1, name: "Hogar", email: "local")
        lists = vault.lists
        selectedListId = lists.first?.id
        await refreshAll()
        return true
    }

    func syncWithCloud() async {
        guard isCloudSyncEnabled else {
            iCloudStatus = "Desactivado"
            return
        }
        isSyncingCloud = true
        iCloudStatus = "Sincronizando..."
        defer { isSyncingCloud = false }

        if let remote = await CloudSyncService.shared.pullIfNewer(than: vault.updatedAt) {
            vault = remote
            await LocalHogariaVault.shared.save(vault)
            await refreshAll()
            iCloudStatus = "Sincronizado"
        } else {
            iCloudStatus = await CloudSyncService.shared.pushVault(vault)
            await refreshAll()
        }

        await reloadSharedLists()
    }

    func reloadSharedLists() async {
        let fetched = await CloudSyncService.shared.fetchSharedLists()
        sharedBundles = fetched
        let ownedIds = Set(vault.lists.map(\.id))
        let externalLists = fetched.map(\.list).filter { !ownedIds.contains($0.id) }
        lists = vault.lists + externalLists
        if selectedListId == nil || !lists.contains(where: { $0.id == selectedListId }) {
            selectedListId = lists.first?.id
        }
        await refreshAll()
    }

    func shareActiveList() async {
        guard let list = activeList else { return }
        shareErrorMessage = nil
        let bundle = SharedListBundle(
            list: list,
            fixedExpenses: vault.fixedExpenses.filter { $0.listId == list.id },
            expenses: vault.expenses.filter { $0.listId == list.id },
            incomes: vault.incomes.filter { $0.listId == list.id },
            updatedAt: Date()
        )
        do {
            let (share, container) = try await CloudSyncService.shared.prepareShare(for: bundle)
            shareSheetItem = ShareSheetItem(share: share, container: container)
        } catch {
            shareErrorMessage = error.localizedDescription
        }
    }

    func invite(email: String) async -> Bool { false }
    func joinByCode(_ code: String) async -> Bool { false }
    func acceptInvitation(id: Int) async {}
    func declineInvitation(id: Int) async {}

    func createList(name: String, kind: String) async -> Bool {
        let newId = vault.nextId
        vault.nextId += 1
        let list = ExpenseList(id: newId, name: name, kind: kind, ownerId: 1, ownerName: "Local", inviteCode: "", role: "owner", members: nil)
        vault.lists.append(list)
        await LocalHogariaVault.shared.save(vault)
        lists = vault.lists
        selectedListId = newId
        await refreshAll()
        return true
    }

    func deleteList(id: Int) async -> Bool {
        guard vault.lists.count > 1 else {
            errorMessage = "Debe existir al menos una lista."
            return false
        }
        vault.lists.removeAll { $0.id == id }
        vault.fixedExpenses.removeAll { $0.listId == id }
        vault.expenses.removeAll { $0.listId == id }
        vault.incomes.removeAll { $0.listId == id }
        await LocalHogariaVault.shared.save(vault)
        lists = vault.lists
        if selectedListId == id {
            selectedListId = lists.first?.id
        }
        await refreshAll()
        return true
    }

    func shiftMonth(by delta: Int) async {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM"
        guard let current = f.date(from: selectedMonth),
              let next = Calendar.current.date(byAdding: .month, value: delta, to: current) else { return }
        selectedMonth = f.string(from: next)
        await refreshAll()
    }

    func refreshAll() async {
        guard let listId = activeList?.id else { return }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        let sharedBundle = sharedBundles.first(where: { $0.list.id == listId && !vault.lists.contains(where: { $0.id == listId }) })
        let sourceFixed = sharedBundle?.fixedExpenses ?? vault.fixedExpenses
        let sourceExpenses = sharedBundle?.expenses ?? vault.expenses
        let sourceIncomes = sharedBundle?.incomes ?? vault.incomes

        let listFixed = sourceFixed
            .filter { $0.listId == listId && $0.isActive }
            .map { makeFixedExpense($0) }
        let listExpenses = sourceExpenses
            .filter { $0.listId == listId && $0.date.hasPrefix(selectedMonth) }
            .sorted { $0.date > $1.date }
            .map {
                VariableExpense(
                    id: $0.id,
                    title: $0.title,
                    amount: $0.amount,
                    category: $0.category,
                    date: $0.date,
                    merchant: $0.merchant,
                    memberId: $0.memberId,
                    isShared: $0.isShared,
                    notes: $0.notes
                )
            }
        let prevMonth = Self.previousMonthString(from: selectedMonth)
        let listPrevExpenses = sourceExpenses
            .filter { $0.listId == listId && $0.date.hasPrefix(prevMonth) }
            .map {
                VariableExpense(
                    id: $0.id,
                    title: $0.title,
                    amount: $0.amount,
                    category: $0.category,
                    date: $0.date,
                    merchant: $0.merchant,
                    memberId: $0.memberId,
                    isShared: $0.isShared,
                    notes: $0.notes
                )
            }
        let listIncomes = sourceIncomes
            .filter { $0.listId == listId && ($0.isRecurring || $0.month == selectedMonth) }
            .map {
                Income(
                    id: $0.id,
                    title: $0.title,
                    amount: $0.amount,
                    memberId: $0.memberId,
                    month: $0.month,
                    isRecurring: $0.isRecurring
                )
            }

        fixedExpenses = listFixed
        expenses = listExpenses
        previousMonthExpenses = listPrevExpenses
        incomes = listIncomes
        await NotificationService.rescheduleIfEnabled(expenses: listFixed)

        let totalIncome = listIncomes.reduce(0) { $0 + $1.amount }
        let commonFixed = listFixed.filter { $0.isShared }.reduce(0) { $0 + $1.monthlyEquivalent }
        let personalFixed = listFixed.filter { !$0.isShared }.reduce(0) { $0 + $1.monthlyEquivalent }
        let commonVariable = listExpenses.filter { $0.isShared }.reduce(0) { $0 + $1.amount }
        let personalVariable = listExpenses.filter { !$0.isShared }.reduce(0) { $0 + $1.amount }
        let totalFixed = listFixed.reduce(0) { $0 + $1.monthlyEquivalent }
        let totalVariable = listExpenses.reduce(0) { $0 + $1.amount }
        let totalSpent = totalFixed + totalVariable
        let available = totalIncome - totalSpent
        let loans = listFixed.filter { $0.isLoan }
        let debtRemaining = loans.reduce(0) { $0 + ($1.remainingAmount ?? 0) }

        var catMap: [String: Double] = [:]
        for item in listFixed {
            catMap[item.category, default: 0] += item.monthlyEquivalent
        }
        for item in listExpenses {
            catMap[item.category, default: 0] += item.amount
        }
        let categories = catMap
            .map { CategoryTotal(category: $0.key, total: $0.value) }
            .sorted { $0.total > $1.total }

        let upcoming = listFixed.sorted { $0.daysUntil < $1.daysUntil }

        summary = MonthlySummary(
            month: selectedMonth,
            totals: SummaryTotals(
                income: totalIncome,
                fixed: totalFixed,
                variable: totalVariable,
                spent: totalSpent,
                available: available,
                debtRemaining: debtRemaining,
                commonFixed: commonFixed,
                personalFixed: personalFixed,
                commonVariable: commonVariable,
                personalVariable: personalVariable
            ),
            categories: categories,
            upcomingBills: upcoming,
            loans: loans,
            members: []
        )
    }

    func addFixedExpense(_ payload: CreateFixedExpensePayload) async -> Bool {
        let newId = vault.nextId
        vault.nextId += 1
        let item = StoredFixedExpense(
            id: newId,
            listId: payload.listId,
            name: payload.name,
            category: payload.category,
            amount: payload.amount,
            billingDay: payload.billingDay,
            billingMonth: payload.billingMonth,
            frequency: payload.frequency,
            memberId: payload.memberId,
            isShared: payload.isShared,
            isLoan: payload.isLoan,
            startDate: payload.startDate,
            endDate: payload.endDate,
            totalAmount: payload.totalAmount,
            remainingOverride: nil,
            isActive: true,
            notes: payload.notes,
            bank: payload.bank
        )
        vault.fixedExpenses.append(item)
        await LocalHogariaVault.shared.save(vault)
        await refreshAll()
        return true
    }

    func deleteFixedExpense(id: Int) async {
        vault.fixedExpenses.removeAll { $0.id == id }
        await LocalHogariaVault.shared.save(vault)
        await refreshAll()
    }

    func addExpense(_ payload: CreateVariableExpensePayload) async -> Bool {
        let newId = vault.nextId
        vault.nextId += 1
        let item = StoredVariableExpense(
            id: newId,
            listId: payload.listId,
            title: payload.title,
            amount: payload.amount,
            category: payload.category,
            date: payload.date,
            merchant: payload.merchant,
            memberId: payload.memberId,
            isShared: payload.isShared,
            notes: payload.notes
        )
        vault.expenses.append(item)
        await LocalHogariaVault.shared.save(vault)
        await refreshAll()
        return true
    }

    func deleteExpense(id: Int) async {
        vault.expenses.removeAll { $0.id == id }
        await LocalHogariaVault.shared.save(vault)
        await refreshAll()
    }

    func updateFixedExpense(id: Int, payload: CreateFixedExpensePayload) async -> Bool {
        if let index = vault.fixedExpenses.firstIndex(where: { $0.id == id }) {
            var updated = vault.fixedExpenses[index]
            updated.name = payload.name
            updated.category = payload.category
            updated.amount = payload.amount
            updated.billingDay = payload.billingDay
            updated.billingMonth = payload.billingMonth
            updated.frequency = payload.frequency
            updated.memberId = payload.memberId
            updated.isShared = payload.isShared
            updated.notes = payload.notes
            updated.isLoan = payload.isLoan
            updated.startDate = payload.startDate
            updated.endDate = payload.endDate
            updated.totalAmount = payload.totalAmount
            updated.bank = payload.bank
            updated.notes = payload.notes
            vault.fixedExpenses[index] = updated
            await LocalHogariaVault.shared.save(vault)
            await refreshAll()
            return true
        }
        return false
    }

    func updateExpense(id: Int, payload: CreateVariableExpensePayload) async -> Bool {
        if let index = vault.expenses.firstIndex(where: { $0.id == id }) {
            var updated = vault.expenses[index]
            updated.title = payload.title
            updated.amount = payload.amount
            updated.category = payload.category
            updated.date = payload.date
            updated.merchant = payload.merchant
            updated.memberId = payload.memberId
            updated.isShared = payload.isShared
            updated.notes = payload.notes
            vault.expenses[index] = updated
            await LocalHogariaVault.shared.save(vault)
            await refreshAll()
            return true
        }
        return false
    }

    func addIncome(_ payload: CreateIncomePayload) async -> Bool {
        let newId = vault.nextId
        vault.nextId += 1
        let item = StoredIncome(
            id: newId,
            listId: payload.listId,
            title: payload.title,
            amount: payload.amount,
            memberId: payload.memberId,
            month: payload.month,
            isRecurring: payload.isRecurring
        )
        vault.incomes.append(item)
        await LocalHogariaVault.shared.save(vault)
        await refreshAll()
        return true
    }

    func deleteIncome(id: Int) async {
        vault.incomes.removeAll { $0.id == id }
        await LocalHogariaVault.shared.save(vault)
        await refreshAll()
    }

    // MARK: - Local Calculations

    static func previousMonthString(from month: String) -> String {
        let parts = month.split(separator: "-")
        guard parts.count == 2, let y = Int(parts[0]), let m = Int(parts[1]) else {
            return month
        }
        if m <= 1 {
            return String(format: "%04d-12", y - 1)
        }
        return String(format: "%04d-%02d", y, m - 1)
    }

    static func percentDelta(current: Double, previous: Double) -> Int? {
        guard previous > 0 else { return nil }
        return Int(((current - previous) / previous * 100.0).rounded())
    }

    private func makeFixedExpense(_ s: StoredFixedExpense) -> FixedExpense {
        let divisor: Double
        switch s.frequency {
        case "bimonthly": divisor = 2.0
        case "quarterly": divisor = 3.0
        case "semiannual": divisor = 6.0
        case "annual": divisor = 12.0
        default: divisor = 1.0
        }
        let monthlyEq = s.amount / divisor

        let cal = Calendar.current
        let now = Date()
        let todayStart = cal.startOfDay(for: now)
        let comps = cal.dateComponents([.year, .month], from: todayStart)
        let stepMonths: Int
        switch s.frequency {
        case "bimonthly": stepMonths = 2
        case "quarterly": stepMonths = 3
        case "semiannual": stepMonths = 6
        case "annual": stepMonths = 12
        default: stepMonths = 1
        }

        func clampedDate(year: Int, month: Int, day: Int) -> Date {
            let baseComps = DateComponents(year: year, month: month, day: 1)
            let base = cal.date(from: baseComps) ?? todayStart
            let maxDay = cal.range(of: .day, in: .month, for: base)?.count ?? 28
            let target = DateComponents(year: year, month: month, day: min(max(1, day), maxDay))
            return cal.date(from: target) ?? base
        }

        var nextDate: Date
        if stepMonths == 1 {
            let y = comps.year ?? 2026
            let m = comps.month ?? 1
            nextDate = clampedDate(year: y, month: m, day: s.billingDay)
            if nextDate < todayStart {
                let nextMonthDate = cal.date(byAdding: .month, value: 1, to: nextDate) ?? nextDate
                let nmComps = cal.dateComponents([.year, .month], from: nextMonthDate)
                nextDate = clampedDate(year: nmComps.year ?? y, month: nmComps.month ?? m, day: s.billingDay)
            }
        } else {
            let currentYear = comps.year ?? 2026
            let anchorMonth = min(max(1, s.billingMonth ?? (comps.month ?? 1)), 12)
            var candidate = clampedDate(year: currentYear - 1, month: anchorMonth, day: s.billingDay)
            var guardCount = 0
            while candidate < todayStart && guardCount < 48 {
                let nextMonthBase = cal.date(byAdding: .month, value: stepMonths, to: candidate) ?? candidate
                let nmComps = cal.dateComponents([.year, .month], from: nextMonthBase)
                candidate = clampedDate(year: nmComps.year ?? currentYear, month: nmComps.month ?? anchorMonth, day: s.billingDay)
                guardCount += 1
            }
            nextDate = candidate
        }
        let daysUntil = cal.dateComponents([.day], from: todayStart, to: nextDate).day ?? 0

        let iso = DateFormatter()
        iso.dateFormat = "yyyy-MM-dd"
        let nextBillingStr = iso.string(from: nextDate)

        var monthsRemaining: Int? = nil
        var remainingAmount: Double? = s.remainingOverride
        var progressPercent: Double? = nil

        if s.isLoan {
            if let endStr = s.endDate, let endD = iso.date(from: endStr) {
                let m = max(0, cal.dateComponents([.month], from: todayStart, to: endD).month ?? 0)
                monthsRemaining = m
                if remainingAmount == nil {
                    remainingAmount = Double(m) * monthlyEq
                }
            } else if let total = s.totalAmount, remainingAmount == nil {
                remainingAmount = total
            }
            if let total = s.totalAmount, total > 0, let rem = remainingAmount {
                progressPercent = max(0, min(100, ((total - rem) / total) * 100))
            }
        }

        return FixedExpense(
            id: s.id,
            name: s.name,
            category: s.category,
            amount: s.amount,
            billingDay: s.billingDay,
            billingMonth: s.billingMonth,
            frequency: s.frequency,
            memberId: s.memberId,
            isShared: s.isShared,
            isLoan: s.isLoan,
            startDate: s.startDate,
            endDate: s.endDate,
            totalAmount: s.totalAmount,
            remainingOverride: s.remainingOverride,
            isActive: s.isActive,
            notes: s.notes,
            bank: s.bank,
            monthlyEquivalent: monthlyEq,
            nextBillingDate: nextBillingStr,
            daysUntil: daysUntil,
            monthsRemaining: monthsRemaining,
            remainingAmount: remainingAmount,
            progressPercent: progressPercent
        )
    }
}

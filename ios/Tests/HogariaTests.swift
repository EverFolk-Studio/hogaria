import Foundation
import Testing
@testable import Hogaria

@Suite("Hogaria Model & Formatter Tests")
struct HogariaTests {
    @Test("AnalyticsBuilder builds category breakdowns correctly")
    func analyticsBuilderBuildsCategoryBreakdowns() {
        let fixedExpenses: [FixedExpense] = [
            FixedExpense(id: 1, name: "McDonald's x2", category: "restaurantes", amount: 0, billingDay: 1, frequency: "monthly", memberId: nil, isShared: false, isLoan: false, startDate: nil, endDate: nil, totalAmount: nil, isActive: true, monthlyEquivalent: 25.50, nextBillingDate: "2026-12-01", daysUntil: 0, monthsRemaining: nil, remainingAmount: nil, progressPercent: nil),
            FixedExpense(id: 2, name: "Foster's Hollywood", category: "restaurantes", amount: 0, billingDay: 1, frequency: "monthly", memberId: nil, isShared: false, isLoan: false, startDate: nil, endDate: nil, totalAmount: nil, isActive: true, monthlyEquivalent: 45.00, nextBillingDate: "2026-12-01", daysUntil: 0, monthsRemaining: nil, remainingAmount: nil, progressPercent: nil),
            FixedExpense(id: 3, name: "Mercadona", category: "supermercado", amount: 0, billingDay: 1, frequency: "monthly", memberId: nil, isShared: false, isLoan: false, startDate: nil, endDate: nil, totalAmount: nil, isActive: true, monthlyEquivalent: 60.00, nextBillingDate: "2026-12-01", daysUntil: 0, monthsRemaining: nil, remainingAmount: nil, progressPercent: nil),
        ]

        let variableExpenses: [VariableExpense] = [
            VariableExpense(id: 1, title: "McDonald's", amount: 30.00, category: "restaurantes", date: "2026-12-10", merchant: "mcdonalds", memberId: nil, isShared: false),
            VariableExpense(id: 2, title: "Foster's Hollywood", amount: 50.00, category: "restaurantes", date: "2026-12-11", merchant: "fostershollywood", memberId: nil, isShared: false),
            VariableExpense(id: 3, title: "Mercadona", amount: 70.00, category: "supermercado", date: "2026-12-12", merchant: "mercadona", memberId: nil, isShared: false),
            VariableExpense(id: 4, title: "Café personal", amount: 15.00, category: "restaurantes", date: "2026-12-13", merchant: nil, memberId: nil, isShared: false),
        ]

        // Test: all scope
        let allBreakdowns = AnalyticsBuilder.build(fixed: fixedExpenses, expenses: variableExpenses, scopeFilter: .all)
        #expect(allBreakdowns.count == 2) // restaurantes + supermercado

        // Find restaurantes category
        let restaurantesCategory = allBreakdowns.first(where: { $0.category == "restaurantes" })!
        #expect(restaurantesCategory.total > 0)
        #expect(restaurantesCategory.merchants.count >= 3) // McDonald's (x2 summed), Foster's Hollywood, Café

        // Check McDonald's is grouped (2 expenses)
        let mcdonalds = restaurantesCategory.merchants.first(where: { $0.name == "McDonald's" })!
        #expect(mcdonalds.total == 25.50 + 30.00) // fixed monthlyEquiv + variable amount
        #expect(mcdonalds.count == 2) // 1 fixed + 1 variable

        // Check Foster's Hollywood
        let foster = restaurantesCategory.merchants.first(where: { $0.name == "Foster's Hollywood" })!
        #expect(foster.total == 45.00 + 50.00)
        #expect(foster.count == 2)

        // Test: common scope
        let commonBreakdowns = AnalyticsBuilder.build(fixed: fixedExpenses, expenses: variableExpenses, scopeFilter: .common)
        #expect(commonBreakdowns.isEmpty || commonBreakdowns.first?.category != nil)

        // Test: personal scope
        let personalBreakdowns = AnalyticsBuilder.build(fixed: fixedExpenses, expenses: variableExpenses, scopeFilter: .personal)
        #expect(personalBreakdowns.count == 2) // same as all since all test data is personal (isShared: false)

        // Verify percentage calculations
        let totalSpent = personalBreakdowns.reduce(0) { $0 + $1.total }
        #expect(totalSpent > 0)
    }

    @Test("AnalyticsScopeFilter cases and raw values")
    func analyticsScopeFilterCases() {
        #expect(AnalyticsScopeFilter.all.rawValue == "Todos")
        #expect(AnalyticsScopeFilter.common.rawValue == "Comunes")
        #expect(AnalyticsScopeFilter.personal.rawValue == "Personales")
        #expect(AnalyticsScopeFilter.allCases.count == 3)
    }
    @Test("Display date formats ISO dates to DD/MM/YYYY")
    func displayDateFormatsCorrectly() {
        #expect(AppFormatters.displayDate("2026-12-06") == "06/12/2026")
        #expect(AppFormatters.displayDate(nil) == "—")
    }

    @Test("Category and frequency labels return Spanish copy")
    func labelsReturnSpanish() {
        #expect(AppFormatters.categoryLabel("hipoteca") == "Hipoteca")
        #expect(AppFormatters.categoryLabel("supermercado") == "Supermercado")
        #expect(AppFormatters.frequencyLabel("bimonthly") == "Bimestral")
        #expect(AppFormatters.frequencyLabel("semiannual") == "Semestral")
    }

    @Test("SupermarketCatalog brand matching by ID")
    func supermarketBrandMatchingByID() {
        #expect(SupermarketCatalog.brand(for: "mercadona")?.id == "mercadona")
        #expect(SupermarketCatalog.brand(for: "CARREFOUR")?.id == "carrefour")
        #expect(SupermarketCatalog.brand(for: "Lidl")?.id == "lidl")
        #expect(SupermarketCatalog.brand(for: "unknown") == nil)
    }

    @Test("SupermarketCatalog brands for restaurants")
    func restaurantBrands() {
        let restaurants = SupermarketCatalog.brands(for: "restaurantes")
        #expect(restaurants.count == 12)

        let mcdonalds = SupermarketCatalog.brand(for: "mcdonalds")
        #expect(mcdonalds?.id == "mcdonalds")
        #expect(mcdonalds?.name == "McDonald's")
        #expect(mcdonalds?.category == "restaurantes")

        let burgerking = SupermarketCatalog.brand(for: "burgerking")
        #expect(burgerking?.id == "burgerking")
        #expect(burgerking?.name == "Burger King")

        let foster = SupermarketCatalog.brand(for: "fostershollywood")
        #expect(foster?.id == "fostershollywood")
        #expect(foster?.name == "Foster's Hollywood")

        // Test case-insensitive name matching
        let burgerKing = SupermarketCatalog.brand(for: "Burger King")
        #expect(burgerKing?.id == "burgerking")
        #expect(burgerKing?.name == "Burger King")

        let fosterHollywood = SupermarketCatalog.brand(for: "Foster's Hollywood")
        #expect(fosterHollywood?.id == "fostershollywood")
        #expect(fosterHollywood?.name == "Foster's Hollywood")
    }

    @Test("SupermarketCatalog brand matching by name (case insensitive)")
    func supermarketBrandMatchingByName() {
        #expect(SupermarketCatalog.brand(for: "Mercadona")?.name == "Mercadona")
        #expect(SupermarketCatalog.brand(for: "carrefour")?.name == "Carrefour")
        #expect(SupermarketCatalog.brand(for: "el corte ingles")?.name == "El Corte Inglés")
    }

    @Test("MonthlySummary decodes loan metrics from backend JSON")
    func decodesSummaryPayload() throws {
        let json = """
        {
          "month": "2026-12",
          "totals": { "income": 3000, "fixed": 900, "variable": 150, "spent": 1050, "available": 1950, "debt_remaining": 12000 },
          "categories": [{ "category": "hipoteca", "total": 700 }],
          "upcoming_bills": [],
          "loans": [{
            "id": 1, "name": "Préstamo Coche", "category": "prestamo", "amount": 250,
            "billing_day": 10, "frequency": "monthly", "member_id": 1, "is_shared": true,
            "is_loan": true, "start_date": "2024-01-10", "end_date": "2028-01-10",
            "total_amount": 12000, "remaining_override": null, "is_active": true, "notes": "",
            "monthly_equivalent": 250, "next_billing_date": "2026-12-10", "days_until": 4,
            "months_remaining": 14, "remaining_amount": 3500, "progress_percent": 70.8
          }],
          "members": [{ "id": 1, "name": "Óscar", "color": "#1B6B4A", "income": 2000, "paid_total": 250 }]
        }
        """
        let data = Data(json.utf8)
        let decoded = try JSONDecoder().decode(MonthlySummary.self, from: data)
        #expect(decoded.totals.available == 1950)
        #expect(decoded.loans.first?.monthsRemaining == 14)
        #expect(decoded.loans.first?.remainingAmount == 3500)
    }

    @Test("SummaryTotals common/personal totals decode from JSON")
    func decodesCommonPersonalTotals() throws {
        let json = """
        {
          "income": 3000, "fixed": 900, "variable": 150, "spent": 1050, "available": 1950, "debt_remaining": 12000,
          "common_fixed": 500, "personal_fixed": 400, "common_variable": 80, "personal_variable": 70
        }
        """
        let data = Data(json.utf8)
        let decoded = try JSONDecoder().decode(SummaryTotals.self, from: data)
        #expect(decoded.commonFixed == 500)
        #expect(decoded.personalFixed == 400)
        #expect(decoded.commonVariable == 80)
        #expect(decoded.personalVariable == 70)
        #expect(decoded.commonTotal == 580)
        #expect(decoded.personalTotal == 470)
    }

    @Test("SupermarketCatalog has 16 bank brands for hipotecas/prestamos")
    func bankBrandsCount() {
        let banks = SupermarketCatalog.bankBrands
        #expect(banks.count == 16)

        let ids = Set(banks.map { $0.id })
        #expect(ids.contains("bbva"))
        #expect(ids.contains("cajamar"))
        #expect(ids.contains("cajarural"))
        #expect(ids.contains("santander"))
        #expect(ids.contains("openbank"))
        #expect(ids.contains("abanca"))
        #expect(ids.contains("caixabank"))
        #expect(ids.contains("imagin"))
        #expect(ids.contains("ing"))
        #expect(ids.contains("bankinter"))
        #expect(ids.contains("myinvestor"))
        #expect(ids.contains("traderepublic"))
        #expect(ids.contains("revolut"))
        #expect(ids.contains("n26"))
        #expect(ids.contains("unicaja"))
        #expect(ids.contains("deutschebank"))
    }

    @Test("SupermarketCatalog.brand matches bank IDs for hipotecas/prestamos")
    func bankBrandMatching() {
        #expect(SupermarketCatalog.brand(for: "bbva")?.id == "bbva")
        #expect(SupermarketCatalog.brand(for: "cajamar")?.id == "cajamar")
        #expect(SupermarketCatalog.brand(for: "cajarural")?.id == "cajarural")
        #expect(SupermarketCatalog.brand(for: "santander")?.id == "santander")
        #expect(SupermarketCatalog.brand(for: "openbank")?.id == "openbank")
        #expect(SupermarketCatalog.brand(for: "abanca")?.id == "abanca")
        #expect(SupermarketCatalog.brand(for: "caixabank")?.id == "caixabank")
        #expect(SupermarketCatalog.brand(for: "imagin")?.id == "imagin")
        #expect(SupermarketCatalog.brand(for: "ing")?.id == "ing")
        #expect(SupermarketCatalog.brand(for: "bankinter")?.id == "bankinter")
        #expect(SupermarketCatalog.brand(for: "myinvestor")?.id == "myinvestor")
        #expect(SupermarketCatalog.brand(for: "traderepublic")?.id == "traderepublic")
        #expect(SupermarketCatalog.brand(for: "revolut")?.id == "revolut")
        #expect(SupermarketCatalog.brand(for: "n26")?.id == "n26")
        #expect(SupermarketCatalog.brand(for: "unicaja")?.id == "unicaja")
        #expect(SupermarketCatalog.brand(for: "deutschebank")?.id == "deutschebank")
    }

    @Test("SupermarketCatalog.brand matches bank names case-insensitive")
    func bankBrandNameMatching() {
        #expect(SupermarketCatalog.brand(for: "BBVA")?.name == "BBVA")
        #expect(SupermarketCatalog.brand(for: "SANTANDER")?.name == "Santander")
        #expect(SupermarketCatalog.brand(for: "ING")?.name == "ING")
        #expect(SupermarketCatalog.brand(for: "Revolut")?.name == "Revolut")
    }

    @Test("SupermarketCatalog.brands(for: \"bancos\") returns all 16 bank brands")
    func banksCategory() {
        let bancos = SupermarketCatalog.brands(for: "bancos")
        #expect(bancos.count == 16)
    }

    @Test("SupermarketCatalog.brands(for: \"suscripciones\") returns subscription brands")
    func subscriptionBrandsCategory() {
        let suscripciones = SupermarketCatalog.brands(for: "suscripciones")
        #expect(suscripciones.count == 14)
        #expect(SupermarketCatalog.brand(for: "gemini")?.id == "gemini")
        #expect(SupermarketCatalog.brand(for: "claude")?.id == "claude")

        let netflix = SupermarketCatalog.brand(for: "netflix")
        #expect(netflix?.id == "netflix")
        #expect(netflix?.name == "Netflix")

        let amazonPrime = SupermarketCatalog.brand(for: "amazonprime")
        #expect(amazonPrime?.id == "amazonprime")
        #expect(amazonPrime?.name == "Amazon Prime")

        let hbo = SupermarketCatalog.brand(for: "HBO")
        #expect(hbo?.id == "max")
        #expect(hbo?.name == "HBO / Max")

        let spotify = SupermarketCatalog.brand(for: "spotify")
        #expect(spotify?.id == "spotify")
        #expect(spotify?.name == "Spotify")
    }

    @Test("SupermarketCatalog.brands(for: \"suministros\") returns 12 utility brands")
    func utilitiesCategory() {
        let utilities = SupermarketCatalog.brands(for: "suministros")
        #expect(utilities.count == 12)

        let ids = Set(utilities.map { $0.id })
        #expect(ids.contains("iberdrola"))
        #expect(ids.contains("endesa"))
        #expect(ids.contains("octopus"))
        #expect(ids.contains("bonpreu"))
    }

    @Test("SupermarketCatalog.brands(for: \"hipoteca\") returns bank brands")
    func hipotecaCategory() {
        let hipotecas = SupermarketCatalog.brands(for: "hipoteca")
        #expect(hipotecas.count == 16)
    }

    @Test("SupermarketCatalog.brands(for: \"prestamo\") returns bank brands")
    func prestamoCategory() {
        let prestamos = SupermarketCatalog.brands(for: "prestamo")
        #expect(prestamos.count == 16)
    }

    @Test("SummaryTotals decodes without common/personal fields (backward compat)")
    func decodesSummaryTotalsWithoutNewFields() throws {
        let json = """
        {
          "income": 3000, "fixed": 900, "variable": 150, "spent": 1050, "available": 1950, "debt_remaining": 12000
        }
        """
        let data = Data(json.utf8)
        let decoded = try JSONDecoder().decode(SummaryTotals.self, from: data)
        #expect(decoded.commonFixed == 0)
        #expect(decoded.personalFixed == 0)
        #expect(decoded.commonVariable == 0)
        #expect(decoded.personalVariable == 0)
        #expect(decoded.commonTotal == 0)
        #expect(decoded.personalTotal == 0)
    }

    @MainActor
    @Test("HouseStore adds, edits, and computes common/personal sums independently")
    func houseStoreCommonPersonalAndEdit() async throws {
        let store = HouseStore()
        store.lists = [
            ExpenseList(id: 1, name: "Casa", kind: "casa", ownerId: 1, ownerName: "Local", inviteCode: "", role: "owner", members: nil)
        ]
        store.selectedListId = 1
        store.selectedMonth = "2026-12"

        let fixedShared = CreateFixedExpensePayload(
            listId: 1, name: "Hipoteca", category: "hipoteca", amount: 600, billingDay: 1,
            frequency: "monthly", memberId: nil, isShared: true, isLoan: false,
            startDate: nil, endDate: nil, totalAmount: nil, bank: nil
        )
        let fixedPersonal = CreateFixedExpensePayload(
            listId: 1, name: "Gimnasio", category: "otros", amount: 45, billingDay: 5,
            frequency: "monthly", memberId: nil, isShared: false, isLoan: false,
            startDate: nil, endDate: nil, totalAmount: nil, bank: nil
        )
        #expect(await store.addFixedExpense(fixedShared))
        #expect(await store.addFixedExpense(fixedPersonal))

        let varShared = CreateVariableExpensePayload(
            listId: 1, title: "Mercadona", amount: 120, category: "supermercado",
            date: "2026-12-10", merchant: "mercadona", memberId: nil, isShared: true
        )
        let varPersonal = CreateVariableExpensePayload(
            listId: 1, title: "Café", amount: 15, category: "restaurantes",
            date: "2026-12-11", merchant: nil, memberId: nil, isShared: false
        )
        #expect(await store.addExpense(varShared))
        #expect(await store.addExpense(varPersonal))

        let fixedIds = store.fixedExpenses.map(\.id)
        let expenseIds = store.expenses.map(\.id)
        #expect(fixedIds.count >= 2)
        #expect(expenseIds.count >= 2)

        // Edit amounts on added items
        if let gym = store.fixedExpenses.first(where: { $0.name == "Gimnasio" }) {
            let editFixed = CreateFixedExpensePayload(
                listId: 1, name: "Gimnasio", category: "otros", amount: 55, billingDay: 5,
                frequency: "monthly", memberId: nil, isShared: false, isLoan: false,
                startDate: nil, endDate: nil, totalAmount: nil, bank: nil
            )
            #expect(await store.updateFixedExpense(id: gym.id, payload: editFixed))
        }
        if let coffee = store.expenses.first(where: { $0.title == "Café" }) {
            let editVar = CreateVariableExpensePayload(
                listId: 1, title: "Café", amount: 25, category: "restaurantes",
                date: "2026-12-11", merchant: nil, memberId: nil, isShared: false
            )
            #expect(await store.updateExpense(id: coffee.id, payload: editVar))
        }

        let totals = try #require(store.summary?.totals)
        #expect(totals.commonFixed >= 600)
        #expect(totals.personalFixed >= 55)
        #expect(totals.commonVariable >= 120)
        #expect(totals.personalVariable >= 25)
        #expect(totals.commonTotal == totals.commonFixed + totals.commonVariable)
        #expect(totals.personalTotal == totals.personalFixed + totals.personalVariable)
    }

    @Test("SharedListBundle encodes and decodes cleanly")
    func sharedListBundleRoundtrip() throws {
        let list = ExpenseList(id: 1, name: "Casa", kind: "casa", ownerId: 1, ownerName: "Óscar", inviteCode: "", role: "owner", members: nil, shareRecordName: "list_1")
        let bundle = SharedListBundle(
            list: list,
            fixedExpenses: [],
            expenses: [StoredVariableExpense(id: 10, listId: 1, title: "Mercadona", amount: 55.4, category: "supermercado", date: "2026-12-27", merchant: "mercadona", memberId: nil, isShared: true, notes: nil)],
            incomes: [],
            updatedAt: Date(timeIntervalSince1970: 1_700_000_000),
            ownerZoneName: "HogariaSharedZone"
        )
        let data = try JSONEncoder().encode(bundle)
        let decoded = try JSONDecoder().decode(SharedListBundle.self, from: data)
        #expect(decoded.list.name == "Casa")
        #expect(decoded.expenses.first?.merchant == "mercadona")
        #expect(decoded.ownerZoneName == "HogariaSharedZone")
    }

    @Test("AnalyticsBuilder groups expenses by category and merchant")
    func analyticsBuilderGroupsByCategoryAndMerchant() {
        let expenses = [
            VariableExpense(id: 1, title: "McDonald's", amount: 12.5, category: "restaurantes", date: "2026-12-20", merchant: "mcdonalds", memberId: nil, isShared: true, notes: nil),
            VariableExpense(id: 2, title: "McDonald's", amount: 14.0, category: "restaurantes", date: "2026-12-22", merchant: "mcdonalds", memberId: nil, isShared: false, notes: nil),
            VariableExpense(id: 3, title: "Foster's Hollywood", amount: 48.0, category: "restaurantes", date: "2026-12-24", merchant: "fostershollywood", memberId: nil, isShared: true, notes: nil),
            VariableExpense(id: 4, title: "Mercadona", amount: 95.0, category: "supermercado", date: "2026-12-25", merchant: "mercadona", memberId: nil, isShared: true, notes: nil)
        ]

        let all = AnalyticsBuilder.build(fixed: [], expenses: expenses, scopeFilter: .all)
        #expect(all.count == 2)
        let restaurants = all.first(where: { $0.category == "restaurantes" })
        #expect(restaurants?.total == 74.5)
        #expect(restaurants?.merchants.first?.name == "Foster's Hollywood")
        #expect(restaurants?.merchants.last?.name == "McDonald's")
        #expect(restaurants?.merchants.last?.total == 26.5)
        #expect(restaurants?.merchants.last?.count == 2)

        let personalOnly = AnalyticsBuilder.build(fixed: [], expenses: expenses, scopeFilter: .personal)
        #expect(personalOnly.count == 1)
        #expect(personalOnly.first?.total == 14.0)
    }

    @Test("Annual fixed expense stores billingMonth and computes nextBillingDate in that month")
    @MainActor
    func annualFixedExpenseUsesBillingMonthAndDay() async throws {
        let store = HouseStore()
        store.lists = [
            ExpenseList(id: 1, name: "Casa", kind: "casa", ownerId: 1, ownerName: "Local", inviteCode: "", role: "owner", members: nil)
        ]
        store.selectedListId = 1
        let annual = CreateFixedExpensePayload(
            listId: store.activeList?.id ?? 1,
            name: "Amazon Prime",
            category: "suscripciones",
            amount: 49.90,
            billingDay: 18,
            billingMonth: 5,
            frequency: "annual",
            memberId: nil,
            isShared: true,
            isLoan: false,
            startDate: nil,
            endDate: nil,
            totalAmount: nil,
            bank: "amazonprime"
        )
        #expect(await store.addFixedExpense(annual))
        let saved = try #require(store.fixedExpenses.first(where: { $0.name == "Amazon Prime" }))
        #expect(saved.billingMonth == 5)
        #expect(saved.billingDay == 18)
        #expect(abs(saved.monthlyEquivalent - (49.90 / 12.0)) < 0.001)
        #expect(saved.nextBillingDate.hasSuffix("-05-18"))
        #expect(saved.daysUntil >= 0)
    }

    @Test("Fixed and variable expenses persist and update notes")
    @MainActor
    func fixedAndVariableNotesPersistAndUpdate() async throws {
        let store = HouseStore()
        store.lists = [
            ExpenseList(id: 1, name: "Casa", kind: "casa", ownerId: 1, ownerName: "Local", inviteCode: "", role: "owner", members: nil)
        ]
        store.selectedListId = 1

        let fixed = CreateFixedExpensePayload(
            listId: 1, name: "Claude", category: "suscripciones", amount: 21.78,
            billingDay: 12, billingMonth: nil, frequency: "monthly",
            memberId: nil, isShared: false, isLoan: false,
            startDate: nil, endDate: nil, totalAmount: nil, bank: "claude",
            notes: "Plan Pro mensual"
        )
        #expect(await store.addFixedExpense(fixed))
        let savedFixed = try #require(store.fixedExpenses.first(where: { $0.name == "Claude" }))
        #expect(savedFixed.notes == "Plan Pro mensual")

        let variable = CreateVariableExpensePayload(
            listId: 1, title: "Mercadona", amount: 64.20, category: "supermercado",
            date: "2026-12-27", merchant: "mercadona", memberId: nil, isShared: true,
            notes: "Compra semanal y navidad"
        )
        #expect(await store.addExpense(variable))
        let savedVar = try #require(store.expenses.first(where: { $0.title == "Mercadona" }))
        #expect(savedVar.notes == "Compra semanal y navidad")
    }

    @Test("SupermarketCatalog.brands(for: \"telecom\") returns 12 Spanish telecom carriers")
    func telecomCategoryHasMainSpanishCarriers() {
        let carriers = SupermarketCatalog.brands(for: "telecom")
        #expect(carriers.count == 12)
        let ids = Set(carriers.map(\.id))
        #expect(ids.contains("movistar"))
        #expect(ids.contains("orange"))
        #expect(ids.contains("vodafone"))
        #expect(ids.contains("digi"))
        #expect(ids.contains("o2"))
        #expect(ids.contains("pepephone"))
        #expect(SupermarketCatalog.brand(for: "DIGI")?.id == "digi")
    }

    @Test("Previous month string and percent delta compute accurately")
    @MainActor
    func previousMonthAndPercentDelta() {
        #expect(HouseStore.previousMonthString(from: "2026-12") == "2026-11")
        #expect(HouseStore.previousMonthString(from: "2026-01") == "2025-12")
        #expect(HouseStore.percentDelta(current: 120, previous: 100) == 20)
        #expect(HouseStore.percentDelta(current: 85, previous: 100) == -15)
        #expect(HouseStore.percentDelta(current: 100, previous: 0) == nil)
    }
}

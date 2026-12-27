import CryptoKit
import Foundation

struct LocalAccount: Codable, Sendable {
    let id: Int
    var name: String
    var email: String
    var salt: String
    var passwordHash: String

    static func makeSalt() -> String {
        var bytes = [UInt8](repeating: 0, count: 16)
        _ = SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes)
        return bytes.map { String(format: "%02x", $0) }.joined()
    }

    static func hashPassword(_ password: String, salt: String) -> String {
        let digest = SHA256.hash(data: Data((salt + password).utf8))
        return digest.map { String(format: "%02x", $0) }.joined()
    }
}

struct StoredFixedExpense: Codable, Sendable {
    let id: Int
    let listId: Int
    var name: String
    var category: String
    var amount: Double
    var billingDay: Int
    var billingMonth: Int? = nil
    var frequency: String
    var memberId: Int?
    var isShared: Bool
    var isLoan: Bool
    var startDate: String?
    var endDate: String?
    var totalAmount: Double?
    var remainingOverride: Double?
    var isActive: Bool
    var notes: String?
    var bank: String?
}

struct StoredVariableExpense: Codable, Sendable {
    let id: Int
    let listId: Int
    var title: String
    var amount: Double
    var category: String
    var date: String
    var merchant: String?
    var memberId: Int?
    var isShared: Bool
    var notes: String?
}

struct StoredIncome: Codable, Sendable {
    let id: Int
    let listId: Int
    var title: String
    var amount: Double
    var memberId: Int?
    var month: String
    var isRecurring: Bool
}

struct SharedListBundle: Codable, Sendable {
    var list: ExpenseList
    var fixedExpenses: [StoredFixedExpense]
    var expenses: [StoredVariableExpense]
    var incomes: [StoredIncome]
    var updatedAt: Date
    var ownerZoneName: String? = nil
}

struct LocalHogariaData: Codable, Sendable {
    var nextId: Int
    var accounts: [LocalAccount] = []
    var activeAccountId: Int? = nil
    var lists: [ExpenseList]
    var fixedExpenses: [StoredFixedExpense]
    var expenses: [StoredVariableExpense]
    var incomes: [StoredIncome]
    var updatedAt: Date = Date()

    init(
        nextId: Int = 10,
        accounts: [LocalAccount] = [],
        activeAccountId: Int? = nil,
        lists: [ExpenseList],
        fixedExpenses: [StoredFixedExpense],
        expenses: [StoredVariableExpense],
        incomes: [StoredIncome],
        updatedAt: Date = Date()
    ) {
        self.nextId = nextId
        self.accounts = accounts
        self.activeAccountId = activeAccountId
        self.lists = lists
        self.fixedExpenses = fixedExpenses
        self.expenses = expenses
        self.incomes = incomes
        self.updatedAt = updatedAt
    }

    enum CodingKeys: String, CodingKey {
        case nextId = "next_id"
        case accounts = "accounts"
        case activeAccountId = "active_account_id"
        case lists = "lists"
        case fixedExpenses = "fixed_expenses"
        case expenses = "expenses"
        case incomes = "incomes"
        case updatedAt = "updated_at"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        nextId = try container.decodeIfPresent(Int.self, forKey: .nextId) ?? 10
        accounts = try container.decodeIfPresent([LocalAccount].self, forKey: .accounts) ?? []
        activeAccountId = try container.decodeIfPresent(Int.self, forKey: .activeAccountId)
        lists = try container.decodeIfPresent([ExpenseList].self, forKey: .lists) ?? []
        fixedExpenses = try container.decodeIfPresent([StoredFixedExpense].self, forKey: .fixedExpenses) ?? []
        expenses = try container.decodeIfPresent([StoredVariableExpense].self, forKey: .expenses) ?? []
        incomes = try container.decodeIfPresent([StoredIncome].self, forKey: .incomes) ?? []
        updatedAt = try container.decodeIfPresent(Date.self, forKey: .updatedAt) ?? Date()
    }

    static func initial() -> LocalHogariaData {
        LocalHogariaData(
            nextId: 10,
            accounts: [],
            activeAccountId: nil,
            lists: [
                ExpenseList(id: 1, name: "Casa", kind: "casa", ownerId: 1, ownerName: "Local", inviteCode: "", role: "owner", members: nil),
                ExpenseList(id: 2, name: "Invernadero", kind: "invernadero", ownerId: 1, ownerName: "Local", inviteCode: "", role: "owner", members: nil)
            ],
            fixedExpenses: [],
            expenses: [],
            incomes: []
        )
    }
}

actor LocalHogariaVault {
    static let shared = LocalHogariaVault()

    private var fileURL: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        let dir = base.appendingPathComponent("Hogaria", isDirectory: true)
        if !FileManager.default.fileExists(atPath: dir.path) {
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir.appendingPathComponent("vault.json")
    }

    func load() -> LocalHogariaData {
        guard FileManager.default.fileExists(atPath: fileURL.path),
              let data = try? Data(contentsOf: fileURL),
              let decoded = try? JSONDecoder().decode(LocalHogariaData.self, from: data),
              !decoded.lists.isEmpty else {
            let initial = LocalHogariaData.initial()
            save(initial)
            return initial
        }
        return decoded
    }

    func save(_ vault: LocalHogariaData) {
        if let data = try? JSONEncoder().encode(vault) {
            try? data.write(to: fileURL, options: [.atomic])
        }
    }

    func reset() -> LocalHogariaData {
        let initial = LocalHogariaData.initial()
        save(initial)
        return initial
    }
}

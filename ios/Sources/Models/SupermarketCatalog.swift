import SwiftUI

struct SupermarketBrand: Identifiable, Hashable, Sendable {
    let id: String
    let name: String
    let domain: String
    let initials: String
    let colorHex: String
    let category: String
    var customLogoURL: String? = nil

    var resolvedLogoURL: URL? {
        if let customLogoURL {
            return URL(string: customLogoURL)
        }
        return URL(string: "https://www.google.com/s2/favicons?domain=\(domain)&sz=128")
    }
}

enum SupermarketCatalog {
    static let brands: [SupermarketBrand] = [
        SupermarketBrand(id: "mercadona", name: "Mercadona", domain: "mercadona.es", initials: "M", colorHex: "008A45", category: "supermercado"),
        SupermarketBrand(id: "carrefour", name: "Carrefour", domain: "carrefour.es", initials: "C", colorHex: "004E9E", category: "supermercado"),
        SupermarketBrand(id: "lidl", name: "Lidl", domain: "lidl.es", initials: "L", colorHex: "0050AA", category: "supermercado"),
        SupermarketBrand(id: "aldi", name: "Aldi", domain: "aldi.es", initials: "A", colorHex: "002D72", category: "supermercado"),
        SupermarketBrand(id: "dia", name: "Dia", domain: "dia.es", initials: "D", colorHex: "D91E2A", category: "supermercado"),
        SupermarketBrand(id: "alcampo", name: "Alcampo", domain: "alcampo.es", initials: "Al", colorHex: "E30613", category: "supermercado"),
        SupermarketBrand(id: "consum", name: "Consum", domain: "consum.es", initials: "Co", colorHex: "F36F21", category: "supermercado"),
        SupermarketBrand(id: "eroski", name: "Eroski", domain: "eroski.es", initials: "E", colorHex: "E3001B", category: "supermercado"),
        SupermarketBrand(id: "elcorteingles", name: "El Corte Inglés", domain: "elcorteingles.es", initials: "ECI", colorHex: "006847", category: "supermercado"),
        SupermarketBrand(id: "ahorramas", name: "Ahorramás", domain: "ahorramas.com", initials: "Ah", colorHex: "C8102E", category: "supermercado"),
    ]

    static let restaurantBrands: [SupermarketBrand] = [
        SupermarketBrand(id: "mcdonalds", name: "McDonald's", domain: "mcdonalds.es", initials: "M", colorHex: "DA291C", category: "restaurantes"),
        SupermarketBrand(id: "burgerking", name: "Burger King", domain: "burgerking.es", initials: "BK", colorHex: "D62300", category: "restaurantes"),
        SupermarketBrand(id: "fostershollywood", name: "Foster's Hollywood", domain: "fostershollywood.es", initials: "FH", colorHex: "B5121B", category: "restaurantes"),
        SupermarketBrand(id: "kfc", name: "KFC", domain: "kfc.es", initials: "KFC", colorHex: "E4002B", category: "restaurantes"),
        SupermarketBrand(id: "telepizza", name: "Telepizza", domain: "telepizza.es", initials: "TP", colorHex: "E31837", category: "restaurantes"),
        SupermarketBrand(id: "dominos", name: "Domino's", domain: "dominospizza.es", initials: "DP", colorHex: "006491", category: "restaurantes"),
        SupermarketBrand(id: "vips", name: "VIPS", domain: "vips.es", initials: "V", colorHex: "E4002B", category: "restaurantes"),
        SupermarketBrand(id: "ginos", name: "Ginos", domain: "ginos.es", initials: "G", colorHex: "1B5E20", category: "restaurantes"),
        SupermarketBrand(id: "goiko", name: "Goiko", domain: "goiko.com", initials: "GK", colorHex: "111111", category: "restaurantes"),
        SupermarketBrand(id: "starbucks", name: "Starbucks", domain: "starbucks.es", initials: "SB", colorHex: "00704A", category: "restaurantes"),
        SupermarketBrand(id: "tacobell", name: "Taco Bell", domain: "tacobell.com", initials: "TB", colorHex: "702082", category: "restaurantes"),
        SupermarketBrand(id: "popeyes", name: "Popeyes", domain: "popeyes.es", initials: "P", colorHex: "FF6600", category: "restaurantes"),
    ]

    static let bankBrands: [SupermarketBrand] = [
        SupermarketBrand(id: "bbva", name: "BBVA", domain: "bbva.es", initials: "BB", colorHex: "004481", category: "bancos"),
        SupermarketBrand(id: "cajamar", name: "Cajamar", domain: "cajamar.es", initials: "CM", colorHex: "006B3F", category: "bancos", customLogoURL: "https://www.cajamar.es/apple-touch-icon.png"),
        SupermarketBrand(id: "cajarural", name: "Caja Rural", domain: "grupocajarural.es", initials: "CR", colorHex: "007A33", category: "bancos"),
        SupermarketBrand(id: "santander", name: "Santander", domain: "bancosantander.es", initials: "SAN", colorHex: "EC0000", category: "bancos"),
        SupermarketBrand(id: "openbank", name: "Openbank", domain: "openbank.es", initials: "OB", colorHex: "00A9E0", category: "bancos"),
        SupermarketBrand(id: "abanca", name: "Abanca", domain: "abanca.com", initials: "AB", colorHex: "005596", category: "bancos"),
        SupermarketBrand(id: "caixabank", name: "CaixaBank", domain: "caixabank.es", initials: "CX", colorHex: "007EAE", category: "bancos"),
        SupermarketBrand(id: "imagin", name: "imagin", domain: "imagin.com", initials: "im", colorHex: "00D1B2", category: "bancos"),
        SupermarketBrand(id: "ing", name: "ING", domain: "ing.es", initials: "ING", colorHex: "FF6200", category: "bancos"),
        SupermarketBrand(id: "bankinter", name: "Bankinter", domain: "bankinter.com", initials: "BK", colorHex: "FF6600", category: "bancos"),
        SupermarketBrand(id: "myinvestor", name: "MyInvestor", domain: "myinvestor.es", initials: "MI", colorHex: "111827", category: "bancos"),
        SupermarketBrand(id: "traderepublic", name: "Trade Republic", domain: "traderepublic.com", initials: "TR", colorHex: "111111", category: "bancos"),
        SupermarketBrand(id: "revolut", name: "Revolut", domain: "revolut.com", initials: "R", colorHex: "0075EB", category: "bancos"),
        SupermarketBrand(id: "n26", name: "N26", domain: "n26.com", initials: "N26", colorHex: "36A18B", category: "bancos"),
        SupermarketBrand(id: "unicaja", name: "Unicaja", domain: "unicajabanco.es", initials: "UC", colorHex: "008542", category: "bancos"),
        SupermarketBrand(id: "deutschebank", name: "Deutsche Bank", domain: "db.com", initials: "DB", colorHex: "0018A8", category: "bancos"),
    ]

    static let subscriptionBrands: [SupermarketBrand] = [
    SupermarketBrand(id: "amazonprime", name: "Amazon Prime", domain: "amazon.es", initials: "AP", colorHex: "00A8E1", category: "suscripciones"),
    SupermarketBrand(id: "netflix", name: "Netflix", domain: "netflix.com", initials: "N", colorHex: "E50914", category: "suscripciones"),
    SupermarketBrand(id: "max", name: "HBO / Max", domain: "max.com", initials: "MAX", colorHex: "002BE7", category: "suscripciones"),
    SupermarketBrand(id: "disneyplus", name: "Disney+", domain: "disneyplus.com", initials: "D+", colorHex: "113CCF", category: "suscripciones"),
    SupermarketBrand(id: "spotify", name: "Spotify", domain: "spotify.com", initials: "S", colorHex: "1DB954", category: "suscripciones"),
    SupermarketBrand(id: "appleone", name: "Apple One", domain: "apple.com", initials: "A1", colorHex: "1D1D1F", category: "suscripciones"),
    SupermarketBrand(id: "youtube", name: "YouTube Premium", domain: "youtube.com", initials: "YT", colorHex: "FF0000", category: "suscripciones"),
    SupermarketBrand(id: "dazn", name: "DAZN", domain: "dazn.com", initials: "DZ", colorHex: "0C161C", category: "suscripciones"),
    SupermarketBrand(id: "movistarplus", name: "Movistar Plus+", domain: "movistarplus.es", initials: "M+", colorHex: "005C9E", category: "suscripciones"),
    SupermarketBrand(id: "psplus", name: "PlayStation Plus", domain: "playstation.com", initials: "PS", colorHex: "003791", category: "suscripciones"),
    SupermarketBrand(id: "gamepass", name: "Xbox Game Pass", domain: "xbox.com", initials: "GP", colorHex: "107C10", category: "suscripciones"),
    SupermarketBrand(id: "chatgpt", name: "ChatGPT Plus", domain: "chatgpt.com", initials: "AI", colorHex: "10A37F", category: "suscripciones"),
    SupermarketBrand(id: "gemini", name: "Gemini", domain: "gemini.google.com", initials: "GM", colorHex: "4285F4", category: "suscripciones"),
    SupermarketBrand(id: "claude", name: "Claude", domain: "claude.ai", initials: "CL", colorHex: "D97757", category: "suscripciones"),
]

    static let utilityBrands: [SupermarketBrand] = [
    SupermarketBrand(id: "iberdrola", name: "Iberdrola", domain: "iberdrola.es", initials: "IB", colorHex: "63A600", category: "suministros"),
    SupermarketBrand(id: "endesa", name: "Endesa", domain: "endesa.com", initials: "EN", colorHex: "0057B8", category: "suministros"),
    SupermarketBrand(id: "naturgy", name: "Naturgy", domain: "naturgy.es", initials: "NA", colorHex: "FF6600", category: "suministros"),
    SupermarketBrand(id: "repsol", name: "Repsol", domain: "repsol.es", initials: "RP", colorHex: "E65100", category: "suministros"),
    SupermarketBrand(id: "totalenergies", name: "TotalEnergies", domain: "totalenergies.es", initials: "TE", colorHex: "FF0000", category: "suministros"),
    SupermarketBrand(id: "octopus", name: "Octopus Energy", domain: "octopusenergy.es", initials: "OC", colorHex: "F050F8", category: "suministros"),
    SupermarketBrand(id: "bonpreu", name: "Bonpreu Energia", domain: "bonpreuesclat.cat", initials: "BP", colorHex: "E30613", category: "suministros"),
    SupermarketBrand(id: "holaluz", name: "Holaluz", domain: "holaluz.com", initials: "HL", colorHex: "FF006E", category: "suministros"),
    SupermarketBrand(id: "edp", name: "EDP", domain: "edp.com", initials: "EDP", colorHex: "EE1C25", category: "suministros"),
    SupermarketBrand(id: "pepeenergy", name: "Pepeenergy", domain: "pepeenergy.com", initials: "PE", colorHex: "D50032", category: "suministros"),
    SupermarketBrand(id: "lucera", name: "Lucera", domain: "lucera.es", initials: "LU", colorHex: "00B4D8", category: "suministros"),
    SupermarketBrand(id: "factorenergia", name: "Factor Energía", domain: "factorenergia.com", initials: "FE", colorHex: "008751", category: "suministros"),
]

    static let telecomBrands: [SupermarketBrand] = [
        SupermarketBrand(id: "movistar", name: "Movistar", domain: "movistar.es", initials: "MV", colorHex: "019DF4", category: "telecom"),
        SupermarketBrand(id: "orange", name: "Orange", domain: "orange.es", initials: "OR", colorHex: "FF7900", category: "telecom"),
        SupermarketBrand(id: "vodafone", name: "Vodafone", domain: "vodafone.es", initials: "VF", colorHex: "E60000", category: "telecom"),
        SupermarketBrand(id: "digi", name: "DIGI", domain: "digimobil.es", initials: "DG", colorHex: "0072CE", category: "telecom"),
        SupermarketBrand(id: "o2", name: "O2", domain: "o2online.es", initials: "O2", colorHex: "0019A5", category: "telecom"),
        SupermarketBrand(id: "pepephone", name: "Pepephone", domain: "pepephone.com", initials: "PP", colorHex: "E6001E", category: "telecom"),
        SupermarketBrand(id: "lowi", name: "Lowi", domain: "lowi.es", initials: "LW", colorHex: "00A99D", category: "telecom"),
        SupermarketBrand(id: "masmovil", name: "MásMóvil", domain: "masmovil.es", initials: "MM", colorHex: "FFD100", category: "telecom"),
        SupermarketBrand(id: "yoigo", name: "Yoigo", domain: "yoigo.com", initials: "YG", colorHex: "FF0066", category: "telecom"),
        SupermarketBrand(id: "jazztel", name: "Jazztel", domain: "jazztel.com", initials: "JZ", colorHex: "0099FF", category: "telecom"),
        SupermarketBrand(id: "simyo", name: "Simyo", domain: "simyo.es", initials: "SY", colorHex: "FF6600", category: "telecom"),
        SupermarketBrand(id: "finetwork", name: "Finetwork", domain: "finetwork.com", initials: "FN", colorHex: "5A2D82", category: "telecom"),
    ]

static let allBrands: [SupermarketBrand] = brands + restaurantBrands + bankBrands + subscriptionBrands + utilityBrands + telecomBrands

    static func brands(for category: String) -> [SupermarketBrand] {
        if category == "hipoteca" || category == "prestamo" || category == "bancos" {
            return bankBrands
        }
        if category == "suscripciones" {
            return subscriptionBrands
        }
        if category == "telecom" {
            return telecomBrands
        }
        return allBrands.filter { $0.category == category }
    }

    static func brand(for merchantOrTitle: String?) -> SupermarketBrand? {
        guard let value = merchantOrTitle else { return nil }

        // First match: id == value.lowercased()
        if let brand = allBrands.first(where: { $0.id == value.lowercased() }) {
            return brand
        }

        // Else match case- and diacritic-insensitively
        // Special match: "hbo" -> "max"
        if value.localizedStandardContains("hbo") {
            return allBrands.first { $0.id == "max" || $0.name.localizedStandardContains("hbo") || $0.name.localizedStandardContains("max") }
        }

        // Special match: "bonpreu" -> "Bonpreu Energia", "octopus" -> "Octopus Energy"
        if value.localizedStandardContains("bonpreu") {
            return allBrands.first { $0.id == "bonpreu" || $0.name.localizedStandardContains("bonpreu") }
        }
        if value.localizedStandardContains("octopus") {
            return allBrands.first { $0.id == "octopus" || $0.name.localizedStandardContains("octopus") }
        }

        return allBrands.first { value.localizedStandardContains($0.name) }
    }
}

// MARK: - SupermarketLogoView

struct SupermarketLogoView: View {
    let brand: SupermarketBrand
    var size: CGFloat = 38

    var body: some View {
        AsyncImage(url: brand.resolvedLogoURL) { phase in
            switch phase {
            case .success(let image):
                image
                    .resizable()
                    .scaledToFit()
                    .padding(size * 0.14)
                    .frame(width: size, height: size)
                    .background(Color.white, in: RoundedRectangle(cornerRadius: size * 0.24, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: size * 0.24, style: .continuous)
                            .stroke(Color.primary.opacity(0.10), lineWidth: 1)
                    )
            case .failure, .empty:
                fallbackBadge
            @unknown default:
                fallbackBadge
            }
        }
        .frame(width: size, height: size)
    }

    private var fallbackBadge: some View {
        RoundedRectangle(cornerRadius: size * 0.24, style: .continuous)
            .fill(Color(hex: brand.colorHex))
            .overlay(
                Text(brand.initials)
                    .font(.system(size: size * 0.36, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
            )
            .overlay(
                RoundedRectangle(cornerRadius: size * 0.24, style: .continuous)
                    .stroke(Color.white.opacity(0.25), lineWidth: 1)
            )
    }
}

struct BrandPickerStrip: View {
    let brands: [SupermarketBrand]
    @Binding var selectedBrandId: String?
    var onSelectBrand: (SupermarketBrand) -> Void
    var onClearBrand: () -> Void

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(brands) { brand in
                    let isSelected = selectedBrandId == brand.id
                    Button {
                        selectedBrandId = brand.id
                        onSelectBrand(brand)
                    } label: {
                        VStack(spacing: 6) {
                            SupermarketLogoView(brand: brand, size: 46)
                            Text(brand.name)
                                .font(.caption2.weight(isSelected ? .bold : .medium))
                                .foregroundStyle(isSelected ? Color.accentColor : Color.primary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                        }
                        .frame(width: 78, height: 80)
                        .padding(.horizontal, 4)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(isSelected ? Color.accentColor.opacity(0.14) : Color(uiColor: .secondarySystemGroupedBackground))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .stroke(isSelected ? Color.accentColor : Color.primary.opacity(0.08), lineWidth: isSelected ? 2 : 1)
                        )
                        .overlay(alignment: .topTrailing) {
                            if isSelected {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.caption)
                                    .foregroundStyle(Color.accentColor)
                                    .background(Circle().fill(Color(uiColor: .systemBackground)))
                                    .offset(x: -4, y: 4)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }

                let isOtherSelected = selectedBrandId == nil
                Button {
                    selectedBrandId = nil
                    onClearBrand()
                } label: {
                    VStack(spacing: 6) {
                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                            .fill(Color.secondary.opacity(0.12))
                            .frame(width: 46, height: 46)
                            .overlay(
                                Image(systemName: "ellipsis")
                                    .font(.title3.weight(.semibold))
                                    .foregroundStyle(.secondary)
                            )
                        Text("Otro")
                            .font(.caption2.weight(isOtherSelected ? .bold : .medium))
                            .foregroundStyle(isOtherSelected ? Color.accentColor : Color.secondary)
                    }
                    .frame(width: 78, height: 80)
                    .padding(.horizontal, 4)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(isOtherSelected ? Color.accentColor.opacity(0.10) : Color(uiColor: .secondarySystemGroupedBackground))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(isOtherSelected ? Color.accentColor : Color.primary.opacity(0.08), lineWidth: isOtherSelected ? 1.5 : 1)
                    )
                }
                .buttonStyle(.plain)
            }
            .padding(.vertical, 4)
        }
        .listRowInsets(EdgeInsets(top: 8, leading: 12, bottom: 8, trailing: 12))
    }
}

// Helper to parse hex color from string
private struct ColorHex: View {
    let hex: String

    var body: some View {
        Color(hex: hex)
    }
}

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: .alphanumerics)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (r, g, b) = (int >> 8, int >> 4 & 0xF, int & 0xF)
            a = 255
        case 6: // RGB (24-bit)
            (r, g, b) = (int >> 16, int >> 8 & 0xFF, int & 0xFF)
            a = 255
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (1, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

private struct WhiteRoundedRectangle: View {
    let size: CGFloat

    var body: some View {
        RoundedRectangle(cornerRadius: size * 0.26)
            .fill(Color.white)
            .overlay(
                RoundedRectangle(cornerRadius: size * 0.26)
                    .stroke(Color.gray.opacity(0.3), lineWidth: 1)
            )
    }
}
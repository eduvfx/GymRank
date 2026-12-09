import Foundation

enum Idioma: String, CaseIterable, Identifiable {
    case pt, en

    var id: String { rawValue }

    var nome: String {
        switch self {
        case .pt: return "Português"
        case .en: return "English"
        }
    }
}

enum Textos {
    static var idioma: Idioma {
        Idioma(rawValue: UserDefaults.standard.string(forKey: "idioma") ?? "pt") ?? .pt
    }

    static var ingles: Bool { idioma == .en }

    static func t(_ pt: String, _ en: String) -> String {
        ingles ? en : pt
    }
}

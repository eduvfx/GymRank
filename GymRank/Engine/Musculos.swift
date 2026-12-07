import Foundation

enum Muscle: String, Codable, CaseIterable, Identifiable, Hashable {
    case upperChest, lowerChest
    case traps, lats, upperBack, lowerBack
    case rearDelt, frontDelt, sideDelt
    case biceps, triceps, forearm
    case abs, obliques
    case quads, hamstrings, adductors, abductors, calves, glutes
    case outros

    var id: String { rawValue }

    var nome: String {
        switch self {
        case .upperChest: return Textos.t("Peito superior", "Upper chest")
        case .lowerChest: return Textos.t("Peito inferior", "Lower chest")
        case .traps: return Textos.t("Trapézios", "Traps")
        case .lats: return Textos.t("Dorsal", "Lats")
        case .upperBack: return Textos.t("Costas superior", "Upper back")
        case .lowerBack: return Textos.t("Lombar", "Lower back")
        case .rearDelt: return Textos.t("Deltoide posterior", "Rear delts")
        case .frontDelt: return Textos.t("Deltoide anterior", "Front delts")
        case .sideDelt: return Textos.t("Deltoide lateral", "Side delts")
        case .biceps: return Textos.t("Bíceps", "Biceps")
        case .triceps: return Textos.t("Tríceps", "Triceps")
        case .forearm: return Textos.t("Antebraço", "Forearms")
        case .abs: return Textos.t("Abdominais", "Abs")
        case .obliques: return Textos.t("Oblíquos", "Obliques")
        case .quads: return Textos.t("Quadricípetes", "Quads")
        case .hamstrings: return Textos.t("Isquiotibiais", "Hamstrings")
        case .adductors: return Textos.t("Adutores", "Adductors")
        case .abductors: return Textos.t("Abdutores", "Abductors")
        case .calves: return Textos.t("Gémeos", "Calves")
        case .glutes: return Textos.t("Glúteos", "Glutes")
        case .outros: return Textos.t("Outros", "Other")
        }
    }

    var grupo: BodyPart {
        switch self {
        case .upperChest, .lowerChest: return .chest
        case .traps, .lats, .upperBack, .lowerBack: return .back
        case .rearDelt, .frontDelt, .sideDelt: return .shoulders
        case .biceps, .triceps, .forearm: return .arms
        case .abs, .obliques: return .core
        case .outros: return .outros
        default: return .legs
        }
    }

    static func doGrupo(_ parte: BodyPart) -> [Muscle] {
        allCases.filter { $0.grupo == parte }
    }
}

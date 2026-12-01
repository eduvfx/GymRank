import Foundation

enum Muscle: String, Codable, CaseIterable, Identifiable, Hashable {
    case upperChest, lowerChest
    case traps, lats, upperBack, lowerBack
    case rearDelt, frontDelt, sideDelt
    case biceps, triceps, forearm
    case abs, obliques
    case quads, hamstrings, adductors, abductors, calves, glutes

    var id: String { rawValue }

    var nome: String {
        switch self {
        case .upperChest: return "Peito superior"
        case .lowerChest: return "Peito inferior"
        case .traps: return "Trapézios"
        case .lats: return "Dorsal"
        case .upperBack: return "Costas superior"
        case .lowerBack: return "Lombar"
        case .rearDelt: return "Deltoide posterior"
        case .frontDelt: return "Deltoide anterior"
        case .sideDelt: return "Deltoide lateral"
        case .biceps: return "Bíceps"
        case .triceps: return "Tríceps"
        case .forearm: return "Antebraço"
        case .abs: return "Abdominais"
        case .obliques: return "Oblíquos"
        case .quads: return "Quadricípetes"
        case .hamstrings: return "Isquiotibiais"
        case .adductors: return "Adutores"
        case .abductors: return "Abdutores"
        case .calves: return "Gémeos"
        case .glutes: return "Glúteos"
        }
    }

    var grupo: BodyPart {
        switch self {
        case .upperChest, .lowerChest: return .chest
        case .traps, .lats, .upperBack, .lowerBack: return .back
        case .rearDelt, .frontDelt, .sideDelt: return .shoulders
        case .biceps, .triceps, .forearm: return .arms
        case .abs, .obliques: return .core
        default: return .legs
        }
    }

    static func doGrupo(_ parte: BodyPart) -> [Muscle] {
        allCases.filter { $0.grupo == parte }
    }
}

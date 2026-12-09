//
//  RankEngine.swift
//  GymRank
//
//  Motor de ranks. A escada tem 22 níveis:
//    • Bronze 1-3 · Prata 1-3 · Ouro 1-3 · Platina 1-3 · Diamante 1-3 · Campeão 1-3 · Titã 1-3
//    • Olympia — nível único, sem divisões, com um sistema de PONTOS INFINITOS
//      (quanto mais levanta acima do limiar de Elite, mais pontos acumula, sem tecto).
//
//  Código puro, sem SwiftData nem SwiftUI, para poder ser testado com os valores reais.
//

import Foundation

// MARK: - Tipos base

enum Sex: String, Codable, CaseIterable, Identifiable {
    case masculino
    case feminino
    var id: String { rawValue }
    var nome: String { self == .masculino ? "Masculino" : "Feminino" }
}

enum BodyPart: String, Codable, CaseIterable, Identifiable {
    case chest, back, shoulders, arms, legs, core, outros

    var id: String { rawValue }

    var nome: String {
        switch self {
        case .chest: return Textos.t("Peito", "Chest")
        case .back: return Textos.t("Costas", "Back")
        case .shoulders: return Textos.t("Ombros", "Shoulders")
        case .arms: return Textos.t("Braços", "Arms")
        case .legs: return Textos.t("Pernas", "Legs")
        case .core: return Textos.t("Abdominais", "Core")
        case .outros: return Textos.t("Outros", "Other")
        }
    }
}

/// Os oito ranks. Os sete primeiros têm três divisões; o Olympia é um nível único.
enum Rank: Int, Codable, CaseIterable, Comparable, Identifiable {
    case bronze = 0
    case prata
    case ouro
    case platina
    case diamante
    case campeao
    case tita
    case olympia

    var id: Int { rawValue }

    var nome: String {
        switch self {
        case .bronze: return "Bronze"
        case .prata: return "Prata"
        case .ouro: return "Ouro"
        case .platina: return "Platina"
        case .diamante: return "Diamante"
        case .campeao: return "Campeão"
        case .tita: return "Titã"
        case .olympia: return "Olympia"
        }
    }

    var chave: String {
        switch self {
        case .bronze: return "bronze"
        case .prata: return "prata"
        case .ouro: return "ouro"
        case .platina: return "platina"
        case .diamante: return "diamante"
        case .campeao: return "campeao"
        case .tita: return "tita"
        case .olympia: return "olympia"
        }
    }

    var simbolo: String {
        switch self {
        case .bronze: return "medal.fill"
        case .prata: return "seal.fill"
        case .ouro: return "rosette"
        case .platina: return "shield.lefthalf.filled"
        case .diamante: return "diamond.fill"
        case .campeao: return "trophy.fill"
        case .tita: return "crown.fill"
        case .olympia: return "flame.fill"
        }
    }

    var hex: String {
        switch self {
        case .bronze: return "CD7F32"
        case .prata: return "BFC7CE"
        case .ouro: return "F5C518"
        case .platina: return "8FE3E8"
        case .diamante: return "6C8FE6"
        case .campeao: return "CC6BE8"
        case .tita: return "E23B4E"
        case .olympia: return "F2F4F8"
        }
    }

    /// Quantas divisões este rank tem (Olympia: 1).
    var divisoes: Int { self == .olympia ? 1 : 3 }

    /// Percentil publicado a que corresponde o início deste rank.
    var percentil: String {
        switch self {
        case .bronze: return "abaixo de 5%"
        case .prata: return "mais forte que 5%"
        case .ouro: return "mais forte que 20%"
        case .platina: return "mais forte que 35% (ponto médio)"
        case .diamante: return "mais forte que 50%"
        case .campeao: return "mais forte que 65% (ponto médio)"
        case .tita: return "mais forte que 80%"
        case .olympia: return "mais forte que 95% (Elite) — sem tecto"
        }
    }

    static func < (lhs: Rank, rhs: Rank) -> Bool { lhs.rawValue < rhs.rawValue }
}

/// Posição na escada: rank + divisão. São 22 níveis (21 divisões + Olympia).
struct RankPosition: Equatable, Comparable, Codable, Identifiable {
    let rank: Rank
    /// 1...3 nos sete primeiros ranks; 1 no Olympia.
    let division: Int

    var id: Int { index }

    /// 0...21
    var index: Int {
        if rank == .olympia { return RankPosition.total - 1 }
        return rank.rawValue * 3 + (division - 1)
    }

    /// "Diamante 2" ou apenas "Olympia".
    var nome: String { rank == .olympia ? "Olympia" : "\(rank.nome) \(division)" }

    var color: String { rank.hex }
    var isOlympia: Bool { rank == .olympia }

    static let total = 22

    static func from(index: Int) -> RankPosition {
        let i = max(0, min(RankPosition.total - 1, index))
        if i >= 21 { return RankPosition(rank: .olympia, division: 1) }
        return RankPosition(rank: Rank(rawValue: i / 3) ?? .bronze, division: i % 3 + 1)
    }

    static func < (lhs: RankPosition, rhs: RankPosition) -> Bool { lhs.index < rhs.index }

    var proximo: RankPosition? {
        index + 1 < RankPosition.total ? RankPosition.from(index: index + 1) : nil
    }
}

// MARK: - Limiares

/// Escada de 22 níveis já ajustada a um utilizador concreto.
struct RankThresholds: Equatable {
    /// Limite inferior de cada um dos 22 níveis (cuts[0] = 0, no Bronze 1).
    /// cuts[21] é a entrada no Olympia.
    let cuts: [Double]

    var isEmpty: Bool { cuts.count != RankPosition.total }
    var olympiaEntry: Double { cuts.last ?? 0 }

    func position(forUMRM value: Double) -> RankPosition {
        guard !isEmpty else { return RankPosition(rank: .bronze, division: 1) }
        var idx = 0
        for (i, cut) in cuts.enumerated() where value >= cut { idx = i }
        return RankPosition.from(index: idx)
    }

    /// Progresso 0...1 dentro do nível actual. No Olympia devolve 0 (o progresso é por pontos).
    func progress(forUMRM value: Double, position: RankPosition) -> Double {
        guard !isEmpty, !position.isOlympia, position.index < cuts.count - 1 else { return 0 }
        let lo = cuts[position.index]
        let hi = cuts[position.index + 1]
        guard hi > lo else { return 1 }
        return max(0, min(1, (value - lo) / (hi - lo)))
    }

    /// Pontos infinitos do Olympia: 1000 pontos na entrada e mais 1000 por cada vez
    /// que o levantamento duplica o limiar de entrada. Sem tecto.
    func olympiaPoints(forUMRM value: Double) -> Int {
        guard olympiaEntry > 0 else { return 0 }
        return max(1000, Int((value / olympiaEntry) * 1000))
    }

    /// LP do Olympia na mesma escala dos outros ranks: 0 ao entrar, 99 ao duplicar
    /// o limiar de entrada. Sem tecto, porque a escada continua a subir.
    func olympiaLP(forUMRM value: Double) -> Int {
        guard olympiaEntry > 0, value > olympiaEntry else { return 0 }
        return min(999, Int((99 * log2(value / olympiaEntry)).rounded()))
    }

    /// Pontuação contínua usada para agregar:
    /// 0...21 nos níveis normais; a partir do Olympia cresce sem tecto (21 + excesso).
    func score(forUMRM value: Double) -> Double {
        let p = position(forUMRM: value)
        if p.isOlympia {
            return 21 + Double(olympiaLP(forUMRM: value)) / 99
        }
        return Double(p.index) + progress(forUMRM: value, position: p)
    }

    /// Quanto falta, em kg, para o nível seguinte; nil no Olympia (é por pontos).
    func kilosToNext(value: Double) -> (next: RankPosition, falta: Double)? {
        let p = position(forUMRM: value)
        guard let next = p.proximo, next.index < cuts.count else { return nil }
        return (next, max(0, ((cuts[next.index] - value) * 10).rounded() / 10))
    }

    /// Quanto falta, em pontos, para o próximo marco do Olympia (múltiplos de 1000).
    func pontosParaProximoMarco(value: Double) -> Int {
        let pontos = olympiaPoints(forUMRM: value)
        let marco = ((pontos / 1000) + 1) * 1000
        return marco - pontos
    }
}

// MARK: - Motor

enum RankEngine {

    /// Coeficiente por faixa etária (modelo da aplicação, documentado no relatório).
    static func ageFactor(_ idade: Int) -> Double {
        switch idade {
        case ..<18: return 0.90
        case 18...24: return 0.95
        case 25...34: return 1.00
        case 35...44: return 0.95
        case 45...54: return 0.88
        case 55...64: return 0.78
        default: return 0.65
        }
    }

    /// Factor de escala por peso corporal: (peso / pesoDeReferência)^expoente.
    static func weightFactor(pesoKg: Double, sexo: Sex, exp: Double) -> Double {
        let ref = sexo == .masculino ? StandardsData.maleReferenceWeight : StandardsData.femaleReferenceWeight
        guard pesoKg > 0, ref > 0 else { return 1 }
        return pow(pesoKg / ref, exp)
    }

    /// Limites de início dos oito ranks (Bronze...Olympia), ajustados ao peso e à idade.
    static func rankBoundaries(entry: StandardEntry, sexo: Sex, pesoKg: Double, idade: Int) -> [Double]? {
        let published = sexo == .masculino ? entry.male : entry.female
        let base = published.contains(where: { $0 > 0 }) ? published : entry.male
        guard base.count == 5, base.allSatisfy({ $0 > 0 }) else { return nil }
        let nov = base[0], beg = base[1], inter = base[2], adv = base[3], eli = base[4]
        let raw = [0.0, nov, beg, (beg + inter) / 2, inter + (adv - inter) * 0.69, adv, (adv + eli) / 2, eli]
        let factor = weightFactor(pesoKg: pesoKg, sexo: sexo, exp: entry.exp) * ageFactor(idade) * descontoRanks
        let acrescimo = pesoKg * entry.fracao
        return raw.map { ((($0 * factor) + acrescimo) * 10).rounded() / 10 }
    }

    /// Carga total levantada: no peso corporal conta o peso do utilizador
    /// vezes a fracção do movimento, mais o peso adicional (0 se não houver).
    static func cargaTotal(pesoAdicional: Double, pesoCorporal: Double, fracao: Double) -> Double {
        max(0, pesoAdicional) + max(0, pesoCorporal) * max(0, fracao)
    }

    /// Escada de 22 níveis: três divisões em cada um dos sete primeiros ranks
    /// e o Olympia como nível único (aberto, por pontos).
    static func thresholds(entry: StandardEntry, sexo: Sex, pesoKg: Double, idade: Int) -> RankThresholds {
        guard let bounds = rankBoundaries(entry: entry, sexo: sexo, pesoKg: pesoKg, idade: idade),
              bounds.count == 8 else {
            return RankThresholds(cuts: [])
        }
        var cuts: [Double] = []
        for rankIndex in 0..<7 {
            let lo = bounds[rankIndex]
            let hi = bounds[rankIndex + 1]
            let passo = (hi - lo) / 3
            for divisao in 0..<3 {
                cuts.append(((lo + passo * Double(divisao)) * 10).rounded() / 10)
            }
        }
        cuts.append(bounds[7])          // entrada no Olympia (limiar de Elite)
        return RankThresholds(cuts: cuts)
    }

    /// 1RM estimado por Epley: peso × (1 + reps/30).
    /// Repartição dos jogadores por nível, ao estilo do Rocket League (doubles):
    /// percentagem de utilizadores que estão NESTE nível ou acima.
    static let distribuicao: [Double] = [
        100.000, 97.722, 95.881,
        93.035, 88.748, 82.850,
        75.325, 66.217, 56.694,
        47.464, 38.535, 31.165,
        25.051, 17.980, 12.760,
        8.877, 4.613, 2.417,
        1.203, 0.410, 0.120,
        0.038
    ]

    static func percentil(for position: RankPosition, progress: Double) -> Double {
        let indice = min(max(0, position.index), distribuicao.count - 1)
        let atual = distribuicao[indice]
        guard indice + 1 < distribuicao.count else { return atual }
        let seguinte = distribuicao[indice + 1]
        let fracao = min(1, max(0, progress))
        return atual + (seguinte - atual) * fracao
    }

    static func percentilTexto(_ valor: Double) -> String {
        if valor >= 10 { return String(format: "%.0f", valor) }
        if valor >= 1 { return String(format: "%.1f", valor) }
        return String(format: "%.2f", valor)
    }

    static func oneRepMax(pesoKg: Double, reps: Int) -> Double {
        guard reps > 0 else { return 0 }
        if reps == 1 { return pesoKg }
        let value = pesoKg * (1 + Double(reps) / 30.0)
        return (value * 10).rounded() / 10
    }

    /// Média de pontuações (0...21 nos níveis normais; sem tecto a partir do Olympia).
    static func averageScore(_ scores: [Double]) -> Double? {
        guard !scores.isEmpty else { return nil }
        return scores.reduce(0, +) / Double(scores.count)
    }

    /// Desconto aplicado aos limiares publicados, para os ranks subirem um pouco
    /// em todos os exercícios. O rank geral continua a ser a média dos músculos.
    static let descontoRanks: Double = 0.9226

    static func position(forScore score: Double) -> RankPosition {
        if score >= 21 { return RankPosition(rank: .olympia, division: 1) }
        return RankPosition.from(index: Int(floor(max(0, score))))
    }

    /// Progresso dentro do nível correspondente a uma pontuação agregada.
    static func progress(forScore score: Double) -> Double {
        if score >= 21 { return 0 }
        return max(0, min(1, score - floor(score)))
    }

    /// Pontos agregados quando o resultado é Olympia (média do excesso sobre 21 × 1000).
    static func aggregatePoints(forScore score: Double) -> Int {
        guard score >= 21 else { return 0 }
        return Int(1000 + (score - 21) * 1000)
    }

    /// Falta (em kg) para o próximo nível; nil no Olympia.
    static func kilosToNextLevel(value: Double, thresholds: RankThresholds) -> (next: RankPosition, falta: Double)? {
        thresholds.kilosToNext(value: value)
    }
}


enum ExerciciosEstimados {
    static let slugs: Set<String> = [
        "incline-iso-lateral-press",
        "single-leg-extension",
        "single-leg-lying-curl",
        "single-leg-seated-curl",
        "cable-wrist-curl",
        "cable-reverse-wrist-curl",
        "low-cable-crossover",
        "hack-squat-calf-raise",
        "neutral-grip-lat-pulldown",
    ]

    static func contem(_ slug: String) -> Bool { slugs.contains(slug) }
}


enum PostoMundial {
    private static let tabelas: [String: (mundo: [(Double, Double)], pt: [(Double, Double)])] = [
        "bench-press": (
            [(1.0, 2345849), (1.1, 2207292), (1.2, 2026135), (1.3, 1800394),
             (1.4, 1545741), (1.5, 1279403), (1.6, 1013397), (1.7, 775294),
             (1.8, 573622), (1.9, 414262), (2.0, 296721), (2.1, 206606),
             (2.2, 144919), (2.4, 70987)],
            [(1.2, 1409), (1.4, 1084), (1.6, 705), (1.8, 399),
             (2.0, 224), (2.2, 118), (2.4, 60), (2.6, 15), (2.8, 4)]
        ),
        "squat": (
            [(1.0, 791655), (1.2, 779358), (1.4, 755057), (1.6, 710241),
             (1.8, 635722), (2.0, 527424), (2.2, 393112), (2.4, 259919),
             (2.6, 151388), (2.8, 77603), (3.0, 35151), (3.2, 14120)],
            [(1.0, 1024), (1.2, 1017), (1.4, 1002), (1.6, 974),
             (1.8, 921), (2.0, 807), (2.2, 642), (2.4, 440),
             (2.6, 272), (2.8, 146), (3.0, 82), (3.2, 37)]
        ),
        "deadlift": (
            [(1.0, 949375), (1.2, 943701), (1.4, 931798), (1.6, 908718),
             (1.8, 866579), (2.0, 797324), (2.2, 693575), (2.4, 560083),
             (2.6, 410668), (2.8, 272799), (3.0, 164098), (3.2, 88198)],
            [(1.0, 1176), (1.2, 1172), (1.4, 1167), (1.6, 1159),
             (1.8, 1145), (2.0, 1099), (2.2, 999), (2.4, 869),
             (2.6, 686), (2.8, 487), (3.0, 300), (3.2, 183)]
        ),
    ]

    static func tem(_ chave: String) -> Bool { tabelas[chave] != nil }

    private static func interpolar(_ tabela: [(Double, Double)], _ razao: Double) -> Double {
        if tabela.isEmpty { return 0 }
        if razao <= tabela.first!.0 { return tabela.first!.1 }
        if razao >= tabela.last!.0 {
            let (rx, ry) = tabela.last!
            let (px, py) = tabela[tabela.count - 2]
            let declive = (log(ry) - log(py)) / (rx - px)
            return max(1, exp(log(ry) + declive * (razao - rx)))
        }
        for i in 0..<(tabela.count - 1) {
            let (x0, y0) = tabela[i]
            let (x1, y1) = tabela[i + 1]
            if razao >= x0 && razao <= x1 {
                let t = (razao - x0) / (x1 - x0)
                return exp(log(y0) + t * (log(y1) - log(y0)))
            }
        }
        return tabela.last!.1
    }

    static func posto(exercicio: String, umRM: Double, pesoKg: Double) -> (pt: Int, mundo: Int)? {
        guard pesoKg > 0, umRM > 0, let tabela = tabelas[exercicio] else { return nil }
        let razao = umRM / pesoKg
        return (Int(interpolar(tabela.pt, razao).rounded()),
                Int(interpolar(tabela.mundo, razao).rounded()))
    }
}

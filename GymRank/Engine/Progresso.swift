import Foundation

struct EvolucaoDia: Identifiable {
    let data: Date
    let pontuacao: Double
    var id: Date { data }
}

struct ContagemRank: Identifiable {
    let rank: Rank
    let quantidade: Int
    var id: Int { rank.rawValue }
}

enum Progresso {

    static func lp(progresso: Double) -> Int {
        min(99, max(0, Int((progresso * 100).rounded())))
    }

    static func diasComTreino(_ sets: [WorkoutSet]) -> Set<Date> {
        let calendario = Calendar.current
        return Set(sets.map { calendario.startOfDay(for: $0.data) })
    }

    static func streak(_ sets: [WorkoutSet]) -> Int {
        let calendario = Calendar.current
        let dias = diasComTreino(sets).sorted()
        guard let ultimo = dias.last else { return 0 }
        let hoje = calendario.startOfDay(for: Date())
        let diasDesdeUltimo = calendario.dateComponents([.day], from: ultimo, to: hoje).day ?? 0
        if diasDesdeUltimo >= 3 { return 0 }

        var corrente = 1
        var anterior = ultimo
        for dia in dias.dropLast().reversed() {
            let salto = calendario.dateComponents([.day], from: dia, to: anterior).day ?? 0
            if salto == 1 {
                corrente += 1
                anterior = dia
            } else {
                break
            }
        }
        return corrente
    }

    static func treinouHoje(_ sets: [WorkoutSet]) -> Bool {
        let calendario = Calendar.current
        return diasComTreino(sets).contains(calendario.startOfDay(for: Date()))
    }

    static func evolucao(profile: UserProfile, sets: [WorkoutSet], exercises: [Exercise]) -> [EvolucaoDia] {
        let calendario = Calendar.current
        let dias = diasComTreino(sets).sorted()
        guard !dias.isEmpty else { return [] }
        var acumuladas: [WorkoutSet] = []
        var resultado: [EvolucaoDia] = []
        for dia in dias {
            let doDia = sets.filter { calendario.isDate($0.data, inSameDayAs: dia) }
            acumuladas.append(contentsOf: doDia)
            let resumo = RankSummary.compute(profile: profile, sets: acumuladas, exercises: exercises)
            if let score = resumo.overall {
                resultado.append(EvolucaoDia(data: dia, pontuacao: score))
            }
        }
        return resultado
    }

    static func contagemPorRank(_ resumo: RankSummary) -> [ContagemRank] {
        Rank.allCases.map { rank in
            ContagemRank(rank: rank, quantidade: resumo.exercises.filter { $0.position.rank == rank }.count)
        }
    }
}

//
//  RankComputation.swift
//  GymRank
//
//  Agrega os registos em posições da escada de 22 níveis:
//  por exercício, por parte do corpo e geral.
//

import Foundation
import SwiftData

struct ExerciseRank: Identifiable {
    let id: String
    let exercise: Exercise
    let bestUMRM: Double
    let position: RankPosition
    let progress: Double
    let thresholds: RankThresholds
    let lastDate: Date?

    /// Pontos do Olympia (0 nos outros níveis).
    var olympiaPoints: Int { position.isOlympia ? thresholds.olympiaPoints(forUMRM: bestUMRM) : 0 }

    /// LP na mesma escala dos outros ranks: 0...99 em cada nível, sem tecto no Olympia.
    var lp: Int {
        position.isOlympia ? thresholds.olympiaLP(forUMRM: bestUMRM)
                           : min(99, max(0, Int((progress * 100).rounded())))
    }

    /// Pontuação contínua: 0...21 nos níveis normais, sem tecto no Olympia.
    var pontuacaoFixa: Double? = nil

    var score: Double {
        if let pontuacaoFixa { return pontuacaoFixa }
        return position.isOlympia ? 21 + Double(thresholds.olympiaLP(forUMRM: bestUMRM)) / 99
                                  : Double(position.index) + progress
    }

    var next: (next: RankPosition, falta: Double)? { thresholds.kilosToNext(value: bestUMRM) }
}

struct MuscleRank: Identifiable {
    let muscle: Muscle
    let score: Double?
    var lpMedio: Int? = nil

    var id: String { muscle.rawValue }
    var position: RankPosition? { score.map { RankEngine.position(forScore: $0) } }
    var progress: Double? { score.map { RankEngine.progress(forScore: $0) } }
    var olympiaPoints: Int? {
        guard let score, score >= 21 else { return nil }
        return RankEngine.aggregatePoints(forScore: score)
    }
    var lp: Int? {
        guard let score else { return nil }
        if score >= 21 { return Int(((score - 21) * 99).rounded()) }
        return min(99, max(0, Int((RankEngine.progress(forScore: score) * 100).rounded())))
    }
    var hasData: Bool { score != nil }
}

struct BodyPartRank: Identifiable {
    let part: BodyPart
    let score: Double?
    var lpMedio: Int? = nil

    var id: String { part.rawValue }
    var position: RankPosition? { score.map { RankEngine.position(forScore: $0) } }
    var progress: Double? { score.map { RankEngine.progress(forScore: $0) } }
    var olympiaPoints: Int? {
        guard let score, score >= 21 else { return nil }
        return RankEngine.aggregatePoints(forScore: score)
    }
    var lp: Int? {
        guard let score else { return nil }
        if score >= 21 { return Int(((score - 21) * 99).rounded()) }
        return min(99, max(0, Int((RankEngine.progress(forScore: score) * 100).rounded())))
    }
    var hasData: Bool { score != nil }
}

enum SnapshotRank {
    static func pontuacao(pesoKg: Double, reps: Int, entry: StandardEntry,
                          perfil: UserProfile) -> Double? {
        let lim = RankEngine.thresholds(entry: entry, sexo: perfil.sexo,
                                        pesoKg: perfil.pesoKg, idade: perfil.idade)
        guard !lim.isEmpty else { return nil }
        let um = RankEngine.oneRepMax(pesoKg: pesoKg + perfil.pesoKg * entry.fracao, reps: reps)
        let pos = lim.position(forUMRM: um)
        return pos.isOlympia ? 21 + Double(lim.olympiaLP(forUMRM: um)) / 99
                             : Double(pos.index) + lim.progress(forUMRM: um, position: pos)
    }
}

struct RankSummary {
    let profile: UserProfile
    let exercises: [ExerciseRank]
    let muscles: [MuscleRank]
    let parts: [BodyPartRank]
    let overall: Double?

    var overallPosition: RankPosition? { overall.map { RankEngine.position(forScore: $0) } }
    var overallProgress: Double { overall.map { RankEngine.progress(forScore: $0) } ?? 0 }
    var overallPoints: Int? {
        guard let overall, overall >= 21 else { return nil }
        return RankEngine.aggregatePoints(forScore: overall)
    }

    var overallLP: Int? {
        guard let overall else { return nil }
        if overall >= 21 { return Int(((overall - 21) * 99).rounded()) }
        return min(99, max(0, Int((overallProgress * 100).rounded())))
    }

    func exerciseRanks(for part: BodyPart) -> [ExerciseRank] {
        exercises.filter { $0.exercise.parte == part }.sorted { $0.bestUMRM > $1.bestUMRM }
    }

    func rankDoMusculo(_ musculo: Muscle) -> MuscleRank? {
        muscles.first { $0.muscle == musculo }
    }

    func exercisesDoMusculo(_ musculo: Muscle) -> [ExerciseRank] {
        exercises.filter { $0.exercise.standard?.musculo == musculo }
    }

    func rank(for standardID: String) -> ExerciseRank? {
        exercises.first { $0.id == standardID }
    }

    static func compute(profile: UserProfile, sets: [WorkoutSet], exercises: [Exercise]) -> RankSummary {
        var ranks: [ExerciseRank] = []

        for exercise in exercises {
            let key = exercise.standardID
            let mine = sets.filter { $0.exercicioID == key }
            guard let best = mine.map({ $0.umRM }).max(), let standard = exercise.standard else { continue }
            let thresholds = RankEngine.thresholds(entry: standard,
                                                  sexo: profile.sexo,
                                                  pesoKg: profile.pesoKg,
                                                  idade: profile.idade)
            guard !thresholds.isEmpty else { continue }
            let guardada = mine.filter { $0.pontuacaoGuardada != nil }
                .max(by: { $0.umRM < $1.umRM })?.pontuacaoGuardada
            let position = guardada.map { RankEngine.position(forScore: $0) }
                ?? thresholds.position(forUMRM: best)
            let progress = guardada.map { RankEngine.progress(forScore: $0) }
                ?? thresholds.progress(forUMRM: best, position: position)
            ranks.append(ExerciseRank(id: key,
                                      exercise: exercise,
                                      bestUMRM: best,
                                      position: position,
                                      progress: progress,
                                      thresholds: thresholds,
                                      lastDate: mine.map({ $0.data }).max(),
                                      pontuacaoFixa: guardada))
        }

        let muscles = Muscle.allCases.map { musculo -> MuscleRank in
            let meus = ranks.filter { $0.exercise.standard?.musculo == musculo }
            var rank = MuscleRank(muscle: musculo, score: RankEngine.averageScore(meus.map { $0.score }))
            let lps = meus.compactMap { $0.lp }
            rank.lpMedio = lps.isEmpty ? nil : Int((Double(lps.reduce(0, +)) / Double(lps.count)).rounded())
            return rank
        }

        let parts = BodyPart.allCases.filter { $0 != .outros }.map { part -> BodyPartRank in
            let meus = muscles.filter { $0.muscle.grupo == part }
            var rank = BodyPartRank(part: part, score: RankEngine.averageScore(meus.compactMap { $0.score }))
            let lps = meus.compactMap { $0.lpMedio }
            rank.lpMedio = lps.isEmpty ? nil : Int((Double(lps.reduce(0, +)) / Double(lps.count)).rounded())
            return rank
        }

        let overall = RankEngine.averageScore(parts.compactMap { $0.score })
        return RankSummary(profile: profile, exercises: ranks, muscles: muscles, parts: parts, overall: overall)
    }
}

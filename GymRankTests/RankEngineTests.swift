//
//  RankEngineTests.swift
//  GymRankTests
//
//  Testes do motor de ranks contra os valores reais publicados.
//  Escada de 22 níveis: 7 ranks × 3 divisões + Olympia único com pontos infinitos.
//

import XCTest
@testable import GymRank

final class RankEngineTests: XCTestCase {

    private let bench = StandardsData.entry(id: "bench-press")!

    private func cutsBench(sexo: Sex = .masculino, peso: Double = 80, idade: Int = 24) -> [Double] {
        RankEngine.thresholds(entry: bench, sexo: sexo, pesoKg: peso, idade: idade).cuts
    }

    // MARK: - Estrutura da escada

    func testLadderHas22Levels() {
        XCTAssertEqual(RankPosition.total, 22)
        XCTAssertEqual(cutsBench().count, 22)
        XCTAssertEqual(RankPosition.from(index: 0).nome, "Bronze 1")
        XCTAssertEqual(RankPosition.from(index: 2).nome, "Bronze 3")
        XCTAssertEqual(RankPosition.from(index: 3).nome, "Prata 1")
        XCTAssertEqual(RankPosition.from(index: 20).nome, "Titã 3")
        XCTAssertEqual(RankPosition.from(index: 21), RankPosition(rank: .olympia, division: 1))
        XCTAssertEqual(RankPosition.from(index: 21).nome, "Olympia")
    }

    func testSevenRanksHaveThreeDivisionsAndOlympiaOne() {
        for rank in Rank.allCases {
            XCTAssertEqual(rank.divisoes, rank == .olympia ? 1 : 3, "divisões de \(rank.nome)")
        }
        XCTAssertEqual(Rank.allCases.count, 8)
        // 7 ranks × 3 divisões + Olympia = 22
        XCTAssertEqual(Rank.allCases.map(\.divisoes).reduce(0, +), 22)
    }

    func testEveryExerciseHasAnAscendingLadder() {
        for entry in StandardsData.all {
            let cuts = RankEngine.thresholds(entry: entry, sexo: .masculino, pesoKg: 80, idade: 30).cuts
            XCTAssertEqual(cuts.count, 22, "\(entry.id) sem 22 níveis")
            let base = entry.fracao > 0 ? (80.0 * entry.fracao * 10).rounded() / 10 : 0
            XCTAssertEqual(cuts.first ?? -1, base, accuracy: 0.2, "\(entry.id) devia começar na carga corporal")
            for i in 1..<cuts.count {
                XCTAssertGreaterThan(cuts[i], cuts[i-1], "\(entry.id): cortes não crescentes em \(i)")
            }
        }
    }

    // MARK: - Valores reais (supino, homem 80 kg, 24 anos)

    func testBenchPressBoundaries() {
        let cuts = cutsBench()
        // limites de rank publicados (49, 70, 96, 127, 160 kg) escalados por peso e idade:
        // factor = (80/72)^0,222 × 0,95 ≈ 0,9725
        XCTAssertEqual(cuts[0], 0, accuracy: 0.01)
        XCTAssertEqual(cuts.first ?? -1, 0, accuracy: 0.01)
        XCTAssertEqual(cuts[3], 47.7, accuracy: 0.6)     // Prata 1  (= Beginner)
        XCTAssertEqual(cuts[6], 68.1, accuracy: 0.6)     // Ouro 1   (= Novice)
        XCTAssertEqual(cuts[12], 114.2, accuracy: 0.8)   // Diamante 1 (69% do caminho Intermediate -> Advanced)
        XCTAssertEqual(cuts[18], 139.6, accuracy: 0.7)   // Titã 1   (= meio entre Advanced e Elite)
        XCTAssertEqual(cuts[21], 155.6, accuracy: 0.8)   // Olympia  (= Elite)
    }

    func testBenchPressPositionsAt80kg() {
        let t = RankEngine.thresholds(entry: bench, sexo: .masculino, pesoKg: 80, idade: 24)
        XCTAssertEqual(t.position(forUMRM: 0).nome, "Bronze 1")
        XCTAssertEqual(t.position(forUMRM: 20).nome, "Bronze 2")
        XCTAssertEqual(t.position(forUMRM: 40).nome, "Bronze 3")
        XCTAssertEqual(t.position(forUMRM: 50).nome, "Prata 1")
        XCTAssertEqual(t.position(forUMRM: 70).nome, "Ouro 1")
        XCTAssertEqual(t.position(forUMRM: 75).nome, "Ouro 2")
        XCTAssertEqual(t.position(forUMRM: 100).nome, "Platina 2")
        XCTAssertEqual(t.position(forUMRM: 110).nome, "Platina 3")
        XCTAssertEqual(t.position(forUMRM: 130).nome, "Campeão 2")
        XCTAssertEqual(t.position(forUMRM: 140).nome, "Titã 1")
        XCTAssertEqual(t.position(forUMRM: 156).nome, "Olympia")
        XCTAssertEqual(t.position(forUMRM: 250).nome, "Olympia")
    }

    func testLatPulldownNaoInflaciona() {
        guard let lat = StandardsData.all.first(where: { $0.id == "lat-pulldown" }) else {
            return XCTFail("lat-pulldown em falta")
        }
        let t = RankEngine.thresholds(entry: lat, sexo: .masculino, pesoKg: 72, idade: 24)
        let umRM = RankEngine.oneRepMax(pesoKg: 75, reps: 9)
        let posicao = t.position(forUMRM: umRM)
        XCTAssertEqual(posicao.rank, Rank.diamante, "75 kg x 9 no lat pulldown devia ser Diamante")
        let oitoReps = RankEngine.oneRepMax(pesoKg: 75, reps: 8)
        XCTAssertEqual(t.position(forUMRM: oitoReps).nome, "Diamante 1")
    }

    func testKilosToNextLevel() {
        let t = RankEngine.thresholds(entry: bench, sexo: .masculino, pesoKg: 80, idade: 24)
        let next = t.kilosToNext(value: 100)
        XCTAssertEqual(next?.next.nome, "Platina 3")
        XCTAssertEqual(next?.falta ?? 0, 3.0, accuracy: 0.4)
        XCTAssertNil(t.kilosToNext(value: 200), "no Olympia não há próximo nível por kg")
    }

    // MARK: - Olympia: pontos infinitos

    func testOlympiaPointsAreUnboundedAndMonotonic() {
        let t = RankEngine.thresholds(entry: bench, sexo: .masculino, pesoKg: 80, idade: 24)
        let entrada = t.olympiaEntry
        let p1 = t.olympiaPoints(forUMRM: entrada)
        let p2 = t.olympiaPoints(forUMRM: entrada * 2)
        let p3 = t.olympiaPoints(forUMRM: entrada * 4)
        XCTAssertEqual(Double(p1), 1000, accuracy: 60)
        XCTAssertEqual(Double(p2), 2000, accuracy: 60)
        XCTAssertEqual(Double(p3), 4000, accuracy: 60)
        XCTAssertGreaterThan(p3, p2)
        XCTAssertGreaterThan(p2, p1)
        // a pontuação agregada cresce sem tecto
        XCTAssertGreaterThan(t.score(forUMRM: entrada * 4), t.score(forUMRM: entrada * 2))
        XCTAssertGreaterThan(t.score(forUMRM: entrada * 2), 21.0)
        XCTAssertEqual(t.pontosParaProximoMarco(value: entrada), 1000)
    }

    // MARK: - Epley, idade e sexo

    func testEpleyFormula() {
        XCTAssertEqual(RankEngine.oneRepMax(pesoKg: 100, reps: 1), 100, accuracy: 0.01)
        XCTAssertEqual(RankEngine.oneRepMax(pesoKg: 100, reps: 5), 116.7, accuracy: 0.05)
        XCTAssertEqual(RankEngine.oneRepMax(pesoKg: 80, reps: 10), 106.7, accuracy: 0.05)
        XCTAssertEqual(RankEngine.oneRepMax(pesoKg: 0, reps: 5), 0, accuracy: 0.01)
    }

    func testAgeLowersTheThresholds() {
        let jovem = cutsBench(idade: 24)
        let senior = cutsBench(idade: 55)
        XCTAssertLessThan(senior[3], jovem[3], "aos 55 anos o limite de Prata 1 tem de ser menor")
        XCTAssertEqual(RankEngine.ageFactor(24), 0.95, accuracy: 0.001)
        XCTAssertEqual(RankEngine.ageFactor(30), 1.00, accuracy: 0.001)
        XCTAssertEqual(RankEngine.ageFactor(60), 0.78, accuracy: 0.001)
    }

    func testFemaleThresholdsAreLower() {
        let homem = cutsBench(sexo: .masculino)
        let mulher = cutsBench(sexo: .feminino, peso: 60)
        XCTAssertLessThan(mulher[3], homem[3])
        XCTAssertGreaterThan(mulher[3], 0)
    }

    // MARK: - Agregação

    func testAggregationOfScores() {
        XCTAssertEqual(RankEngine.averageScore([5.0, 7.0])!, 6.0, accuracy: 0.0001)
        XCTAssertNil(RankEngine.averageScore([]))
        XCTAssertEqual(RankEngine.position(forScore: 6.0).nome, "Ouro 1")
        XCTAssertEqual(RankEngine.position(forScore: 10.5).nome, "Platina 2")
        XCTAssertEqual(RankEngine.position(forScore: 21.5).nome, "Olympia")
        XCTAssertTrue(RankEngine.position(forScore: 99).isOlympia)
        XCTAssertGreaterThan(RankEngine.aggregatePoints(forScore: 23), 1000)

        let partes = 11.24
        let calibrado = partes * RankEngine.calibracaoGeral
        XCTAssertEqual(RankEngine.position(forScore: calibrado).nome, "Diamante 1")
        XCTAssertEqual(Int((RankEngine.progress(forScore: calibrado) * 100).rounded()), 93)
    }


    func testPesoCorporalEntraNaCargaTotal() {
        guard let pull = StandardsData.porId("pull-ups") else { return XCTFail("sem pull-ups") }
        XCTAssertEqual(pull.fracao, 1.0, accuracy: 0.001)
        let total = RankEngine.cargaTotal(pesoAdicional: 10, pesoCorporal: 80, fracao: pull.fracao)
        XCTAssertEqual(total, 90, accuracy: 0.1)
        let t = RankEngine.thresholds(entry: pull, sexo: .masculino, pesoKg: 80, idade: 30)
        let cinco = t.position(forUMRM: RankEngine.oneRepMax(pesoKg: total, reps: 5))
        let quinze = t.position(forUMRM: RankEngine.oneRepMax(pesoKg: total, reps: 15))
        XCTAssertGreaterThan(quinze.index, cinco.index)
    }

    func testPullUpsSoComPesoCorporalNaoFicaNoBronze() {
        guard let pull = StandardsData.porId("pull-ups") else { return XCTFail("sem pull-ups") }
        let total = RankEngine.cargaTotal(pesoAdicional: 0, pesoCorporal: 80, fracao: pull.fracao)
        let t = RankEngine.thresholds(entry: pull, sexo: .masculino, pesoKg: 80, idade: 30)
        let posicao = t.position(forUMRM: RankEngine.oneRepMax(pesoKg: total, reps: 12))
        XCTAssertGreaterThanOrEqual(posicao.index, 6)
    }

    func testPercentilCresceAoLongoDaEscada() {
        let inicio = RankEngine.percentil(for: RankPosition.from(index: 0), progress: 0)
        let diamante = RankEngine.percentil(for: RankPosition.from(index: 12), progress: 0)
        let tita = RankEngine.percentil(for: RankPosition.from(index: 18), progress: 0)
        let olympia = RankEngine.percentil(for: RankPosition(rank: .olympia, division: 1), progress: 1)
        XCTAssertEqual(inicio, 100, accuracy: 0.001)
        XCTAssertEqual(diamante, 25.051, accuracy: 0.001)
        XCTAssertEqual(tita, 1.203, accuracy: 0.001)
        XCTAssertGreaterThan(olympia, 0)
        XCTAssertLessThanOrEqual(olympia, 0.04)
    }
}

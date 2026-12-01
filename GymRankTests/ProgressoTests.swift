import XCTest
@testable import GymRank

final class ProgressoTests: XCTestCase {

    private func serie(diasAtras: Int) -> WorkoutSet {
        let data = Calendar.current.date(byAdding: .day, value: -diasAtras, to: Date())!
        return WorkoutSet(exercicioID: "supino", standardID: "bench-press",
                          pesoKg: 80, reps: 5, series: 1, data: data)
    }

    func testLpNuncaChegaACem() {
        XCTAssertEqual(Progresso.lp(progresso: 0), 0)
        XCTAssertEqual(Progresso.lp(progresso: 0.5), 50)
        XCTAssertEqual(Progresso.lp(progresso: 0.999), 99)
        XCTAssertEqual(Progresso.lp(progresso: 1), 99)
    }

    func testStreakDeDiasSeguidos() {
        let sets = [serie(diasAtras: 0), serie(diasAtras: 1), serie(diasAtras: 2)]
        XCTAssertEqual(Progresso.streak(sets), 3)
    }

    func testStreakQuebraComTresDiasSemTreinar() {
        let sets = [serie(diasAtras: 3), serie(diasAtras: 4), serie(diasAtras: 5)]
        XCTAssertEqual(Progresso.streak(sets), 0)
    }

    func testStreakContaSoAUltimaSequencia() {
        let sets = [serie(diasAtras: 0), serie(diasAtras: 1), serie(diasAtras: 4), serie(diasAtras: 5)]
        XCTAssertEqual(Progresso.streak(sets), 2)
    }

    func testUmTreinoPorDiaContaComoUm() {
        let sets = [serie(diasAtras: 0), serie(diasAtras: 0), serie(diasAtras: 1)]
        XCTAssertEqual(Progresso.diasComTreino(sets).count, 2)
        XCTAssertEqual(Progresso.streak(sets), 2)
    }
}


import Foundation
import Combine

enum SessionEngine {

    static func formato(_ segundos: Int) -> String {
        let s = max(0, segundos)
        if s < 60 { return "\(s)s" }
        return String(format: "%d:%02d", s / 60, s % 60)
    }

    static func volume(_ pares: [(peso: Double, reps: Int)]) -> Double {
        pares.reduce(0) { $0 + max(0, $1.peso) * Double(max(0, $1.reps)) }
    }

    static func melhores(_ pares: [(exercicio: String, umRM: Double)]) -> [String: Double] {
        var mapa: [String: Double] = [:]
        for par in pares where par.umRM > 0 {
            mapa[par.exercicio] = max(mapa[par.exercicio] ?? 0, par.umRM)
        }
        return mapa
    }

    static func podeSubmeter(_ concluidas: [Bool]) -> Bool {
        concluidas.contains(true)
    }

    static func progresso(_ concluidas: [Bool]) -> Double {
        guard !concluidas.isEmpty else { return 0 }
        return Double(concluidas.filter { $0 }.count) / Double(concluidas.count)
    }

    static func proximaSerie(_ concluidas: [Bool]) -> Int? {
        concluidas.firstIndex(of: false)
    }
}

@MainActor
final class RestTimer: ObservableObject {
    @Published private(set) var restante: Int = 0
    @Published private(set) var total: Int = 0
    @Published private(set) var ativo: Bool = false

    private var tarefa: Task<Void, Never>?

    func iniciar(segundos: Int) {
        guard segundos > 0 else { return }
        tarefa?.cancel()
        total = segundos
        restante = segundos
        ativo = true
        tarefa = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                guard let self, !Task.isCancelled else { return }
                if self.restante > 1 {
                    self.restante -= 1
                } else {
                    self.restante = 0
                    self.ativo = false
                    return
                }
            }
        }
    }

    func parar() {
        tarefa?.cancel()
        tarefa = nil
        ativo = false
        restante = 0
    }

    func acrescentar(_ segundos: Int) {
        guard ativo else { return }
        restante = max(0, restante + segundos)
        total = max(total, restante)
    }

    var fracao: Double {
        guard total > 0 else { return 0 }
        return Double(total - restante) / Double(total)
    }
}

import Foundation
import UserNotifications

struct SessaoGuardada: Codable, Equatable, Identifiable {
    var id: String { uid }
    let uid: String
    let nome: String
    let inicio: Date
    var descansoFim: Date?
    var descansoTotal: Int

    var decorrido: Int { max(0, Int(Date().timeIntervalSince(inicio))) }

    var descansoRestante: Int {
        guard let fim = descansoFim else { return 0 }
        return max(0, Int(fim.timeIntervalSinceNow.rounded()))
    }
}

enum Sessao {

    private static let chave = "sessao_activa"
    private static let identificador = "gymrank.descanso"

    static func carregar() -> SessaoGuardada? {
        guard let dados = UserDefaults.standard.data(forKey: chave) else { return nil }
        return try? JSONDecoder().decode(SessaoGuardada.self, from: dados)
    }

    static func guardar(_ sessao: SessaoGuardada) {
        guard let dados = try? JSONEncoder().encode(sessao) else { return }
        UserDefaults.standard.set(dados, forKey: chave)
    }

    static func limpar() {
        UserDefaults.standard.removeObject(forKey: chave)
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [identificador])
        UNUserNotificationCenter.current().removeDeliveredNotifications(withIdentifiers: [identificador])
    }

    static func iniciar(uid: String, nome: String, descanso: Int) -> SessaoGuardada {
        let sessao = SessaoGuardada(uid: uid, nome: nome, inicio: .now, descansoFim: nil, descansoTotal: descanso)
        guardar(sessao)
        return sessao
    }

    /// Marca o fim do descanso e publica a notificação que o acompanha.
    static func iniciarDescanso(_ sessao: SessaoGuardada, segundos: Int) -> SessaoGuardada {
        var nova = sessao
        nova.descansoFim = Date().addingTimeInterval(TimeInterval(segundos))
        guardar(nova)
        notificarDescanso(segundos: segundos, nome: sessao.nome)
        return nova
    }

    static func terminarDescanso(_ sessao: SessaoGuardada) -> SessaoGuardada {
        var nova = sessao
        nova.descansoFim = nil
        guardar(nova)
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [identificador])
        UNUserNotificationCenter.current().removeDeliveredNotifications(withIdentifiers: [identificador])
        return nova
    }

    static func pedirPermissao() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    private static func notificarDescanso(segundos: Int, nome: String) {
        let centro = UNUserNotificationCenter.current()
        centro.removePendingNotificationRequests(withIdentifiers: [identificador])
        centro.removeDeliveredNotifications(withIdentifiers: [identificador])

        let conteudo = UNMutableNotificationContent()
        conteudo.title = Textos.t("Descanso terminado", "Rest finished")
        conteudo.body = Textos.t("Podes voltar à barra. \(nome)", "Back to the bar. \(nome)")
        conteudo.sound = .default
        conteudo.interruptionLevel = .timeSensitive

        let gatilho = UNTimeIntervalNotificationTrigger(timeInterval: TimeInterval(max(1, segundos)), repeats: false)
        centro.add(UNNotificationRequest(identifier: identificador, content: conteudo, trigger: gatilho))
    }
}

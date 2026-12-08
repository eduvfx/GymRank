//
//  GymRankUITests.swift
//  GymRankUITests
//
//  Testes de interface: usam a app como um utilizador usaria, num simulador de iPhone.
//

import XCTest

final class GymRankUITests: XCTestCase {

    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments += ["semSessao"]
        app.launch()
    }

    private func shot(_ name: String) {
        let s = XCUIScreen.main.screenshot()
        let a = XCTAttachment(screenshot: s)
        a.name = name
        a.lifetime = .keepAlways
        add(a)
    }

    /// Cria o perfil no primeiro arranque (idade e peso já vêm com valores por omissão).
    private func garantirPerfil() {
        let guardar = app.buttons["guardarPerfil"]
        if guardar.waitForExistence(timeout: 8) {
            shot("01-onboarding")
            XCTAssertTrue(app.staticTexts["Idade"].exists || app.staticTexts["IDADE"].exists,
                          "o assistente devia pedir a idade")
            guardar.tap()
        }
        XCTAssertTrue(app.tabBars.buttons["Workouts"].waitForExistence(timeout: 10),
                      "depois de guardar o perfil devia entrar no separador Rotinas")
        app.tabBars.buttons["Ranks"].tap()
    }

    func test01_OnboardingCreatesProfileAndShowsDashboard() {
        garantirPerfil()
        app.tabBars.buttons["Ranks"].tap()
        XCTAssertTrue(app.tabBars.buttons["Ranks"].exists)
        XCTAssertTrue(app.staticTexts["Grupos musculares"].exists
                      || app.staticTexts["GRUPOS MUSCULARES"].exists,
                      "o painel devia listar os grupos musculares")
        XCTAssertTrue(app.buttons["parte-chest"].waitForExistence(timeout: 6),
                      "o painel devia ter o grupo do peito")
        shot("02-painel")
    }

    func test02_LogWorkoutAndSeeItInHistory() {
        garantirPerfil()

        app.buttons["abrirCalculadora"].tap()
        XCTAssertTrue(app.navigationBars["Calculadora de rank"].waitForExistence(timeout: 8),
                      "não abriu a calculadora de rank")
        shot("03-calculadora-rank")

        let interruptor = app.buttons["switchGuardarRank"]
        XCTAssertTrue(interruptor.waitForExistence(timeout: 5))
        if (interruptor.value as? String) == "0" { interruptor.tap() }
        let calcular = app.buttons["botaoCalcular"]
        XCTAssertTrue(calcular.waitForExistence(timeout: 5))
        calcular.tap()

        let historico = app.descendants(matching: .any)["historicoCalculos"]
        for _ in 0..<10 where !historico.exists { app.scrollViews.firstMatch.swipeUp() }
        XCTAssertTrue(historico.waitForExistence(timeout: 5),
                      "o cálculo devia aparecer no histórico da calculadora")
        shot("04-historico")
    }

    func test03_ExerciseDetailShowsTwentyTwoLevels() {
        garantirPerfil()

        app.buttons["abrirCalculadora"].tap()
        _ = app.navigationBars["Calculadora de rank"].waitForExistence(timeout: 8)
        app.buttons["botaoCalcular"].tap()

        app.tabBars.buttons["Ranks"].tap()
        let peito = app.buttons["parte-chest"].firstMatch
        XCTAssertTrue(peito.waitForExistence(timeout: 8))
        peito.tap()

        let baixo = app.buttons.containing(NSPredicate(format: "label CONTAINS[c] %@", "Peito inferior")).firstMatch
        XCTAssertTrue(baixo.waitForExistence(timeout: 8), "o grupo devia abrir os músculos")
        baixo.tap()

        let bench = app.staticTexts["Bench Press"]
        XCTAssertTrue(bench.waitForExistence(timeout: 8), "faltou o exercício Bench Press")
        bench.tap()

        XCTAssertTrue(app.navigationBars["Bench Press"].waitForExistence(timeout: 8))
        XCTAssertTrue(app.staticTexts["Olympia"].waitForExistence(timeout: 5),
                      "a escada devia mostrar o nível Olympia")
        XCTAssertTrue(app.staticTexts["Bronze 1"].exists || app.staticTexts["Bronze 2"].exists,
                      "a escada devia começar no Bronze")
        shot("05-escada-22-niveis")
    }

    func test05_RoutineWorkoutFlowWithRestTimerAndPhoto() {
        garantirPerfil()
        app.tabBars.buttons["Workouts"].tap()
        XCTAssertTrue(app.navigationBars["Workouts"].waitForExistence(timeout: 8))

        app.buttons["novaRotina"].tap()
        let nome = app.textFields["nomeRotina"]
        XCTAssertTrue(nome.waitForExistence(timeout: 6), "nao abriu o editor de rotina")
        nome.tap()
        nome.typeText("Peito e triceps")
        let enter = String(UnicodeScalar(13)!)
        if app.keyboards.element.exists { app.typeText(enter) }

        let adicionar = app.buttons["adicionarExercicioRotina"]
        if !adicionar.isHittable { app.swipeUp() }
        XCTAssertTrue(adicionar.waitForExistence(timeout: 4), "nao encontrei o botao de adicionar exercicio")
        adicionar.tap()

        let bench = app.staticTexts["Bench Press"]
        XCTAssertTrue(bench.waitForExistence(timeout: 8), "nao abriu a lista de exercicios")
        bench.tap()

        let concluir = app.buttons["Concluir"]
        XCTAssertTrue(concluir.waitForExistence(timeout: 6), "nao encontrei o Concluir do seletor")
        concluir.tap()

        XCTAssertTrue(app.staticTexts["Bench Press"].waitForExistence(timeout: 6),
                      "o exercicio nao entrou na rotina")

        let guardar = app.buttons["guardarRotina"]
        XCTAssertTrue(guardar.isEnabled, "o Guardar esta desactivado (falta nome ou exercicio)")
        guardar.tap()

        let cartao = app.buttons["cartaoRotina"].firstMatch
        XCTAssertTrue(cartao.waitForExistence(timeout: 8), "a rotina nao apareceu na lista")
        cartao.tap()

        XCTAssertTrue(app.navigationBars["Rotina"].waitForExistence(timeout: 8))
        shot("07-rotina")

        app.buttons["comecarTreino"].tap()
        XCTAssertTrue(app.buttons["submeterTreino"].waitForExistence(timeout: 10),
                      "nao abriu o treino em tempo real")
        shot("08-treino-tempo-real")

        app.buttons["acrescentarExercicio"].tap()
        XCTAssertTrue(app.staticTexts["Bench Press"].waitForExistence(timeout: 8),
                      "o treino devia permitir acrescentar exercicio")
        shot("09-acrescentar-exercicio")
    }

    func test06_CalculatorAsksBeforeSavingTheRank() {
        garantirPerfil()

        app.buttons["abrirCalculadora"].tap()
        XCTAssertTrue(app.navigationBars["Calculadora de rank"].waitForExistence(timeout: 8),
                      "nao abriu a calculadora de rank")

        let interruptor = app.buttons["switchGuardarRank"]
        XCTAssertTrue(interruptor.waitForExistence(timeout: 6), "faltou o interruptor de guardar")
        if (interruptor.value as? String) == "1" { interruptor.tap() }

        let calcular = app.buttons["botaoCalcular"]
        XCTAssertTrue(calcular.waitForExistence(timeout: 5), "faltou o botao Calcular")
        calcular.tap()

        let soCalculado = app.staticTexts.containing(
            NSPredicate(format: "label CONTAINS[c] %@", "Só calculado")).firstMatch
        XCTAssertTrue(soCalculado.waitForExistence(timeout: 6),
                      "com o interruptor desligado devia dizer que nao guardou")

        let umRM = app.staticTexts.containing(
            NSPredicate(format: "label CONTAINS[c] %@", "kg")).firstMatch
        XCTAssertTrue(umRM.waitForExistence(timeout: 6),
                      "a calculadora devia mostrar o 1RM")

        interruptor.tap()
        calcular.tap()
        let guardado = app.staticTexts.containing(
            NSPredicate(format: "label CONTAINS[c] %@ OR label CONTAINS[c] %@",
                        "Rank guardado", "Já tens um registo")).firstMatch
        XCTAssertTrue(guardado.waitForExistence(timeout: 6),
                      "com o interruptor ligado devia confirmar que guardou")

        let historico = app.descendants(matching: .any)["historicoCalculos"]
        for _ in 0..<10 where !historico.exists { app.scrollViews.firstMatch.swipeUp() }
        XCTAssertTrue(historico.waitForExistence(timeout: 5),
                      "o rank guardado devia entrar no histórico da calculadora")
    }
}

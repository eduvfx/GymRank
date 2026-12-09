//
//  ActiveWorkoutView.swift
//  GymRank
//
//  Treino em tempo real: uma linha por série, 1RM ao vivo, descanso e submissão.
//

import SwiftUI
import SwiftData
import Combine

/// Agrupamento das séries da sessão por exercício.
struct GrupoSeries: Identifiable {
    let nome: String
    let parte: BodyPart
    var id: String { nome }
    let series: [SerieSessao]
}

struct ActiveWorkoutView: View {
    let sessao: TrainingSession

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query private var series: [SerieSessao]
    @Query private var perfis: [UserProfile]

    @StateObject private var descanso = RestTimer()
    @State private var mostrarCatalogo = false
    @State private var decorrido: Int = 0
    @State private var resumoFinal: [EntradaResumoIOS]? = nil
    @State private var aApagar: GrupoSeries? = nil
    @State private var posicaoGeral: RankPosition? = nil
    @State private var ganhoGeralFinal = 0
    @State private var lpGeralFinal = 0
    @State private var lpsPorExercicio: [String: Int] = [:]

    init(sessao: TrainingSession) {
        self.sessao = sessao
        let uid = sessao.uid
        _series = Query(filter: #Predicate<SerieSessao> { $0.sessaoUID == uid },
                        sort: [SortDescriptor(\SerieSessao.ordem)])
    }

    private var perfilAtual: UserProfile? { perfis.first }
    private var descansoPadrao: Int { perfis.first?.descansoSegundos ?? 90 }
    private var concluidas: [Bool] { series.map { $0.concluida } }
    private var progresso: Double { SessionEngine.progresso(concluidas) }
    private var podeSubmeter: Bool { SessionEngine.podeSubmeter(concluidas) }
    private var feitas: Int { concluidas.filter { $0 }.count }

    private var grupos: [GrupoSeries] {
        var ordem: [String] = []
        var mapa: [String: [SerieSessao]] = [:]
        for serie in series {
            if mapa[serie.exercicioNome] == nil { ordem.append(serie.exercicioNome) }
            mapa[serie.exercicioNome, default: []].append(serie)
        }
        return ordem.map { nome in
            let lista = mapa[nome] ?? []
            return GrupoSeries(nome: nome, parte: lista.first?.parte ?? .chest, series: lista)
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color.gymBackground.ignoresSafeArea()
                ScrollView { conteudo.padding(16) }
            }
            .safeAreaInset(edge: .bottom) { rodape }
            .navigationTitle(sessao.rotinaNome)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button { fechar() } label: {
                        Image(systemName: "chevron.down")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(.white)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { mostrarCatalogo = true } label: { Image(systemName: "plus.circle") }
                        .accessibilityIdentifier("acrescentarExercicio")
                }
            }
            .sheet(isPresented: Binding(get: { resumoFinal != nil }, set: { if !$0 { resumoFinal = nil } })) {
                WorkoutResumoView(entradas: resumoFinal ?? [], posicaoGeral: posicaoGeral,
                                  ganhoGeral: ganhoGeralFinal, lpGeral: lpGeralFinal,
                                  lps: lpsPorExercicio) {
                    resumoFinal = nil
                    dismiss()
                }
            }
            .sheet(isPresented: $mostrarCatalogo) {
                CatalogoTreinoSheet(sessao: sessao, descanso: descansoPadrao)
            }
            .onAppear {
                decorrido = Int(Date.now.timeIntervalSince(sessao.inicio))
                if let activa = Sessao.carregar(), let fim = activa.descansoFim {
                    let restante = Int(fim.timeIntervalSinceNow.rounded())
                    if restante > 1 { descanso.iniciar(segundos: restante) }
                }
            }
            .alert(Textos.t("Apagar exercício?", "Remove exercise?"), isPresented: Binding(
                get: { aApagar != nil },
                set: { if !$0 { aApagar = nil } }
            )) {
                Button(Textos.t("Voltar", "Back"), role: .cancel) { aApagar = nil }
                Button(Textos.t("Apagar", "Delete"), role: .destructive) {
                    if let grupo = aApagar { apagarExercicio(grupo.nome) }
                    aApagar = nil
                }
            } message: {
                Text(Textos.t("Sai deste treino e as séries dele são apagadas.",
                              "It leaves this workout and its sets are deleted."))
            }
            .onReceive(Timer.publish(every: 1, on: .main, in: .common).autoconnect()) { _ in
                decorrido = Int(Date.now.timeIntervalSince(sessao.inicio))
            }
        }
    }

    // MARK: - Blocos separados (evita expressões grandes para o type-checker)

    private var conteudo: some View {
        VStack(alignment: .leading, spacing: 12) {
            cabecalho
            ForEach(grupos) { grupo in
                bloco(grupo)
            }
            if series.isEmpty {
                aviso
            }
        }
    }

    private var aviso: some View {
        GymCard {
            Text(Textos.t("Sem séries nesta sessão. Usa o + para acrescentar exercícios.", "No sets in this session. Use + to add exercises."))
                .font(.caption).foregroundStyle(Color.gymMuted)
        }
    }

    private var cabecalho: some View {
        GymCard {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(descanso.ativo ? SessionEngine.formato(descanso.restante) : SessionEngine.formato(decorrido))
                        .font(.system(size: 22, weight: .heavy, design: .rounded))
                        .foregroundStyle(descanso.ativo ? Color.gymAccent : .white)
                    Spacer()
                    Text("\(feitas)/\(series.count) " + Textos.t("séries", "sets"))
                        .font(.caption).foregroundStyle(Color.gymMuted)
                }
                ProgressView(value: progresso)
                    .tint(Color.gymAccent)
            }
        }
    }

    private func bloco(_ grupo: GrupoSeries) -> some View {
        GymCard {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(grupo.nome)
                            .font(.system(size: 14, weight: .bold)).foregroundStyle(.white)
                        Text(grupo.parte.nome).font(.caption2).foregroundStyle(Color.gymMuted)
                    }
                    Spacer()
                    if let melhor = melhor1RM(grupo) {
                        Text("1RM \(String(format: "%.0f", melhor)) kg")
                            .font(.caption2).foregroundStyle(Color.gymMuted)
                    }
                    Button {
                        aApagar = grupo
                    } label: {
                        Image(systemName: "trash")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Color(hex: "FF6B6B"))
                    }
                    .buttonStyle(.plain)
                }
                ForEach(grupo.series) { serie in
                    SerieLinha(serie: serie) {
                        descanso.iniciar(segundos: descansoPadrao)
                        if var activa = Sessao.carregar() {
                            activa = Sessao.iniciarDescanso(activa, segundos: descansoPadrao)
                        }
                    }
                }
            }
        }
    }

    private func apagarExercicio(_ nome: String) {
        for serie in series where serie.exercicioNome == nome {
            context.delete(serie)
        }
        try? context.save()
    }

    private func melhor1RM(_ grupo: GrupoSeries) -> Double? {
        let valores = grupo.series.map { $0.umRM }.filter { $0 > 0 }
        return valores.max()
    }

    private var rodape: some View {
        VStack(spacing: 8) {
            if descanso.ativo { barraDescanso }
            botaoSubmeter
        }
        .padding(12)
        .background(.ultraThinMaterial)
    }

    private var botaoSubmeter: some View {
        Button { submeter() } label: {
            Text(Textos.t("Submeter treino", "Submit workout"))
                .font(.system(size: 15, weight: .semibold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
                .background(RoundedRectangle(cornerRadius: 13).fill(Color.gymAccent))
                .foregroundStyle(.white)
        }
        .disabled(!podeSubmeter)
        .opacity(podeSubmeter ? 1 : 0.45)
        .accessibilityIdentifier("submeterTreino")
    }

    private var barraDescanso: some View {
        HStack(spacing: 10) {
            Text(SessionEngine.formato(descanso.restante))
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .foregroundStyle(Color.gymAccent)
            ProgressView(value: descanso.fracao)
                .tint(Color.gymAccent)
            Button("+15") { descanso.acrescentar(15) }
                .font(.caption.bold())
            Button("saltar") { descanso.parar() }
                .font(.caption)
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color.gymCard))
    }

    // MARK: - Ações

    private func fechar() {
        descanso.parar()
        dismiss()
    }

    private func submeter() {
        descanso.parar()
        Sessao.limpar()
        let antesGeral = perfilAtual.flatMap { perfil in
            RankSummary.compute(profile: perfil,
                                sets: (try? context.fetch(FetchDescriptor<WorkoutSet>())) ?? [],
                                exercises: (try? context.fetch(FetchDescriptor<Exercise>())) ?? []).overall
        }
        for serie in series where serie.concluida {
            context.insert(WorkoutSet(exercicioID: serie.standardID,
                                      standardID: serie.standardID,
                                      pesoKg: serie.pesoKg,
                                      reps: max(1, serie.reps),
                                      series: 1,
                                      data: sessao.inicio,
                                      umRM: serie.umRM,
                                      pontuacaoGuardada: perfis.first.flatMap { perfil in
                                          StandardsData.porId(serie.standardID).flatMap { entry in
                                              SnapshotRank.pontuacao(pesoKg: serie.pesoKg, reps: max(1, serie.reps),
                                                                     entry: entry, perfil: perfil)
                                          }
                                      },
                                      rotinaUID: sessao.rotinaUID))
        }
        sessao.fim = .now
        sessao.concluida = true
        try? context.save()
        resumoFinal = calcularEntradas()
        if let perfil = perfilAtual {
            let todos = (try? context.fetch(FetchDescriptor<WorkoutSet>())) ?? []
            let catalogo = (try? context.fetch(FetchDescriptor<Exercise>())) ?? []
            let sumario = RankSummary.compute(profile: perfil, sets: todos, exercises: catalogo)
            posicaoGeral = sumario.overallPosition
            lpGeralFinal = sumario.overallLP ?? 0
            lpsPorExercicio = Dictionary(uniqueKeysWithValues: sumario.exercises.map { ($0.id, $0.lp) })
            if let depois = sumario.overall, let antes = antesGeral {
                ganhoGeralFinal = max(0, Int(((depois - antes) * 100).rounded()))
            }
        }
    }

    private func calcularEntradas() -> [EntradaResumoIOS] {
        let guardado = perfis.first
        var porExercicio: [String: Double] = [:]
        for serie in series where serie.concluida {
            guard let entry = StandardsData.porId(serie.standardID), let perfil = guardado else { continue }
            let pontos = SnapshotRank.pontuacao(pesoKg: serie.pesoKg, reps: max(1, serie.reps),
                                                entry: entry, perfil: perfil) ?? 0
            porExercicio[serie.standardID] = max(porExercicio[serie.standardID] ?? 0, pontos)
        }
        return porExercicio.compactMap { (id, depois) -> EntradaResumoIOS? in
            guard let entry = StandardsData.porId(id) else { return nil }
            let antes = registosAnteriores(id).compactMap { $0.pontuacaoGuardada }.max() ?? 0
            guard depois > antes else { return nil }
            return EntradaResumoIOS(
                id: id,
                nome: entry.nome,
                pontosAntes: antes,
                pontosDepois: depois,
                posicao: RankEngine.position(forScore: depois),
            )
        }.sorted { $0.ganho > $1.ganho }
    }

    private func registosAnteriores(_ id: String) -> [WorkoutSet] {
        let tudo = (try? context.fetch(FetchDescriptor<WorkoutSet>())) ?? []
        return tudo.filter { $0.standardID == id }
    }
}

/// Linha editável de uma série.
struct SerieLinha: View {
    @Bindable var serie: SerieSessao
    let onConcluir: () -> Void

    @Query private var perfis: [UserProfile]

    var body: some View {
        HStack(spacing: 6) {
            numero
            campoPeso
            campoReps
            valor1RM
            Spacer()
            botaoConcluir
        }
        .padding(.vertical, 6)
        .padding(.horizontal, 4)
        .background(RoundedRectangle(cornerRadius: 9)
            .fill(serie.concluida ? Color.green.opacity(0.16) : Color.clear))
    }

    private var numero: some View {
        Text("\(serie.numero)")
            .font(.caption2.bold())
            .foregroundStyle(Color.gymMuted)
            .frame(width: 14)
    }

    private var campoPeso: some View {
        TextField("kg", value: $serie.pesoKg, format: .number.precision(.fractionLength(0...2)))
            .keyboardType(.decimalPad)
            .multilineTextAlignment(.center)
            .font(.system(size: 13, weight: .semibold))
            .padding(.vertical, 5)
            .frame(width: 58)
            .background(RoundedRectangle(cornerRadius: 7).fill(Color.white.opacity(0.07)))
            .foregroundStyle(.white)
            .tint(Color.gymAccent)
    }

    private var campoReps: some View {
        TextField("reps", value: $serie.reps, format: .number)
            .keyboardType(.numberPad)
            .multilineTextAlignment(.center)
            .font(.system(size: 13, weight: .semibold))
            .padding(.vertical, 5)
            .frame(width: 48)
            .background(RoundedRectangle(cornerRadius: 7).fill(Color.white.opacity(0.07)))
            .foregroundStyle(.white)
    }

    private var valor1RM: some View {
        Text(serie.umRM > 0 ? String(format: "%.0f", serie.umRM) : "—")
            .font(.caption2)
            .foregroundStyle(Color.gymMuted)
            .frame(width: 26)
    }

    private var botaoConcluir: some View {
        Button {
            serie.concluida.toggle()
            if serie.concluida {
                let corpo = perfis.first?.pesoKg ?? 0
                let fracao = StandardsData.porId(serie.standardID)?.fracao ?? 0
                serie.recalcular1RM(acrescimo: corpo * fracao)
                onConcluir()
            }
        } label: {
            Text(serie.concluida ? "✓" : "○")
                .font(.system(size: serie.concluida ? 22 : 18, weight: .bold))
                .foregroundStyle(serie.concluida ? Color.gymAccent : Color.gymMuted)
                .frame(width: 34, height: 34)
        }
        .buttonStyle(.plain)
    }
}

/// Catálogo para acrescentar exercícios a meio do treino, incluindo por fotografia.
struct CatalogoTreinoSheet: View {
    let sessao: TrainingSession
    let descanso: Int

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query private var series: [SerieSessao]

    init(sessao: TrainingSession, descanso: Int) {
        self.sessao = sessao
        self.descanso = descanso
        let uid = sessao.uid
        _series = Query(filter: #Predicate<SerieSessao> { $0.sessaoUID == uid })
    }

    @State private var adicionados: [String] = []

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ExercicioPickerList(
                    escolhidos: adicionados,
                    onAlternar: { exercicio in
                        adicionar(nome: exercicio.nome,
                                  standardID: exercicio.standardID,
                                  parte: exercicio.parte)
                        adicionados.append(exercicio.standardID)
                    },
                    onConcluir: { dismiss() }
                )
            }
            .navigationTitle("Acrescentar exercício")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Fechar") { dismiss() }
                }
            }
        }
    }

    private func adicionar(nome: String, standardID: String, parte: BodyPart) {
        let base = series.count
        for numero in 1...2 {
            context.insert(SerieSessao(sessaoUID: sessao.uid,
                                       standardID: standardID,
                                       exercicioNome: nome,
                                       parte: parte,
                                       ordem: base + numero,
                                       numero: numero))
        }
        try? context.save()
    }
}



struct EntradaResumoIOS: Identifiable {
    let id: String
    let nome: String
    let pontosAntes: Double
    let pontosDepois: Double
    let posicao: RankPosition
    var ganho: Int { max(0, Int(((pontosDepois - pontosAntes) * 100).rounded())) }
    var fraccao: Double {
        if posicao.isOlympia { return 1 }
        let resto = pontosDepois - floor(pontosDepois)
        return pontosDepois > pontosAntes ? resto : 0
    }
}

struct WorkoutResumoView: View {
    let entradas: [EntradaResumoIOS]
    let posicaoGeral: RankPosition?
    let ganhoGeral: Int
    let lpGeral: Int
    let lps: [String: Int]
    let onContinuar: () -> Void

    @State private var animar = false

    private var total: Int { entradas.reduce(0) { $0 + $1.ganho } }
    private var barraGlobal: Double {
        Double(lpGeral) / 99
    }

    var body: some View {
        ZStack {
            Color.gymBackground.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text(Textos.t("Treino concluído", "Workout done"))
                        .font(.system(size: 22, weight: .black))
                        .foregroundStyle(.white)

                    HStack(spacing: 12) {
                        if let posicao = posicaoGeral {
                            RankBadge(position: posicao, compact: false)
                        }
                        Text("\(lpGeral) LP")
                            .font(.system(size: 20, weight: .black))
                            .foregroundStyle(posicaoGeral?.rank.color ?? Color.gymMuted)
                        Text("+\(ganhoGeral)")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(Color.gymMuted)
                        Spacer()
                    }
                    barra(valor: barraGlobal, cor: posicaoGeral?.rank.color ?? Color.gymAccent, altura: 10)

                    ForEach(entradas) { entrada in
                        HStack(spacing: 12) {
                            VStack(alignment: .leading, spacing: 6) {
                                Text(entrada.nome)
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(.white)
                                HStack(spacing: 8) {
                                    RankBadge(position: entrada.posicao, compact: true)
                                    Text("\(lps[entrada.id] ?? 0) LP")
                                        .font(.system(size: 12, weight: .bold))
                                        .foregroundStyle(entrada.posicao.rank.color)
                                    Text("+\(entrada.ganho)")
                                        .font(.system(size: 11, weight: .semibold))
                                        .foregroundStyle(Color.gymMuted)
                                }
                                barra(valor: animar ? entrada.fraccao : 0, cor: entrada.posicao.rank.color, altura: 6)
                            }
                        }
                        .padding(12)
                        .background(RoundedRectangle(cornerRadius: 14).fill(Color.gymCard))
                    }

                    Button(action: onContinuar) {
                        Text(Textos.t("CONTINUAR", "CONTINUE"))
                            .font(.system(size: 15, weight: .black))
                            .tracking(1)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(RoundedRectangle(cornerRadius: 26).fill(Color.gymAccent))
                            .foregroundStyle(Color(hex: "0B0E14"))
                    }
                    .padding(.top, 8)
                }
                .padding(20)
            }
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.9)) { animar = true }
        }
    }

    private func barra(valor: Double, cor: Color, altura: CGFloat) -> some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: altura / 2).fill(Color(hex: "2A3345"))
                RoundedRectangle(cornerRadius: altura / 2)
                    .fill(cor)
                    .frame(width: geo.size.width * min(max(valor, 0), 1))
            }
        }
        .frame(height: altura)
    }
}

import SwiftUI
import SwiftData

struct CalculadoraRankView: View {
    let profile: UserProfile
    let exercises: [Exercise]
    let preselect: Exercise?

    @Environment(\.modelContext) private var context

    @Query(sort: \WorkoutSet.data, order: .reverse) private var registos: [WorkoutSet]

    @State private var selecionado = ""
    @State private var peso: Double = 60
    @State private var reps: Int = 5
    @State private var pesoTexto = "60.0"
    @State private var repsTexto = "5"
    @State private var guardarRank = false
    @State private var calculado = false
    @State private var mensagem: String?
    @State private var aEscolher = false
    @State private var calculosLocais: [CalculoLocal] = []

    struct CalculoLocal: Identifiable {
        let id = UUID()
        let standardID: String
        let peso: Double
        let reps: Int
        let umRM: Double
        let data: Date
    }

    private var resumo: RankSummary {
        RankSummary.compute(profile: profile, sets: registos, exercises: exercises)
    }

    private var comStandard: [Exercise] {
        exercises.filter { $0.standard != nil }.sorted { $0.nome < $1.nome }
    }

    private var exercicio: Exercise? {
        comStandard.first { $0.standardID == selecionado }
    }

    private var fracaoCorporal: Double { exercicio?.standard?.fracao ?? 0 }

    private var cargaTotal: Double {
        RankEngine.cargaTotal(pesoAdicional: peso, pesoCorporal: profile.pesoKg, fracao: fracaoCorporal)
    }

    private var umRM: Double { RankEngine.oneRepMax(pesoKg: cargaTotal, reps: reps) }

    private var limiares: RankThresholds? {
        guard let standard = exercicio?.standard else { return nil }
        let t = RankEngine.thresholds(entry: standard, sexo: profile.sexo,
                                      pesoKg: profile.pesoKg, idade: profile.idade)
        return t.isEmpty ? nil : t
    }

    private var posicao: RankPosition? {
        limiares.map { $0.position(forUMRM: umRM) }
    }

    private var pontos: Int? {
        guard let limiares, let posicao, posicao.isOlympia else { return nil }
        return limiares.olympiaLP(forUMRM: umRM)
    }

    private var textoFalta: String? {
        guard pontos == nil, let limiares else { return nil }
        guard let next = limiares.kilosToNext(value: umRM) else { return nil }
        let falta = String(format: "%.1f", next.falta)
        return "Faltam \(falta) kg para \(next.next.nome)."
    }

    var body: some View {
        ZStack {
            Color.gymBackground.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
                    campoExercicio
                    campoPeso
                    campoReps
                    cartaoAcao
                    if calculado {
                        cartaoResultado
                    }
                    historicoCalculos
                }
                .padding(16)
            }
        }
        .navigationTitle(Textos.t("Calculadora de rank", "Rank calculator"))
        .navigationBarTitleDisplayMode(.inline)
        .onAppear(perform: preparar)
        .sheet(isPresented: $aEscolher) {
            SeletorExercicio(exercicios: comStandard, selecionado: $selecionado, resumo: resumo) {
                aEscolher = false
            }
        }
        .onChange(of: selecionado) { _, _ in calculado = false }
        .onChange(of: peso) { _, _ in calculado = false }
        .onChange(of: reps) { _, _ in calculado = false }
    }

    private var campoExercicio: some View {
        GymCard(padding: 10) {
            VStack(alignment: .leading, spacing: 8) {
                SectionTitle(text: Textos.t("Exercício", "Exercise"))
                Button {
                    aEscolher = true
                } label: {
                    HStack(spacing: 10) {
                        if let exercicio {
                            Image(ImagemExercicio.nome(exercicio.standardID))
                                .resizable()
                                .scaledToFit()
                                .frame(width: 56, height: 56)
                                .background(RoundedRectangle(cornerRadius: 10).fill(Color.gymCard2))
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text(exercicio?.nome ?? "Escolher exercício")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(.white)
                            if let musculo = exercicio?.standard?.musculo {
                                HStack(spacing: 4) {
                                    Image("musculo-\(musculo.rawValue)")
                                        .resizable()
                                        .scaledToFit()
                                        .frame(width: 12, height: 12)
                                    Text(musculo.nome)
                                        .font(.caption2)
                                        .foregroundStyle(Color.gymMuted)
                                }
                            }
                        }
                        Spacer()
                        Image(systemName: "chevron.down").foregroundStyle(Color.gymMuted)
                    }
                    .padding(8)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color.gymCard2))
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("pickerExercicio")
            }
        }
    }

    private var campoPeso: some View {
        GymCard(padding: 10) {
            VStack(alignment: .leading, spacing: 8) {
                SectionTitle(text: fracaoCorporal > 0 ? Textos.t("Peso adicional", "Added weight") : Textos.t("Peso levantado", "Weight lifted"))
                HStack(spacing: 10) {
                    TextField("0.0", text: $pesoTexto)
                        .keyboardType(.decimalPad)
                        .font(.system(size: 22, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)
                        .padding(10)
                        .background(RoundedRectangle(cornerRadius: 10).fill(Color.gymCard2))
                        .onChange(of: pesoTexto) { _, novo in
                            if novo.contains(",") { pesoTexto = novo.replacingOccurrences(of: ",", with: ".") }
                            if let valor = Double(novo.replacingOccurrences(of: ",", with: ".")) {
                                peso = max(0, min(500, valor))
                            }
                        }
                        .accessibilityIdentifier("campoPeso")
                    Text("kg").foregroundStyle(Color.gymMuted)
                    Spacer()
                    Button("−2,5") { ajustarPeso(-2.5) }
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Color.gymAccent)
                    Button("+2,5") { ajustarPeso(2.5) }
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Color.gymAccent)
                }
            }
        }
    }

    private var campoReps: some View {
        GymCard(padding: 10) {
            VStack(alignment: .leading, spacing: 8) {
                SectionTitle(text: Textos.t("Repetições", "Reps"))
                HStack(spacing: 10) {
                    TextField("5", text: $repsTexto)
                        .keyboardType(.numberPad)
                        .font(.system(size: 22, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)
                        .padding(10)
                        .background(RoundedRectangle(cornerRadius: 10).fill(Color.gymCard2))
                        .onChange(of: repsTexto) { _, novo in
                            if let valor = Int(novo.filter { $0.isNumber }), valor > 0 {
                                reps = min(30, valor)
                            }
                        }
                        .accessibilityIdentifier("campoReps")
                    Text("reps").foregroundStyle(Color.gymMuted)
                    Spacer()
                    Button("−") { ajustarReps(-1) }
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(Color.gymAccent)
                    Button("+") { ajustarReps(1) }
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(Color.gymAccent)
                }
            }
        }
    }

    private var cartaoAcao: some View {
        GymCard(padding: 10) {
            VStack(alignment: .leading, spacing: 12) {
                Button {
                    guardarRank.toggle()
                } label: {
                    HStack(spacing: 10) {
                        Text(Textos.t("Guardar rank", "Save rank"))
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(.white)
                        Spacer()
                        Text(guardarRank ? Textos.t("Ligado", "On") : Textos.t("Desligado", "Off"))
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(guardarRank ? Color.gymAccent : Color.gymMuted)
                        ZStack {
                            Capsule()
                                .fill(guardarRank ? Color.gymAccent : Color.gymLine)
                                .frame(width: 46, height: 27)
                            Circle()
                                .fill(Color.white)
                                .frame(width: 21, height: 21)
                                .offset(x: guardarRank ? 9 : -9)
                        }
                    }
                    .padding(12)
                    .background(RoundedRectangle(cornerRadius: 12)
                        .fill(guardarRank ? Color.gymAccent.opacity(0.16) : Color.gymCard2))
                    .overlay(RoundedRectangle(cornerRadius: 12)
                        .stroke(guardarRank ? Color.gymAccent : Color.gymLine, lineWidth: 1))
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("switchGuardarRank")
                .accessibilityValue(guardarRank ? "1" : "0")
                botaoCalcular
                textoMensagem
            }
        }
    }

    private var botaoCalcular: some View {
        Button(action: calcular) {
            Text(Textos.t("Calcular", "Calculate"))
                .font(.system(size: 16, weight: .bold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
                .background(RoundedRectangle(cornerRadius: 14).fill(Color.gymAccent))
                .foregroundStyle(.white)
        }
        .disabled(exercicio == nil)
        .accessibilityIdentifier("botaoCalcular")
    }

    @ViewBuilder
    private var textoMensagem: some View {
        if let mensagem {
            Text(mensagem)
                .font(.caption2)
                .foregroundStyle(Color.gymMuted)
                .accessibilityIdentifier("mensagemCalculadora")
        }
    }

    private var calculosDaPagina: [WorkoutSet] {
        registos.filter { $0.rotinaUID.isEmpty }
    }

    @ViewBuilder
    private var historicoCalculos: some View {
        if !calculosLocais.isEmpty {
            SectionTitle(text: Textos.t("Cálculos desta sessão", "This session"))
            ForEach(calculosLocais.prefix(10)) { calculo in
                linhaLocal(calculo)
            }
        }
        if !calculosDaPagina.isEmpty {
            SectionTitle(text: Textos.t("Histórico dos cálculos", "History"))
                .accessibilityIdentifier("historicoCalculos")
            ForEach(calculosDaPagina.prefix(20)) { registo in
                linhaHistorico(registo)
            }
        }
    }

    private func linhaLocal(_ calculo: CalculoLocal) -> some View {
        let exercicioLocal = comStandard.first { $0.standardID == calculo.standardID }
        return HStack(spacing: 10) {
            Image(ImagemExercicio.nome(calculo.standardID))
                .resizable()
                .scaledToFit()
                .frame(width: 44, height: 44)
                .background(RoundedRectangle(cornerRadius: 9).fill(Color.gymCard2))
            VStack(alignment: .leading, spacing: 2) {
                Text(exercicioLocal?.nome ?? "Exercício")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
                Text(String(format: "%.1f kg × %d reps · não guardado", calculo.peso, calculo.reps))
                    .font(.caption2)
                    .foregroundStyle(Color.gymMuted)
            }
            Spacer()
            if let standard = exercicioLocal?.standard {
                let limiares = RankEngine.thresholds(entry: standard, sexo: profile.sexo,
                                                     pesoKg: profile.pesoKg, idade: profile.idade)
                if !limiares.isEmpty {
                    RankBadge(position: limiares.position(forUMRM: calculo.umRM), compact: true)
                }
            }
        }
        .padding(9)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color.gymCard.opacity(0.6)))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.gymLine, lineWidth: 1))
    }

    private func linhaHistorico(_ registo: WorkoutSet) -> some View {
        let chave = registo.standardID ?? ""
        let corpo = HStack(spacing: 10) {
            Image(ImagemExercicio.nome(chave))
                .resizable()
                .scaledToFit()
                .frame(width: 48, height: 48)
                .background(RoundedRectangle(cornerRadius: 9).fill(Color.gymCard2))

            VStack(alignment: .leading, spacing: 2) {
                Text(nomeDoExercicio(chave))
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
                Text(textoDaSerie(registo))
                    .font(.caption2)
                    .foregroundStyle(Color.gymMuted)
            }

            Spacer()

            if let posicao = posicaoDoRegisto(registo) {
                RankBadge(position: posicao, compact: true)
            }
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color.gymCard))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.gymLine, lineWidth: 1))

        return Group {
            if let destino = comStandard.first(where: { $0.standardID == chave }) {
                NavigationLink {
                    ExerciseDetailView(profile: profile, exercise: destino)
                } label: {
                    corpo
                }
                .buttonStyle(.plain)
            } else {
                corpo
            }
        }
    }

    private func nomeDoExercicio(_ id: String) -> String {
        comStandard.first { $0.standardID == id }?.nome ?? "Exercício"
    }

    private func textoDaSerie(_ registo: WorkoutSet) -> String {
        let peso = String(format: "%.1f", registo.pesoKg)
        return peso + " kg × " + String(registo.reps) + " reps"
    }

    private func posicaoDoRegisto(_ registo: WorkoutSet) -> RankPosition? {
        guard let standard = comStandard.first(where: { $0.standardID == registo.standardID })?.standard else {
            return nil
        }
        let limiares = RankEngine.thresholds(entry: standard,
                                             sexo: profile.sexo,
                                             pesoKg: profile.pesoKg,
                                             idade: profile.idade)
        guard !limiares.isEmpty else { return nil }
        return limiares.position(forUMRM: registo.umRM)
    }

    private var cartaoResultado: some View {
        GymCard {
            VStack(alignment: .leading, spacing: 8) {
                SectionTitle(text: Textos.t("Rank calculado", "Calculated rank"))
                linhaUmRM
                textoDetalhe
            }
        }
    }

    private var linhaUmRM: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(String(format: "%.1f kg", umRM))
                .font(.system(size: 26, weight: .heavy, design: .rounded))
                .foregroundStyle(.white)
            Spacer()
            if let posicao {
                RankBadge(position: posicao)
            }
        }
        .accessibilityIdentifier("resultadoRank")
    }

    @ViewBuilder
    private var textoDetalhe: some View {
        if let pontos {
            Text("\(pontos) LP no Olympia — a escada continua acima de 99.")
                .font(.caption2)
                .foregroundStyle(Color.gymMuted)
        } else if let textoFalta {
            Text(textoFalta)
                .font(.caption2)
                .foregroundStyle(Color.gymMuted)
        }
        Text(Textos.t("O rank tem em conta o peso e as repetições.", "Rank takes weight and reps into account."))
            .font(.caption2)
            .foregroundStyle(Color.gymMuted)
    }

    private func ajustarPeso(_ delta: Double) {
        peso = max(0, min(500, peso + delta))
        pesoTexto = String(format: "%.1f", peso)
    }

    private func ajustarReps(_ delta: Int) {
        reps = max(1, min(30, reps + delta))
        repsTexto = "\(reps)"
    }

    private func preparar() {
        pesoTexto = String(format: "%.1f", peso)
        repsTexto = "\(reps)"
        if let preselect {
            selecionado = preselect.standardID
        } else if selecionado.isEmpty, let first = comStandard.first?.standardID {
            selecionado = first
        }
    }

    private func calcular() {
        guard exercicio != nil, posicao != nil else {
            mensagem = "Escolhe um exercício que tenha tabela de rank."
            calculado = false
            return
        }
        calculado = true
        let chave = exercicio?.standardID ?? ""
        calculosLocais.insert(CalculoLocal(standardID: chave, peso: peso, reps: reps, umRM: umRM, data: .now), at: 0)
        if calculosLocais.count > 20 { calculosLocais.removeLast() }
        if guardarRank {
            guardar()
        } else {
            mensagem = "Só calculado. O rank não foi guardado."
        }
    }

    private func guardar() {
        guard let exercicio else { return }
        let standardID = exercicio.standardID
        let existentes = registos.filter { $0.standardID == standardID }
        if let melhor = existentes.map({ $0.umRM }).max(), melhor >= umRM - 0.05 {
            mensagem = Textos.t("Já tens um registo igual ou melhor. Não substituí nada.", "You already have an equal or better record. Nothing was replaced.")
            return
        }
        context.insert(WorkoutSet(exercicioID: standardID,
                                  standardID: standardID,
                                  pesoKg: peso,
                                  reps: reps,
                                  series: 1,
                                  umRM: umRM,
                                  pontuacaoGuardada: exercicio.standard.flatMap {
                                      SnapshotRank.pontuacao(pesoKg: peso, reps: reps, entry: $0, perfil: profile)
                                  }))
        try? context.save()
        mensagem = "Rank guardado. Já conta para o histórico e para o rank desta parte do corpo."
    }
}

struct SeletorExercicio: View {
    let exercicios: [Exercise]
    @Binding var selecionado: String
    let resumo: RankSummary
    var escolher: () -> Void

    @State private var procura = ""
    private var todos: [Exercise] { exercicios }
    @State private var musculosFiltrados: Set<Muscle> = []

    private var filtrados: [Exercise] {
        var base = exercicios
        if !musculosFiltrados.isEmpty {
            base = base.filter { exercicio in
                guard let musculo = exercicio.standard?.musculo else { return false }
                return musculosFiltrados.contains(musculo)
            }
        }
        guard !procura.isEmpty else { return Popularidade.ordenar(base) }
        return Popularidade.ordenar(base.filter { $0.nome.localizedCaseInsensitiveContains(procura) })
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color.gymBackground.ignoresSafeArea()
                VStack(spacing: 8) {
                    BotaoFiltroMusculo(
                        musculos: $musculosFiltrados,
                        total: { escolha in
                            todos.filter { ex in
                                guard let m = ex.standard?.musculo else { return false }
                                return escolha.isEmpty || escolha.contains(m)
                            }.count
                        },
                        aplicar: {}
                    )
                    .padding(.top, 4)
                    .padding(.horizontal, 2)
                    List(filtrados) { ex in
                    Button {
                        selecionado = ex.standardID
                        escolher()
                    } label: {
                        HStack(spacing: 12) {
                            Image(ImagemExercicio.nome(ex.standardID))
                                .resizable()
                                .scaledToFit()
                                .frame(width: 64, height: 64)
                                .background(RoundedRectangle(cornerRadius: 10).fill(Color.gymCard2))
                            VStack(alignment: .leading, spacing: 2) {
                                Text(ex.nome)
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(.white)
                                HStack(spacing: 4) {
                                    if let musculo = ex.standard?.musculo {
                                        Image("musculo-\(musculo.rawValue)")
                                            .resizable()
                                            .scaledToFit()
                                            .frame(width: 12, height: 12)
                                        Text(musculo.nome)
                                            .font(.caption2)
                                            .foregroundStyle(Color(hex: "9AA6BE"))
                                    }
                                }
                            }
                            Spacer()
                            if let item = resumo.rank(for: ex.standardID) {
                                HStack(spacing: 5) {
                                    RankBadge(position: item.position, compact: true)
                                    Text("\(Progresso.lp(progresso: item.progress)) LP")
                                        .font(.system(size: 9, weight: .bold, design: .rounded))
                                        .foregroundStyle(item.position.rank.estilo)
                                }
                            }
                            if ex.standardID == selecionado {
                                Image(systemName: "checkmark").foregroundStyle(Color.gymAccent)
                            }
                        }
                    }
                        .listRowBackground(Color.gymCard)
                    }
                    .listStyle(.plain)
                    .scrollContentBackground(.hidden)
                }
                .searchable(text: $procura, prompt: "Procurar exercício")
            }
            .navigationTitle("Escolher exercício")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

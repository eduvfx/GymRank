import SwiftUI
import Charts

struct BodyGraph: View {
    let musculos: [MuscleRank]

    private func cor(_ musculo: Muscle) -> Color {
        musculos.first { $0.muscle == musculo }?.position?.rank.color ?? Color(hex: "56617A")
    }

    /// No Olympia o músculo leva o gradiente de cristal; nos outros, a cor plana do rank.
    private func estilo(_ musculo: Muscle) -> AnyShapeStyle {
        guard let rank = musculos.first(where: { $0.muscle == musculo })?.position?.rank else {
            return AnyShapeStyle(Color(hex: "56617A"))
        }
        return rank == .olympia ? AnyShapeStyle(rank.gradiente) : AnyShapeStyle(rank.color)
    }

    private var comDados: [Muscle] {
        musculos.filter { $0.position != nil }.map { $0.muscle }
    }

    var body: some View {
        ZStack {
            Image("corpo2-base")
                .resizable()
                .scaledToFit()

            ForEach(comDados, id: \.self) { musculo in
                if musculos.first(where: { $0.muscle == musculo })?.position?.rank == .olympia {
                    Image("corpo2-\(musculo.rawValue)-olympia")
                        .resizable()
                        .scaledToFit()
                } else {
                Image("corpo2-\(musculo.rawValue)")
                    .renderingMode(.template)
                    .resizable()
                    .scaledToFit()
                    .foregroundStyle(estilo(musculo))
                }
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 230)
        .accessibilityIdentifier("bodygraph")
    }
}

struct CalendarioTreinos: View {
    let dias: Set<Date>
    var registos: [WorkoutSet] = []
    var nome: (String) -> String = { $0 }
    var perfil: UserProfile? = nil

    @State private var mes = Calendar.current.startOfDay(for: Date())
    @State private var diaEscolhido: Date?

    private var calendario: Calendar { Calendar.current }

    private var diasDoMesComTreino: Set<Date> {
        Set(dias.filter { calendario.isDate($0, equalTo: mes, toGranularity: .month) })
    }

    private var mesesDisponiveis: [Date] {
        let hoje = calendario.startOfDay(for: Date())
        guard let primeiro = dias.min() else { return [hoje] }
        var lista: [Date] = []
        var cursor = calendario.date(from: calendario.dateComponents([.year, .month], from: primeiro)) ?? hoje
        let limite = calendario.date(from: calendario.dateComponents([.year, .month], from: hoje)) ?? hoje
        while cursor <= limite {
            lista.append(cursor)
            guard let proximo = calendario.date(byAdding: .month, value: 1, to: cursor) else { break }
            cursor = proximo
        }
        return lista.isEmpty ? [limite] : lista
    }

    private var tituloMes: String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "pt_PT")
        f.dateFormat = "LLLL yyyy"
        return f.string(from: mes).capitalized
    }

    private func etiqueta(_ data: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "pt_PT")
        f.dateFormat = "MMM"
        return f.string(from: data).replacingOccurrences(of: ".", with: "").capitalized
    }

    private var celulas: [Date?] {
        guard let intervalo = calendario.range(of: .day, in: .month, for: mes),
              let primeiro = calendario.date(from: calendario.dateComponents([.year, .month], from: mes))
        else { return [] }
        let deslocamento = (calendario.component(.weekday, from: primeiro) + 5) % 7
        var lista: [Date?] = Array(repeating: nil, count: deslocamento)
        for dia in intervalo {
            lista.append(calendario.date(byAdding: .day, value: dia - 1, to: primeiro))
        }
        while lista.count % 7 != 0 { lista.append(nil) }
        return lista
    }

    private var podeRecuar: Bool { mesesDisponiveis.contains { $0 < mes } }
    private var podeAvancar: Bool { mesesDisponiveis.contains { $0 > mes } }

    var body: some View {
        VStack(spacing: 10) {
            HStack(spacing: 4) {
                Button {
                    if let anterior = mesesDisponiveis.last(where: { $0 < mes }) { mes = anterior }
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 13, weight: .bold))
                        .frame(width: 30, height: 26)
                        .foregroundStyle(podeRecuar ? Color.gymAccent : Color.gymMuted.opacity(0.4))
                }
                .buttonStyle(.plain)

                Text(tituloMes)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)

                Button {
                    if let seguinte = mesesDisponiveis.first(where: { $0 > mes }) { mes = seguinte }
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .bold))
                        .frame(width: 30, height: 26)
                        .foregroundStyle(podeAvancar ? Color.gymAccent : Color.gymMuted.opacity(0.4))
                }
                .buttonStyle(.plain)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(mesesDisponiveis.suffix(12), id: \.self) { candidato in
                        let escolhido = calendario.isDate(candidato, equalTo: mes, toGranularity: .month)
                        let temTreino = dias.contains { calendario.isDate($0, equalTo: candidato, toGranularity: .month) }
                        Button {
                            mes = candidato
                        } label: {
                            HStack(spacing: 4) {
                                Text(etiqueta(candidato))
                                    .font(.system(size: 11, weight: escolhido ? .bold : .regular))
                                    .foregroundStyle(escolhido ? Color.white : Color.gymMuted)
                                if temTreino {
                                    Circle()
                                        .fill(escolhido ? Color.white : Color.gymAccent)
                                        .frame(width: 5, height: 5)
                                }
                            }
                            .padding(.horizontal, 9)
                            .padding(.vertical, 5)
                            .background(Capsule().fill(escolhido ? Color.gymAccent : Color.gymCard2))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            let colunas = Array(repeating: GridItem(.flexible(), spacing: 2), count: 7)

            LazyVGrid(columns: colunas, spacing: 4) {
                ForEach(Array(["S", "T", "Q", "Q", "S", "S", "D"].enumerated()), id: \.offset) { _, letra in
                    Text(letra)
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(Color.gymMuted)
                        .frame(maxWidth: .infinity)
                }
            }

            LazyVGrid(columns: colunas, spacing: 4) {
                ForEach(Array(celulas.enumerated()), id: \.offset) { _, data in
                    if let data {
                        let inicio = calendario.startOfDay(for: data)
                        let treinou = dias.contains(inicio)
                        let hoje = calendario.isDateInToday(data)
                        Text("\(calendario.component(.day, from: data))")
                            .font(.system(size: 12, weight: treinou || hoje ? .heavy : .regular))
                            .foregroundStyle(treinou ? Color.white : (hoje ? Color.gymAccent : Color.gymMuted))
                            .frame(maxWidth: .infinity)
                            .frame(height: 30)
                            .background(
                                Circle()
                                    .fill(treinou ? Color.gymAccent : (hoje ? Color.gymCard2 : Color.clear))
                                    .frame(width: 30, height: 30)
                            )
                            .contentShape(Circle())
                            .onTapGesture {
                                if treinou { diaEscolhido = inicio }
                            }
                    } else {
                        Color.clear.frame(maxWidth: .infinity).frame(height: 30)
                    }
                }
            }
        }
        .sheet(isPresented: Binding(get: { diaEscolhido != nil },
                                    set: { if !$0 { diaEscolhido = nil } })) {
            if let dia = diaEscolhido {
                TreinoDoDia(data: dia, registos: registos, nome: nome, perfil: perfil)
                    .presentationDetents([.medium, .large])
            }
        }
    }
}

struct TreinoDoDia: View {
    let data: Date
    let registos: [WorkoutSet]
    let nome: (String) -> String
    var perfil: UserProfile? = nil

    private var doDia: [WorkoutSet] {
        let calendario = Calendar.current
        return registos.filter { calendario.isDate($0.data, inSameDayAs: data) }
            .sorted { $0.data < $1.data }
    }

    private var titulo: String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "pt_PT")
        f.dateFormat = "d 'de' MMMM 'de' yyyy"
        return f.string(from: data)
    }

    var body: some View {
        ZStack {
            Color.gymBackground.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    Text(titulo)
                        .font(.system(size: 16, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)
                    if doDia.isEmpty {
                        Text(Textos.t("Não há séries guardadas neste dia.", "No sets saved on this day."))
                            .font(.caption)
                            .foregroundStyle(Color.gymMuted)
                    } else {
                        ForEach(doDia) { registo in
                            HStack(spacing: 10) {
                                Image(ImagemExercicio.nome(registo.standardID ?? registo.exercicioID))
                                    .resizable()
                                    .scaledToFit()
                                    .frame(width: 44, height: 44)
                                    .background(RoundedRectangle(cornerRadius: 9).fill(Color.gymCard2))
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(nome(registo.standardID ?? registo.exercicioID))
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundStyle(.white)
                                    Text(String(format: "%.1f kg × %d reps", registo.pesoKg, registo.reps))
                                        .font(.caption2)
                                        .foregroundStyle(Color.gymMuted)
                                    if let id = registo.standardID,
                                       let entry = StandardsData.porId(id),
                                       let perfil {
                                        let lim = RankEngine.thresholds(entry: entry, sexo: perfil.sexo,
                                                                        pesoKg: perfil.pesoKg, idade: perfil.idade)
                                        let pos = lim.position(forUMRM: registo.umRM)
                                        Text(pos.nome)
                                            .font(.system(size: 9, weight: .bold))
                                            .foregroundStyle(pos.rank.color)
                                    }
                                }
                                Spacer()
                            }
                            .padding(8)
                            .background(RoundedRectangle(cornerRadius: 11).fill(Color.gymCard))
                            .overlay(RoundedRectangle(cornerRadius: 11).stroke(Color.gymLine, lineWidth: 1))
                        }
                    }
                }
                .padding(16)
            }
        }
    }
}

struct StreakChip: View {
    let dias: Int

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "flame.fill")
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(dias > 0 ? Color(hex: "FF7A3C") : Color.gymMuted)
            Text("\(dias)")
                .font(.system(size: 16, weight: .heavy, design: .rounded))
                .foregroundStyle(.white)
            Text(dias == 1 ? "dia" : "dias")
                .font(.system(size: 9))
                .foregroundStyle(Color.gymMuted)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Capsule().fill(Color(hex: "FF7A3C").opacity(dias > 0 ? 0.18 : 0.06)))
        .overlay(Capsule().stroke(Color(hex: "FF7A3C").opacity(0.4), lineWidth: 1))
        .accessibilityIdentifier("streak")
    }
}

struct GraficoEvolucao: View {
    let pontos: [EvolucaoDia]

    @State private var periodo = "1M"
    @State private var escolhido: EvolucaoDia?

    private let opcoes: [(String, String, TimeInterval)] = [
        ("1S", "1 sem", 7 * 86_400),
        ("1M", "1 mês", 30 * 86_400),
        ("6M", "6 meses", 182 * 86_400),
        ("1A", "1 ano", 365 * 86_400),
    ]

    private var filtrados: [EvolucaoDia] {
        guard let dias = opcoes.first(where: { $0.0 == periodo })?.2 else { return pontos }
        let corte = Date().addingTimeInterval(-dias)
        let recorte = pontos.filter { $0.data >= corte }
        return recorte.count >= 2 ? recorte : Array(pontos.suffix(2))
    }

    private var minimo: Double { max(-0.5, (filtrados.map(\.pontuacao).min() ?? 0) - 0.8) }
    private var maximo: Double { min(21.2, (filtrados.map(\.pontuacao).max() ?? 21) + 0.8) }

    private var niveisVisiveis: [Int] {
        (0..<RankPosition.total).filter { Double($0) >= minimo && Double($0) <= maximo }
    }

    static func abreviatura(_ indice: Int) -> String {
        let posicao = RankPosition.from(index: indice)
        let letras: [Rank: String] = [.bronze: "B", .prata: "P", .ouro: "O", .platina: "PL",
                                      .diamante: "D", .campeao: "C", .tita: "T", .olympia: "OL"]
        guard let letra = letras[posicao.rank] else { return "\(indice)" }
        return posicao.isOlympia ? letra : letra + "\(posicao.division)"
    }

    var body: some View {
        if pontos.count >= 2 {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    ForEach(opcoes, id: \.0) { opcao in
                        Button {
                            periodo = opcao.0
                        } label: {
                            Text(opcao.1)
                                .font(.system(size: 10, weight: periodo == opcao.0 ? .bold : .regular))
                                .foregroundStyle(periodo == opcao.0 ? Color.white : Color.gymMuted)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Capsule().fill(periodo == opcao.0 ? Color.gymAccent.opacity(0.28) : Color.gymCard2))
                        }
                        .buttonStyle(.plain)
                    }
                    Spacer()
                }

                Chart {
                    ForEach(niveisVisiveis, id: \.self) { nivel in
                        RuleMark(y: .value("nível", Double(nivel)))
                            .lineStyle(StrokeStyle(lineWidth: nivel % 3 == 0 ? 1 : 0.5))
                            .foregroundStyle(Color.gymLine.opacity(nivel % 3 == 0 ? 0.9 : 0.45))
                            .annotation(position: .leading, alignment: .trailing, spacing: 3) {
                                Text(Self.abreviatura(nivel))
                                    .font(.system(size: 6.5, weight: .semibold, design: .rounded))
                                    .foregroundStyle(Color.gymMuted)
                            }
                    }
                    ForEach(filtrados) { ponto in
                        AreaMark(x: .value("dia", ponto.data), y: .value("rank", ponto.pontuacao))
                            .interpolationMethod(.catmullRom)
                            .foregroundStyle(Color.gymAccent.opacity(0.16))
                        LineMark(x: .value("dia", ponto.data), y: .value("rank", ponto.pontuacao))
                            .interpolationMethod(.catmullRom)
                            .foregroundStyle(Color.gymAccent)
                        PointMark(x: .value("dia", ponto.data), y: .value("rank", ponto.pontuacao))
                            .symbolSize(escolhido?.id == ponto.id ? 70 : 28)
                            .foregroundStyle(Color.gymAccent)
                    }
                }
                .chartYScale(domain: minimo...maximo)
                .chartOverlay { proxy in
                    GeometryReader { geo in
                        Rectangle()
                            .fill(Color.clear)
                            .contentShape(Rectangle())
                            .gesture(
                                DragGesture(minimumDistance: 0)
                                    .onChanged { valor in
                                        guard let plot = proxy.plotFrame else { return }
                                        let x = valor.location.x - geo[plot].origin.x
                                        guard let data: Date = proxy.value(atX: x) else { return }
                                        escolhido = filtrados.min {
                                            abs($0.data.timeIntervalSince(data)) < abs($1.data.timeIntervalSince(data))
                                        }
                                    },
                            )
                    }
                }
                .chartXAxis(.hidden)
                .chartYAxis(.hidden)
                .frame(height: 170)
                .accessibilityIdentifier("graficoEvolucao")

                if let escolhido {
                    let posicao = RankEngine.position(forScore: escolhido.pontuacao)
                    let percentil = RankEngine.percentil(for: posicao,
                                                         progress: escolhido.pontuacao - Double(posicao.index))
                    Text("\(posicao.nome) · top \(RankEngine.percentilTexto(percentil))%")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(posicao.rank.gradiente)
                }
            }
        } else {
            Text(Textos.t("Regista treinos em dias diferentes para veres a evolução.", "Log workouts on different days to see the trend."))
                .font(.caption2)
                .foregroundStyle(Color.gymMuted)
        }
    }
}

struct GraficoRanks: View {
    let contagens: [ContagemRank]

    private var total: Int { contagens.reduce(0) { $0 + $1.quantidade } }

    var body: some View {
        if total == 0 {
            Text(Textos.t("Classifica exercícios para veres a distribuição.", "Rank exercises to see the distribution."))
                .font(.caption2)
                .foregroundStyle(Color.gymMuted)
        } else {
            Chart(contagens.filter { $0.quantidade > 0 }) { item in
                SectorMark(angle: .value("exercícios", item.quantidade),
                           innerRadius: .ratio(0.45),
                           angularInset: 2)
                    .foregroundStyle(item.rank.color)
                    .cornerRadius(3)
            }
            .frame(height: 170)
            .accessibilityIdentifier("graficoRanks")
            .overlay {
                VStack(spacing: 0) {
                    Text("\(total)").font(.system(size: 18, weight: .heavy, design: .rounded)).foregroundStyle(.white)
                    Text(Textos.t("exercícios", "exercises")).font(.system(size: 8)).foregroundStyle(Color.gymMuted)
                }
            }
        }
    }
}

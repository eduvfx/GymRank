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
                Image("corpo2-\(musculo.rawValue)")
                    .renderingMode(.template)
                    .resizable()
                    .scaledToFit()
                    .foregroundStyle(estilo(musculo))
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
                TreinoDoDia(data: dia, registos: registos, nome: nome)
                    .presentationDetents([.medium, .large])
            }
        }
    }
}

struct TreinoDoDia: View {
    let data: Date
    let registos: [WorkoutSet]
    let nome: (String) -> String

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
                        Text("Não há séries guardadas neste dia.")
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

    var body: some View {
        if pontos.count >= 2 {
            Chart(pontos) { ponto in
                LineMark(x: .value("dia", ponto.data), y: .value("rank", ponto.pontuacao))
                    .interpolationMethod(.catmullRom)
                    .foregroundStyle(Color.gymAccent)
                AreaMark(x: .value("dia", ponto.data), y: .value("rank", ponto.pontuacao))
                    .interpolationMethod(.catmullRom)
                    .foregroundStyle(Color.gymAccent.opacity(0.18))
            }
            .chartYScale(domain: 0...22)
            .chartYAxis {
                AxisMarks(values: [0, 5, 10, 15, 21]) { _ in
                    AxisGridLine().foregroundStyle(Color.gymLine.opacity(0.35))
                    AxisValueLabel().font(.system(size: 7))
                }
            }
            .background(linhasDeRank)
            .frame(height: 190)
            .accessibilityIdentifier("graficoEvolucao")
        } else {
            Text("Regista treinos em dias diferentes para veres a evolução.")
                .font(.caption2)
                .foregroundStyle(Color.gymMuted)
        }
    }
}

extension GraficoEvolucao {
    /// Abreviatura do nível: B1, P2, O3, PL1, D2, C1, T3, OL.
    static func abreviatura(_ indice: Int) -> String {
        let posicao = RankPosition.from(index: indice)
        let letras: [Rank: String] = [.bronze: "B", .prata: "P", .ouro: "O", .platina: "PL",
                                      .diamante: "D", .campeao: "C", .tita: "T", .olympia: "OL"]
        guard let letra = letras[posicao.rank] else { return "\(indice)" }
        return posicao.isOlympia ? letra : letra + "\(posicao.division)"
    }

    /// Vinte e duas linhas, uma por nível, com a etiqueta do rank à esquerda.
    var linhasDeRank: some View {
        GeometryReader { geo in
            let altura = geo.size.height
            let larguraEtiqueta: CGFloat = 22
            ZStack(alignment: .topLeading) {
                ForEach(0..<RankPosition.total, id: \.self) { indice in
                    let y = altura - (CGFloat(indice) / 21.0) * altura
                    let posicao = RankPosition.from(index: indice)
                    HStack(spacing: 2) {
                        Text(Self.abreviatura(indice))
                            .font(.system(size: 6.5, weight: .semibold, design: .rounded))
                            .foregroundStyle(posicao.rank.color.opacity(0.75))
                            .frame(width: larguraEtiqueta, alignment: .trailing)
                        Rectangle()
                            .fill(posicao.rank.color.opacity(indice % 3 == 0 ? 0.22 : 0.10))
                            .frame(height: 0.6)
                    }
                    .offset(x: 0, y: min(max(y - 3, 0), altura - 8))
                }
            }
            .padding(.leading, 2)
        }
        .allowsHitTesting(false)
    }
}

struct GraficoRanks: View {
    let contagens: [ContagemRank]

    private var total: Int { contagens.reduce(0) { $0 + $1.quantidade } }

    var body: some View {
        if total == 0 {
            Text("Classifica exercícios para veres a distribuição.")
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
                    Text("exercícios").font(.system(size: 8)).foregroundStyle(Color.gymMuted)
                }
            }
        }
    }
}

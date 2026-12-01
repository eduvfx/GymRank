import SwiftUI
import Charts

struct BodyGraph: View {
    let partes: [BodyPartRank]

    private func cor(_ parte: BodyPart) -> Color {
        partes.first { $0.part == parte }?.position?.rank.color ?? Color.gymMuted
    }

    private func temDados(_ parte: BodyPart) -> Bool {
        partes.first { $0.part == parte }?.position != nil
    }

    var body: some View {
        ZStack {
            Image("corpo-base")
                .resizable()
                .scaledToFit()

            ForEach(BodyPart.allCases, id: \.self) { parte in
                Image("corpo-\(parte.rawValue)")
                    .resizable()
                    .scaledToFit()
                    .renderingMode(.template)
                    .foregroundStyle(cor(parte))
                    .opacity(temDados(parte) ? 1 : 0.22)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 210)
        .accessibilityIdentifier("bodygraph")
    }
}

struct CalendarioTreinos: View {
    let dias: Set<Date>

    @State private var mes = Date()

    private var calendario: Calendar { Calendar.current }

    private var tituloMes: String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "pt_PT")
        f.dateFormat = "LLLL yyyy"
        return f.string(from: mes).capitalized
    }

    private var diasDoMes: [Date?] {
        guard let intervalo = calendario.range(of: .day, in: .month, for: mes),
              let primeiro = calendario.date(from: calendario.dateComponents([.year, .month], from: mes))
        else { return [] }
        let deslocamento = (calendario.component(.weekday, from: primeiro) + 5) % 7
        var celulas: [Date?] = Array(repeating: nil, count: deslocamento)
        for dia in intervalo {
            celulas.append(calendario.date(byAdding: .day, value: dia - 1, to: primeiro))
        }
        return celulas
    }

    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Button { mes = calendario.date(byAdding: .month, value: -1, to: mes) ?? mes } label: {
                    Image(systemName: "chevron.left").foregroundStyle(Color.gymAccent)
                }
                Spacer()
                Text(tituloMes).font(.system(size: 13, weight: .bold)).foregroundStyle(.white)
                Spacer()
                Button { mes = calendario.date(byAdding: .month, value: 1, to: mes) ?? mes } label: {
                    Image(systemName: "chevron.right").foregroundStyle(Color.gymAccent)
                }
            }

            HStack(spacing: 0) {
                ForEach(Array(["S", "T", "Q", "Q", "S", "S", "D"].enumerated()), id: \.offset) { _, letra in
                    Text(letra).font(.system(size: 9, weight: .bold))
                        .foregroundStyle(Color.gymMuted)
                        .frame(maxWidth: .infinity)
                }
            }

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 7), spacing: 4) {
                ForEach(Array(diasDoMes.enumerated()), id: \.offset) { _, data in
                    if let data {
                        let treinou = dias.contains(calendario.startOfDay(for: data))
                        Text("\(calendario.component(.day, from: data))")
                            .font(.system(size: 10, weight: treinou ? .heavy : .regular))
                            .foregroundStyle(treinou ? Color.white : Color.gymMuted)
                            .frame(width: 22, height: 22)
                            .background(Circle().fill(treinou ? Color.gymAccent : Color.clear))
                    } else {
                        Color.clear.frame(width: 22, height: 22)
                    }
                }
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
            .frame(height: 120)
            .accessibilityIdentifier("graficoEvolucao")
        } else {
            Text("Regista treinos em dias diferentes para veres a evolução.")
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

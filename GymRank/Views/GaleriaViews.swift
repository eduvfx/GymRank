import SwiftUI
import SwiftData

struct GaleriaRanksView: View {
    let profile: UserProfile

    @Query private var exercises: [Exercise]
    @Query private var sets: [WorkoutSet]

    private var resumo: RankSummary {
        RankSummary.compute(profile: profile, sets: sets, exercises: exercises)
    }

    private let colunas = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]

    var body: some View {
        ZStack {
            Color.gymBackground.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    SectionTitle(text: "Distribuição dos teus ranks")
                    GymCard {
                        GraficoRanks(contagens: Progresso.contagemPorRank(resumo))
                    }

                    SectionTitle(text: "Galeria (\(resumo.exercises.count))")
                    if resumo.exercises.isEmpty {
                        GymCard {
                            Text("Ainda não tens exercícios classificados.")
                                .font(.caption).foregroundStyle(Color.gymMuted)
                        }
                    } else {
                        LazyVGrid(columns: colunas, spacing: 10) {
                            ForEach(resumo.exercises.sorted { $0.score > $1.score }) { item in
                                cartao(item)
                            }
                        }
                    }
                }
                .padding(16)
            }
        }
        .navigationTitle("Galeria de ranks")
        .navigationBarTitleDisplayMode(.inline)
        .accessibilityIdentifier("galeriaRanks")
    }

    private func cartao(_ item: ExerciseRank) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Image("exercicio-\(item.exercise.standardID)-fim")
                .resizable()
                .scaledToFit()
                .frame(maxWidth: .infinity)
                .frame(height: 90)
                .background(RoundedRectangle(cornerRadius: 10).fill(Color.gymCard2))

            Text(item.exercise.nome)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.white)
                .lineLimit(2)

            HStack(spacing: 6) {
                RankBadge(position: item.position, compact: true)
                Spacer()
                Text("\(item.position.isOlympia ? item.olympiaPoints : Progresso.lp(progresso: item.progress))")
                    .font(.system(size: 10, weight: .heavy, design: .rounded))
                    .foregroundStyle(item.position.rank.color)
            }
            Text(item.position.isOlympia ? "pontos" : "LP")
                .font(.system(size: 8))
                .foregroundStyle(Color.gymMuted)
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 13).fill(Color.gymCard))
        .overlay(RoundedRectangle(cornerRadius: 13).stroke(Color.gymLine, lineWidth: 1))
    }
}

struct CatalogoView: View {
    let profile: UserProfile

    @Query private var exercises: [Exercise]
    @Query private var sets: [WorkoutSet]
    @State private var procura = ""
    @State private var parteFiltrada: BodyPart?
    @State private var musculosFiltrados: Set<Muscle> = []

    private var resumo: RankSummary {
        RankSummary.compute(profile: profile, sets: sets, exercises: exercises)
    }

    private var filtrados: [Exercise] {
        var base = exercises.sorted { $0.nome < $1.nome }
        if !musculosFiltrados.isEmpty {
            base = base.filter { exercicio in
                guard let musculo = exercicio.standard?.musculo else { return false }
                return musculosFiltrados.contains(musculo)
            }
        }
        let ordenados = Popularidade.ordenar(base)
        guard !procura.isEmpty else { return ordenados }
        return ordenados.filter { $0.nome.localizedCaseInsensitiveContains(procura) }
    }

    var body: some View {
        ZStack {
            Color.gymBackground.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    BotaoFiltroMusculo(
                        musculos: $musculosFiltrados,
                        total: { escolha in
                            exercises.filter { ex in
                                guard let m = ex.standard?.musculo else { return false }
                                return escolha.isEmpty || escolha.contains(m)
                            }.count
                        },
                        aplicar: {}
                    )
                    ForEach(filtrados) { exercise in
                        NavigationLink {
                            ExerciseDetailView(profile: profile, exercise: exercise)
                        } label: {
                            linha(exercise)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(16)
            }
        }
        .searchable(text: $procura, prompt: "Procurar exercício")
        .navigationTitle("Exercícios")
        .navigationBarTitleDisplayMode(.inline)
        .accessibilityIdentifier("catalogo")
    }

    private func linha(_ exercise: Exercise) -> some View {
        let item = resumo.rank(for: exercise.standardID)
        return HStack(spacing: 10) {
            Image("exercicio-\(exercise.standardID)-fim")
                .resizable()
                .scaledToFit()
                .frame(width: 52, height: 52)
                .background(RoundedRectangle(cornerRadius: 9).fill(Color.gymCard2))
            VStack(alignment: .leading, spacing: 2) {
                Text(exercise.nome)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
                HStack(spacing: 5) {
                    if let musculo = exercise.standard?.musculo {
                        Image("musculo-\(musculo.rawValue)")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 14, height: 14)
                        Text(musculo.nome)
                            .font(.caption2)
                            .foregroundStyle(Color(hex: "9AA6BE"))
                    }
                    Text(item == nil ? "· sem registos" : "· classificado")
                        .font(.caption2)
                        .foregroundStyle(Color.gymMuted)
                }
            }
            Spacer()
            if let item {
                VStack(alignment: .trailing, spacing: 3) {
                    RankBadge(position: item.position, compact: true)
                    Text(item.position.isOlympia ? "\(item.olympiaPoints) pts"
                                                 : "\(Progresso.lp(progresso: item.progress)) LP")
                        .font(.system(size: 9, weight: .bold, design: .rounded))
                        .foregroundStyle(item.position.rank.color)
                }
            }
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color.gymCard))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.gymLine, lineWidth: 1))
    }
}

struct FiltroMusculos: View {
    @Binding var parte: BodyPart?

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 7) {
                chip("Todos", ativo: parte == nil) { parte = nil }
                ForEach(BodyPart.allCases, id: \.self) { item in
                    chip(item.nome, ativo: parte == item) { parte = item }
                }
            }
            .padding(.horizontal, 2)
        }
    }

    private func chip(_ texto: String, ativo: Bool, acao: @escaping () -> Void) -> some View {
        Button(action: acao) {
            Text(texto)
                .font(.system(size: 11, weight: ativo ? .bold : .medium))
                .foregroundStyle(ativo ? Color.white : Color.gymMuted)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Capsule().fill(ativo ? Color.gymAccent : Color.gymCard))
                .overlay(Capsule().stroke(Color.gymLine, lineWidth: ativo ? 0 : 1))
        }
        .buttonStyle(.plain)
    }
}

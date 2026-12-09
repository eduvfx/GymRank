//
//  RootView.swift
//  GymRank
//
//  Decide entre o assistente de perfil (primeiro arranque) e o separador principal,
//  e semeia o catálogo de exercícios na primeira execução.
//

import SwiftUI
import SwiftData

struct RootView: View {
    @Environment(\.modelContext) private var context
    @Query private var profiles: [UserProfile]
    @Query private var exercises: [Exercise]
    @Query private var registos: [WorkoutSet]
    @State private var jaCompleto = false
    @State private var sessao = Sessao.carregar()
    @State private var treinoAberto = false
    @State private var aCancelar = false
    @Query private var sessoesTreino: [TrainingSession]
    @AppStorage("idioma") private var idioma = "pt"

    var body: some View {
        Group {
            if let profile = profiles.first, profile.isComplete || jaCompleto {
                MainTabView(profile: profile)
                    .safeAreaInset(edge: .bottom) {
                        if let activa = sessao {
                            barraSessao(activa)
                        }
                    }
                    .fullScreenCover(isPresented: $treinoAberto) {
                        if let activa = sessao,
                           let guardada = sessoesTreino.last(where: { $0.rotinaUID == activa.uid }) {
                            ActiveWorkoutView(sessao: guardada)
                        }
                    }
            } else {
                OnboardingView(existing: profiles.first)
            }
        }
        .onAppear {
            if profiles.first?.isComplete == true { jaCompleto = true }
            if ProcessInfo.processInfo.arguments.contains("semSessao") {
                Sessao.limpar()
            }
            sessao = Sessao.carregar()
        }
        .onChange(of: profiles.first?.isComplete ?? false) { _, novo in
            if novo { jaCompleto = true }
        }
        .id(idioma)
        .preferredColorScheme(.dark)
        .tint(Color.gymAccent)
        .task {
            seedExercisesIfNeeded()
            migrarPontuacoes()
        }
    }

    /// Semeia o catálogo com os exercícios que têm rank publicado (pacote incluído, offline).
    private func migrarPontuacoes() {
        guard let perfil = profiles.first else { return }
        let pendentes = registos.filter { $0.pontuacaoGuardada == nil }
        guard !pendentes.isEmpty else { return }
        for registo in pendentes {
            guard let id = registo.standardID, let entry = StandardsData.porId(id) else { continue }
            registo.pontuacaoGuardada = SnapshotRank.pontuacao(pesoKg: registo.pesoKg,
                                                              reps: max(1, registo.reps),
                                                              entry: entry, perfil: perfil)
        }
        try? context.save()
    }

    private func seedExercisesIfNeeded() {
        let catalogo = Set(StandardsData.all.map { $0.id })
        var mudou = false

        for exercise in exercises where !catalogo.contains(exercise.standardID) {
            context.delete(exercise)
            mudou = true
        }

        let existentes = Set(exercises.map { $0.standardID })
        for entry in StandardsData.all where !existentes.contains(entry.id) {
            context.insert(Exercise(nome: entry.nome, parte: entry.parte, standardID: entry.id))
            mudou = true
        }

        for exercise in exercises {
            guard let entry = StandardsData.porId(exercise.standardID) else { continue }
            if exercise.parte != entry.parte || exercise.nome != entry.nome {
                exercise.parte = entry.parte
                exercise.nome = entry.nome
                mudou = true
            }
        }

        if mudou { try? context.save() }
    }
    @ViewBuilder
    private func barraSessao(_ activa: SessaoGuardada) -> some View {
        TimelineView(.periodic(from: .now, by: 1)) { contexto in
            let decorrido = max(0, Int(contexto.date.timeIntervalSince(activa.inicio)))
            let restante = activa.descansoFim.map { max(0, Int($0.timeIntervalSince(contexto.date).rounded())) } ?? 0
            HStack(spacing: 10) {
                Text(Textos.t("Sessão em curso", "Current session"))
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
                Text(String(format: "%02d:%02d", decorrido / 60, decorrido % 60))
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Color.gymAccent)
                if restante > 0 {
                    Text("⏱ \(restante)s")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Color(hex: "F0B429"))
                }
                Spacer()
                Button {
                    aCancelar = true
                } label: {
                    Text("✕")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(Color(hex: "FF6B6B"))
                        .frame(width: 30, height: 30)
                        .background(Circle().fill(Color(hex: "FF6B6B").opacity(0.15)))
                }
                .buttonStyle(.plain)
                .alert(Textos.t("Cancelar o treino?", "Cancel this workout?"), isPresented: $aCancelar) {
                    Button(Textos.t("Voltar", "Back"), role: .cancel) { }
                    Button(Textos.t("Cancelar treino", "Cancel workout"), role: .destructive) {
                        Sessao.limpar()
                        sessao = nil
                        treinoAberto = false
                    }
                } message: {
                    Text(Textos.t("Perdes o que está registado nesta sessão.", "You lose everything recorded in this session."))
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 9)
            .background(Color(hex: "1D2432"))
            .contentShape(Rectangle())
            .onTapGesture { treinoAberto = true }
        }
    }

}

struct MainTabView: View {
    let profile: UserProfile

    @Query(sort: \Exercise.nome) private var exercises: [Exercise]

    var body: some View {
        TabView {
            NavigationStack {
                RoutinesView()
            }
            .tabItem { Label(Textos.t("Workouts", "Workouts"), systemImage: "list.bullet.rectangle") }

            NavigationStack {
                DashboardView(profile: profile)
            }
            .tabItem { Label(Textos.t("Ranks", "Ranks"), systemImage: "star.fill") }

            NavigationStack {
                CalculadoraRankView(profile: profile, exercises: exercises, preselect: nil)
            }
            .tabItem { Label(Textos.t("Calcular", "Calculate"), systemImage: "function") }

            NavigationStack {
                CatalogoView(profile: profile)
            }
            .tabItem { Label(Textos.t("Exercícios", "Exercises"), systemImage: "list.bullet") }

            NavigationStack {
                ProfileView(profile: profile)
            }
            .tabItem { Label(Textos.t("Perfil", "Profile"), systemImage: "person.crop.circle") }
        }
    }
}

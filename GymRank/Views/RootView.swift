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
    @State private var jaCompleto = false
    @AppStorage("idioma") private var idioma = "pt"

    var body: some View {
        Group {
            if let profile = profiles.first, profile.isComplete || jaCompleto {
                MainTabView(profile: profile)
            } else {
                OnboardingView(existing: profiles.first)
            }
        }
        .onAppear { if profiles.first?.isComplete == true { jaCompleto = true } }
        .onChange(of: profiles.first?.isComplete ?? false) { _, novo in
            if novo { jaCompleto = true }
        }
        .id(idioma)
        .preferredColorScheme(.dark)
        .tint(Color.gymAccent)
        .task { seedExercisesIfNeeded() }
    }

    /// Semeia o catálogo com os exercícios que têm rank publicado (pacote incluído, offline).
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

        if mudou { try? context.save() }
    }
}

struct MainTabView: View {
    let profile: UserProfile

    @Query(sort: \Exercise.nome) private var exercises: [Exercise]

    var body: some View {
        TabView {
            NavigationStack {
                DashboardView(profile: profile)
            }
            .tabItem { Label(Textos.t("Painel", "Dashboard"), systemImage: "circle.hexagongrid.fill") }

            NavigationStack {
                RoutinesView()
            }
            .tabItem { Label(Textos.t("Rotinas", "Routines"), systemImage: "list.bullet.rectangle") }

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

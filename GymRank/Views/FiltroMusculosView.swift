import SwiftUI

enum Popularidade {
    static let ordem: [String] = [
        "bench-press", "squat", "deadlift", "shoulder-press",
        "pull-ups", "dumbbell-bench-press", "dumbbell-curl", "sled-leg-press",
        "barbell-curl", "incline-dumbbell-bench-press", "incline-bench-press", "bent-over-row",
        "front-squat", "hex-bar-deadlift", "hip-thrust", "romanian-deadlift",
        "power-clean", "military-press", "sumo-deadlift", "clean-and-jerk",
        "ez-bar-curl", "lying-tricep-extension", "close-grip-bench-press", "snatch",
        "preacher-curl", "seated-shoulder-press", "barbell-shrug", "t-bar-row",
        "clean", "push-press", "smith-machine-bench-press", "decline-bench-press",
        "dips", "chin-ups", "dumbbell-shoulder-press", "dumbbell-lateral-raise",
        "dumbbell-row", "hammer-curl", "seated-dumbbell-shoulder-press", "dumbbell-bulgarian-split-squat",
        "goblet-squat", "dumbbell-fly", "dumbbell-shrug", "leg-extension",
        "horizontal-leg-press", "chest-press", "hack-squat", "machine-shoulder-press",
        "seated-leg-curl", "lying-leg-curl", "machine-calf-raise", "lat-pulldown",
        "tricep-pushdown", "seated-cable-row", "floor-press", "spoto-press",
        "wide-grip-bench-press", "barbell-lunge", "box-squat", "overhead-squat",
        "paused-squat", "smith-machine-squat", "split-squat", "sumo-squat",
        "thruster", "walking-lunge", "zercher-squat", "back-extension",
        "deficit-deadlift", "dumbbell-deadlift", "dumbbell-snatch", "hang-clean",
        "hang-power-clean", "hang-snatch", "muscle-snatch", "rack-pull",
        "behind-the-neck-press", "dumbbell-clean-and-press", "landmine-press", "one-arm-landmine-press",
        "push-jerk", "split-jerk", "concentration-curl", "incline-dumbbell-curl",
        "seated-dumbbell-curl", "single-leg-press", "cable-curl", "cheat-curl",
        "machine-bicep-curl", "spider-curl", "strict-curl", "incline-dumbbell-fly",
        "incline-dumbbell-press", "incline-iso-lateral-press", "bench-pull", "dumbbell-bench-pull",
        "pendlay-row", "renegade-row", "reverse-grip-bent-over-row", "dumbbell-front-squat",
        "barbell-glute-bridge", "cable-pull-through", "glute-kickback", "reverse-lunge",
        "dumbbell-romanian-deadlift", "good-morning", "single-leg-romanian-deadlift", "stiff-leg-deadlift",
        "dumbbell-tricep-extension", "overhead-cable-tricep-extension", "seated-dumbbell-tricep-extension", "skull-crusher",
        "one-arm-dumbbell-preacher-curl", "behind-the-back-barbell-shrug", "machine-shrug", "chest-supported-t-bar-row",
        "dumbbell-push-press", "seated-dip-machine", "cable-crunch", "russian-twist",
        "arnold-press", "front-raise", "barbell-front-raise", "cable-lateral-raise",
        "upright-row", "cable-hammer-curl", "incline-hammer-curl", "reverse-curl",
        "wrist-curl", "zottman-curl", "bulgarian-split-squat", "cable-crossover",
        "face-pull", "pec-deck", "reverse-fly", "single-leg-extension",
        "single-leg-seated-curl", "single-leg-lying-curl", "barbell-calf-raise", "dumbbell-calf-raise",
        "leg-press-calf-raise", "seated-calf-raise", "standing-calf-raise", "abductor-machine",
        "adductor-machine", "close-grip-lat-pulldown", "dumbbell-pullover", "one-arm-lat-pulldown",
        "reverse-grip-lat-pulldown", "straight-arm-pulldown", "cable-kickback", "tricep-kickback",
        "cable-row", "chest-supported-row", "one-arm-seated-cable-row", "barbell-drag-curl",
        "barbell-hack-squat", "barbell-power-shrug", "barbell-reverse-lunge", "bayesian-curl",
        "behind-back-wrist-curl", "behind-the-back-deadlift", "belt-squat", "bench-pin-press",
        "bent-over-dumbbell-row", "board-press", "cable-bicep-curl", "cable-hip-abduction",
        "cable-leg-extension", "cable-overhead-ext", "cable-shrug", "cable-woodchop",
        "cable-woodchopper", "chest-supported-dumbbell-row", "clean-and-press", "clean-high-pull",
        "clean-pull", "close-grip-dumbbell-bench-press", "close-grip-incline-bench-press", "decline-dumbbell-bench-press",
        "decline-dumbbell-fly", "dumbbell-decline-press", "dumbbell-external-rotation", "dumbbell-floor-press",
        "dumbbell-hang-clean", "dumbbell-high-pull", "dumbbell-lunge", "dumbbell-pullover-incline",
        "dumbbell-rear-lunge", "dumbbell-reverse-curl", "dumbbell-reverse-wrist-curl", "dumbbell-squat",
        "dumbbell-step-up", "dumbbell-thruster", "dumbbell-tricep-ext", "dumbbell-tricep-kickback",
        "dumbbell-z-press", "glute-ham-raise", "half-squat", "hex-bar-shrug",
        "high-cable-curl", "incline-cable-curl", "jefferson-deadlift", "jefferson-squat",
        "jm-press", "landmine-row", "landmine-squat", "log-press",
        "lying-cable-curl", "lying-dumbbell-tricep-extension", "machine-lateral-raise", "machine-row",
        "machine-tricep-extension", "meadows-row", "neck-curl", "neck-extension",
        "one-arm-cable-bicep-curl", "one-arm-pulldown", "overhead-cable-curl", "pallof-press",
        "pause-deadlift", "pause-squat", "pendulum-squat", "pin-squat",
        "power-snatch", "reverse-barbell-curl", "reverse-grip-bench-press", "reverse-grip-tricep-pushdown",
        "reverse-hyper", "reverse-wrist-curl", "safety-bar-squat", "shoulder-pin-press",
        "single-arm-db-press", "single-leg-deadlift", "single-leg-dumbbell-deadlift", "single-leg-seated-calf-raise",
        "sissy-squat-machine", "sled-press-calf-raise", "smith-machine-shrug", "smith-romanian-dl",
        "snatch-deadlift", "snatch-pull", "sots-press", "standing-leg-curl",
        "tate-press", "tempo-squat", "trap-bar-deadlift", "tricep-extension",
        "tricep-rope-pushdown", "vertical-leg-press", "viking-press", "yates-row",
        "z-press", "zercher-deadlift", "dumbbell-split-squat", "machine-back-extension",
        "dumbbell-side-bend", "machine-seated-crunch", "cable-upright-row", "dumbbell-upright-row",
        "cable-wrist-curl", "dumbbell-wrist-curl", "cable-external-rotation", "cable-reverse-fly",
        "dumbbell-face-pull", "machine-reverse-fly", "rear-delt-fly", "barbell-pullover",
        "bent-arm-barbell-pullover",
    ]

    static func posicao(_ id: String) -> Int {
        ordem.firstIndex(of: id) ?? ordem.count
    }

    static func ordenar(_ exercicios: [Exercise]) -> [Exercise] {
        exercicios.sorted {
            let a = posicao($0.standardID)
            let b = posicao($1.standardID)
            return a == b ? $0.nome < $1.nome : a < b
        }
    }
}

struct EscolherMusculoView: View {
    @Binding var musculos: Set<Muscle>
    var total: (Set<Muscle>) -> Int
    var aplicar: () -> Void
    @Environment(\.dismiss) private var dismiss

    private let colunas = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]

    var body: some View {
        NavigationStack {
            ZStack {
                Color.gymBackground.ignoresSafeArea()
                VStack(spacing: 0) {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 12) {
                            ForEach(BodyPart.allCases, id: \.self) { grupo in
                                let musculosDoGrupo = Muscle.allCases.filter { $0.grupo == grupo }
                                if !musculosDoGrupo.isEmpty {
                                    SectionTitle(text: grupo.nome)
                                    LazyVGrid(columns: colunas, spacing: 10) {
                                        ForEach(musculosDoGrupo, id: \.self) { item in
                                            cartao(item)
                                        }
                                    }
                                }
                            }
                        }
                        .padding(16)
                    }

                    VStack(spacing: 10) {
                        Button {
                            aplicar()
                            dismiss()
                        } label: {
                            Text("MOSTRAR \(total(musculos)) RESULTADOS")
                                .font(.system(size: 14, weight: .heavy))
                                .foregroundStyle(.black)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 15)
                                .background(RoundedRectangle(cornerRadius: 14).fill(Color.gymAccent))
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("aplicarMusculos")

                        Button {
                            musculos.removeAll()
                        } label: {
                            Text("LIMPAR FILTROS")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(musculos.isEmpty ? Color.gymMuted : .white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 13)
                                .background(RoundedRectangle(cornerRadius: 14).fill(Color.gymCard))
                        }
                        .buttonStyle(.plain)
                        .disabled(musculos.isEmpty)
                    }
                    .padding(16)
                }
            }
            .navigationTitle("Grupo muscular")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(Color.gymMuted)
                    }
                }
            }
        }
    }

    private func cartao(_ item: Muscle) -> some View {
        let ativo = musculos.contains(item)
        return Button {
            if ativo { musculos.remove(item) } else { musculos.insert(item) }
        } label: {
            HStack(spacing: 10) {
                Image("musculo-\(item.rawValue)")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 44, height: 44)
                Text(item.nome)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(ativo ? Color.white : Color(hex: "C9D0DE"))
                    .lineLimit(2)
                    .minimumScaleFactor(0.85)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, minHeight: 62)
            .background(RoundedRectangle(cornerRadius: 14).fill(ativo ? Color.gymAccent.opacity(0.28) : Color.gymCard))
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(ativo ? Color.gymAccent : Color.gymLine, lineWidth: ativo ? 2 : 1)
            )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("musculo-filtro-\(item.rawValue)")
    }
}

struct BotaoFiltroMusculo: View {
    @Binding var musculos: Set<Muscle>
    var total: (Set<Muscle>) -> Int
    var aplicar: () -> Void

    @State private var abrir = false
    @State private var rascunho: Set<Muscle> = []

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            botao
            if !musculos.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(musculos.sorted { $0.nome < $1.nome }, id: \.self) { musculo in
                            HStack(spacing: 4) {
                                Image("musculo-\(musculo.rawValue)")
                                    .resizable()
                                    .scaledToFit()
                                    .frame(width: 14, height: 14)
                                Text(musculo.nome)
                                    .font(.system(size: 10.5, weight: .semibold))
                                    .foregroundStyle(.white)
                                Button {
                                    musculos.remove(musculo)
                                    aplicar()
                                } label: {
                                    Image(systemName: "xmark")
                                        .font(.system(size: 7, weight: .black))
                                        .foregroundStyle(Color.gymMuted)
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(Color.gymAccent.opacity(0.18)))
                            .overlay(Capsule().stroke(Color.gymAccent.opacity(0.5), lineWidth: 1))
                        }
                    }
                    .padding(.horizontal, 2)
                }
            }
        }
        .sheet(isPresented: $abrir) {
            EscolherMusculoView(musculos: $rascunho, total: total) {
                musculos = rascunho
                aplicar()
            }
        }
        .accessibilityIdentifier("abrirFiltroMusculo")
    }

    private var botao: some View {
        Button {
            rascunho = musculos
            abrir = true
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "line.3.horizontal.decrease.circle")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(musculos.isEmpty ? Color.gymMuted : Color.gymAccent)
                Text(musculos.isEmpty ? "Filtrar por músculo" : "\(musculos.count) músculo\(musculos.count > 1 ? "s" : "")")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(musculos.isEmpty ? Color.gymMuted : .white)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(Color.gymMuted)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(RoundedRectangle(cornerRadius: 11).fill(Color.gymCard))
            .overlay(RoundedRectangle(cornerRadius: 11).stroke(Color.gymLine, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}

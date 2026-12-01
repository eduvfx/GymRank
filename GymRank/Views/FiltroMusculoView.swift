import SwiftUI

struct EscolherMusculoView: View {
    @Binding var musculo: Muscle?
    @Environment(\.dismiss) private var dismiss

    private let colunas = [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())]

    var body: some View {
        NavigationStack {
            ZStack {
                Color.gymBackground.ignoresSafeArea()
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        Button {
                            musculo = nil
                            dismiss()
                        } label: {
                            HStack {
                                Text("Todos os músculos")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundStyle(.white)
                                Spacer()
                                if musculo == nil {
                                    Image(systemName: "checkmark").foregroundStyle(Color.gymAccent)
                                }
                            }
                            .padding(12)
                            .background(RoundedRectangle(cornerRadius: 12).fill(Color.gymCard))
                        }
                        .buttonStyle(.plain)

                        ForEach(BodyPart.allCases, id: \.self) { parte in
                            let musculos = Muscle.allCases.filter { $0.grupo == parte }
                            if !musculos.isEmpty {
                                SectionTitle(text: parte.nome)
                                LazyVGrid(columns: colunas, spacing: 10) {
                                    ForEach(musculos, id: \.self) { item in
                                        botao(item)
                                    }
                                }
                            }
                        }
                    }
                    .padding(16)
                }
            }
            .navigationTitle("Filtrar por músculo")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Fechar") { dismiss() }
                        .foregroundStyle(Color.gymAccent)
                }
            }
        }
    }

    private func botao(_ item: Muscle) -> some View {
        Button {
            musculo = item
            dismiss()
        } label: {
            VStack(spacing: 6) {
                Image("musculo-\(item.rawValue)")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 62, height: 62)
                Text(item.nome)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(musculo == item ? Color.gymAccent : .white)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(RoundedRectangle(cornerRadius: 14).fill(Color.gymCard))
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(musculo == item ? Color.gymAccent : Color.gymLine, lineWidth: musculo == item ? 2 : 1)
            )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("musculo-filtro-\(item.rawValue)")
    }
}

struct BotaoFiltroMusculo: View {
    @Binding var musculo: Muscle?
    @State private var abrir = false

    var body: some View {
        Button {
            abrir = true
        } label: {
            HStack(spacing: 8) {
                Image("musculo-\(musculo?.rawValue ?? "quads")")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 26, height: 26)
                    .opacity(musculo == nil ? 0.35 : 1)
                Text(musculo?.nome ?? "Todos os músculos")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(musculo == nil ? Color.gymMuted : .white)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(Color.gymMuted)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .background(RoundedRectangle(cornerRadius: 11).fill(Color.gymCard))
            .overlay(RoundedRectangle(cornerRadius: 11).stroke(Color.gymLine, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .sheet(isPresented: $abrir) {
            EscolherMusculoView(musculo: $musculo)
        }
        .accessibilityIdentifier("abrirFiltroMusculo")
    }
}

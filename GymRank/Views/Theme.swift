//
//  Theme.swift
//  GymRank
//
//  Linguagem visual: fundo escuro, uma cor por rank e cartões arredondados.
//

import SwiftUI

extension Color {
    init(hex: String) {
        let clean = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var value: UInt64 = 0
        Scanner(string: clean).scanHexInt64(&value)
        let r = Double((value & 0xFF0000) >> 16) / 255
        let g = Double((value & 0x00FF00) >> 8) / 255
        let b = Double(value & 0x0000FF) / 255
        self.init(red: r, green: g, blue: b)
    }

    static let gymBackground = Color(hex: "0B0E14")
    static let gymCard = Color(hex: "161B26")
    static let gymCard2 = Color(hex: "1D2432")
    static let gymLine = Color(hex: "2A3345")
    static let gymMuted = Color(hex: "93A0B5")
    static let gymAccent = Color(hex: "4C8DFF")
}

extension Rank {
    var color: Color { Color(hex: hex) }

    /// Cores do rank. No Olympia é um gradiente de cristal (branco dominante);
    /// nos outros é a mesma cor repetida, para o desenho ser sempre um gradiente.
    var cores: [Color] {
        if self == .olympia {
            return [Color(hex: "FFFFFF"), Color(hex: "DBE7FF"), Color(hex: "B2A0FF"), Color(hex: "E8EEFF"), Color(hex: "FFFFFF")]
        }
        return [color, color]
    }

    var gradiente: LinearGradient {
        LinearGradient(colors: cores, startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    var gradienteSuave: LinearGradient {
        LinearGradient(colors: cores.map { $0.opacity(0.18) }, startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

extension Rank {
    var estilo: AnyShapeStyle {
        self == .olympia ? AnyShapeStyle(gradiente) : AnyShapeStyle(color)
    }
}

struct RankIcone: View {
    let rank: Rank
    var size: CGFloat = 24

    var body: some View {
        Image("rank-\(rank.chave)")
            .renderingMode(.template)
            .resizable()
            .scaledToFit()
            .frame(width: size * 0.56, height: size * 0.56)
            .foregroundStyle(rank.gradiente)
            .frame(width: size, height: size)
            .background(Circle().fill(rank.gradienteSuave))
            .overlay(Circle().stroke(rank.gradiente, lineWidth: 1).opacity(0.45))
            .accessibilityHidden(true)
    }
}

struct RankBadge: View {
    let position: RankPosition
    var compact: Bool = false

    var body: some View {
        HStack(spacing: 5) {
            Image("rank-\(position.rank.chave)")
                .renderingMode(.template)
                .resizable()
                .scaledToFit()
                .frame(width: compact ? 9 : 11, height: compact ? 9 : 11)
            Text(position.nome.uppercased())
                .font(.system(size: compact ? 8.5 : 11, weight: .heavy, design: .rounded))
                .kerning(0.5)
        }
        .foregroundStyle(position.rank.gradiente)
        .padding(.horizontal, compact ? 7 : 10)
        .padding(.vertical, compact ? 2 : 4)
        .background(Capsule().fill(position.rank.gradienteSuave))
        .overlay(Capsule().stroke(position.rank.gradiente, lineWidth: 1).opacity(0.5))
    }
}

/// Anel de progresso do rank geral. No Olympia mostra os pontos acumulados.
struct RankRing: View {
    let position: RankPosition?
    let progress: Double
    var points: Int? = nil
    var lp: Int? = nil
    var caption: String = "rank geral do corpo"

    private var preenchido: Double {
        if position?.isOlympia == true { return min(1, max(0.02, Double(lp ?? 0) / 99)) }
        return max(0.02, min(1, progress))
    }

    var body: some View {
        ZStack {
            Circle().stroke(Color.gymLine, lineWidth: 14)
            Circle()
                .trim(from: 0, to: preenchido)
                .stroke(LinearGradient(colors: (position?.rank.cores ?? [Color.gymLine, Color.gymLine]),
                                       startPoint: .topLeading, endPoint: .bottomTrailing),
                        style: StrokeStyle(lineWidth: 14, lineCap: .round))
                .rotationEffect(.degrees(-90))
            VStack(spacing: 2) {
                if let position {
                    Image("rank-\(position.rank.chave)")
                        .renderingMode(.template)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 22, height: 22)
                        .foregroundStyle(position.rank.gradiente)
                }
                Text(position?.rank.nome ?? "—")
                    .font(.system(size: 19, weight: .heavy, design: .rounded))
                    .foregroundStyle(position?.rank.gradiente ?? LinearGradient(colors: [Color.gymMuted, Color.gymMuted], startPoint: .top, endPoint: .bottom))
                if let position, !position.isOlympia {
                    Text(Textos.t("divisão ", "division ") + "\(position.division)")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(position.rank.color.opacity(0.85))
                }
                if let lp {
                    Text("\(lp) LP")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(position?.rank.gradiente ?? LinearGradient(colors: [Color.gymMuted, Color.gymMuted], startPoint: .top, endPoint: .bottom))
                }
                Text(caption)
                    .font(.system(size: 8.5))
                    .foregroundStyle(Color.gymMuted)
            }
        }
        .frame(width: 150, height: 150)
    }
}

/// Barra fina de progresso para o nível seguinte.
struct RankProgressBar: View {
    let position: RankPosition?
    let progress: Double
    var height: CGFloat = 7

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.gymLine)
                Capsule()
                    .fill(LinearGradient(colors: (position?.rank.cores ?? [Color.gymAccent, Color.gymAccent]),
                                         startPoint: .leading, endPoint: .trailing))
                    .frame(width: position?.isOlympia == true
                           ? geo.size.width
                           : max(4, geo.size.width * max(0, min(1, progress))))
            }
        }
        .frame(height: height)
    }
}

/// Cartão padrão da aplicação.
struct GymCard<Content: View>: View {
    var padding: CGFloat = 14
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 16).fill(Color.gymCard))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.gymLine, lineWidth: 1))
    }
}

struct SectionTitle: View {
    let text: String

    var body: some View {
        Text(text.uppercased())
            .font(.system(size: 10, weight: .semibold))
            .kerning(0.9)
            .foregroundStyle(Color.gymMuted)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

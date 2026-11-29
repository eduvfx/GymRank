import SwiftUI

struct BodyPartIcon: View {
    let parte: BodyPart
    var size: CGFloat = 26

    var body: some View {
        Canvas { contexto, dimensoes in
            contexto.scaleBy(x: dimensoes.width / 48, y: dimensoes.height / 48)
            let cor = Color.gymAccent
            for caminho in formas(cheias: true) {
                contexto.fill(caminho, with: .color(cor))
            }
            for caminho in formas(cheias: false) {
                contexto.stroke(caminho, with: .color(cor),
                                style: StrokeStyle(lineWidth: 12, lineCap: .round, lineJoin: .round))
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }

    private func formas(cheias: Bool) -> [Path] {
        switch parte {
        case .chest:
            guard cheias else { return [] }
            return [peitoral(espelhado: false), peitoral(espelhado: true)]

        case .back:
            guard cheias else { return [] }
            return [dorsal(espelhado: false), dorsal(espelhado: true),
                    Path { p in p.addRect(CGRect(x: 23, y: 6, width: 2, height: 34)) }]

        case .shoulders:
            guard cheias else { return [] }
            return [deltoide(espelhado: false), deltoide(espelhado: true)]

        case .arms:
            if cheias {
                return [Path { p in p.addEllipse(in: CGRect(x: 15, y: 8, width: 14, height: 14)) }]
            }
            return [
                Path { p in
                    p.move(to: CGPoint(x: 15, y: 42))
                    p.addLine(to: CGPoint(x: 15, y: 27))
                },
                Path { p in
                    p.move(to: CGPoint(x: 15, y: 27))
                    p.addQuadCurve(to: CGPoint(x: 27, y: 15), control: CGPoint(x: 15, y: 15))
                    p.addLine(to: CGPoint(x: 36, y: 15))
                }
            ]

        case .legs:
            guard cheias else { return [] }
            return [coxa(espelhado: false), coxa(espelhado: true)]

        case .calves:
            guard cheias else { return [] }
            return [gemeo(espelhado: false), gemeo(espelhado: true)]

        case .core:
            guard cheias else { return [] }
            let celulas: [(CGFloat, CGFloat, CGFloat, CGFloat, CGFloat)] = [
                (9, 8, 13, 9, 4), (26, 8, 13, 9, 4),
                (10, 20, 12, 8, 3.5), (26, 20, 12, 8, 3.5),
                (12, 31, 10, 7, 3), (26, 31, 10, 7, 3)
            ]
            return celulas.map { x, y, largura, altura, raio in
                Path(roundedRect: CGRect(x: x, y: y, width: largura, height: altura), cornerRadius: raio)
            }
        }
    }

    private func peitoral(espelhado: Bool) -> Path {
        Path { p in
            if espelhado {
                p.move(to: CGPoint(x: 42, y: 13))
                p.addQuadCurve(to: CGPoint(x: 27, y: 15), control: CGPoint(x: 31, y: 7))
                p.addQuadCurve(to: CGPoint(x: 32, y: 30), control: CGPoint(x: 25, y: 26))
                p.addQuadCurve(to: CGPoint(x: 41, y: 22), control: CGPoint(x: 39, y: 31))
            } else {
                p.move(to: CGPoint(x: 6, y: 13))
                p.addQuadCurve(to: CGPoint(x: 21, y: 15), control: CGPoint(x: 17, y: 7))
                p.addQuadCurve(to: CGPoint(x: 16, y: 30), control: CGPoint(x: 23, y: 26))
                p.addQuadCurve(to: CGPoint(x: 7, y: 22), control: CGPoint(x: 9, y: 31))
            }
            p.closeSubpath()
        }
    }

    private func dorsal(espelhado: Bool) -> Path {
        Path { p in
            if espelhado {
                p.move(to: CGPoint(x: 38, y: 9))
                p.addQuadCurve(to: CGPoint(x: 25, y: 13), control: CGPoint(x: 26, y: 6))
                p.addLine(to: CGPoint(x: 25, y: 27))
                p.addQuadCurve(to: CGPoint(x: 32, y: 31), control: CGPoint(x: 27, y: 34))
                p.addQuadCurve(to: CGPoint(x: 38, y: 9), control: CGPoint(x: 37, y: 24))
            } else {
                p.move(to: CGPoint(x: 10, y: 9))
                p.addQuadCurve(to: CGPoint(x: 23, y: 13), control: CGPoint(x: 22, y: 6))
                p.addLine(to: CGPoint(x: 23, y: 27))
                p.addQuadCurve(to: CGPoint(x: 16, y: 31), control: CGPoint(x: 21, y: 34))
                p.addQuadCurve(to: CGPoint(x: 10, y: 9), control: CGPoint(x: 11, y: 24))
            }
            p.closeSubpath()
        }
    }

    private func deltoide(espelhado: Bool) -> Path {
        Path { p in
            if espelhado {
                p.move(to: CGPoint(x: 44, y: 37))
                p.addQuadCurve(to: CGPoint(x: 32, y: 15), control: CGPoint(x: 44, y: 15))
                p.addQuadCurve(to: CGPoint(x: 26, y: 23), control: CGPoint(x: 26, y: 15))
                p.addLine(to: CGPoint(x: 26, y: 37))
            } else {
                p.move(to: CGPoint(x: 4, y: 37))
                p.addQuadCurve(to: CGPoint(x: 16, y: 15), control: CGPoint(x: 4, y: 15))
                p.addQuadCurve(to: CGPoint(x: 22, y: 23), control: CGPoint(x: 22, y: 15))
                p.addLine(to: CGPoint(x: 22, y: 37))
            }
            p.closeSubpath()
        }
    }

    private func coxa(espelhado: Bool) -> Path {
        Path { p in
            if espelhado {
                p.move(to: CGPoint(x: 38, y: 6))
                p.addQuadCurve(to: CGPoint(x: 27, y: 13), control: CGPoint(x: 28, y: 5))
                p.addQuadCurve(to: CGPoint(x: 30, y: 34), control: CGPoint(x: 27, y: 26))
                p.addQuadCurve(to: CGPoint(x: 34, y: 42), control: CGPoint(x: 31, y: 40))
                p.addQuadCurve(to: CGPoint(x: 39, y: 33), control: CGPoint(x: 38, y: 40))
                p.addQuadCurve(to: CGPoint(x: 38, y: 6), control: CGPoint(x: 40, y: 18))
            } else {
                p.move(to: CGPoint(x: 10, y: 6))
                p.addQuadCurve(to: CGPoint(x: 21, y: 13), control: CGPoint(x: 20, y: 5))
                p.addQuadCurve(to: CGPoint(x: 18, y: 34), control: CGPoint(x: 21, y: 26))
                p.addQuadCurve(to: CGPoint(x: 14, y: 42), control: CGPoint(x: 17, y: 40))
                p.addQuadCurve(to: CGPoint(x: 9, y: 33), control: CGPoint(x: 10, y: 40))
                p.addQuadCurve(to: CGPoint(x: 10, y: 6), control: CGPoint(x: 8, y: 18))
            }
            p.closeSubpath()
        }
    }

    private func gemeo(espelhado: Bool) -> Path {
        Path { p in
            if espelhado {
                p.move(to: CGPoint(x: 39, y: 10))
                p.addQuadCurve(to: CGPoint(x: 26, y: 17), control: CGPoint(x: 29, y: 4))
                p.addQuadCurve(to: CGPoint(x: 24, y: 43), control: CGPoint(x: 26, y: 30))
                p.addQuadCurve(to: CGPoint(x: 37, y: 24), control: CGPoint(x: 33, y: 36))
                p.addQuadCurve(to: CGPoint(x: 39, y: 10), control: CGPoint(x: 39, y: 17))
            } else {
                p.move(to: CGPoint(x: 9, y: 10))
                p.addQuadCurve(to: CGPoint(x: 22, y: 17), control: CGPoint(x: 19, y: 4))
                p.addQuadCurve(to: CGPoint(x: 24, y: 43), control: CGPoint(x: 22, y: 30))
                p.addQuadCurve(to: CGPoint(x: 11, y: 24), control: CGPoint(x: 15, y: 36))
                p.addQuadCurve(to: CGPoint(x: 9, y: 10), control: CGPoint(x: 9, y: 17))
            }
            p.closeSubpath()
        }
    }
}

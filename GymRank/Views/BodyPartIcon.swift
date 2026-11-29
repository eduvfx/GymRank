import SwiftUI

struct BodyPartIcon: View {
    let parte: BodyPart
    var size: CGFloat = 24

    var body: some View {
        Canvas { contexto, dimensoes in
            let w = dimensoes.width
            let h = dimensoes.height
            let neutro = Color.gymMuted.opacity(0.45)
            let forte = Color.gymAccent

            func bloco(_ x: CGFloat, _ y: CGFloat, _ larg: CGFloat, _ alt: CGFloat) -> Path {
                Path(roundedRect: CGRect(x: x * w, y: y * h, width: larg * w, height: alt * h),
                     cornerRadius: min(w, h) * 0.10)
            }

            func pintar(_ caminho: Path, _ cor: Color) {
                contexto.fill(caminho, with: .color(cor))
            }

            let cabeca = Path(ellipseIn: CGRect(x: 0.41 * w, y: 0.02 * h, width: 0.18 * w, height: 0.16 * h))
            let tronco = bloco(0.35, 0.22, 0.30, 0.40)
            let bracoEsquerdo = bloco(0.17, 0.24, 0.14, 0.30)
            let bracoDireito = bloco(0.69, 0.24, 0.14, 0.30)
            let pernaEsquerda = bloco(0.36, 0.64, 0.12, 0.32)
            let pernaDireita = bloco(0.52, 0.64, 0.12, 0.32)

            pintar(cabeca, neutro)
            pintar(tronco, neutro)
            pintar(bracoEsquerdo, neutro)
            pintar(bracoDireito, neutro)
            pintar(pernaEsquerda, neutro)
            pintar(pernaDireita, neutro)

            switch parte {
            case .chest:
                pintar(bloco(0.36, 0.25, 0.28, 0.15), forte)
            case .back:
                pintar(bloco(0.36, 0.25, 0.12, 0.32), forte)
                pintar(bloco(0.52, 0.25, 0.12, 0.32), forte)
            case .shoulders:
                pintar(Path(ellipseIn: CGRect(x: 0.28 * w, y: 0.19 * h, width: 0.13 * w, height: 0.12 * h)), forte)
                pintar(Path(ellipseIn: CGRect(x: 0.59 * w, y: 0.19 * h, width: 0.13 * w, height: 0.12 * h)), forte)
            case .arms:
                pintar(bracoEsquerdo, forte)
                pintar(bracoDireito, forte)
            case .legs:
                pintar(pernaEsquerda, forte)
                pintar(pernaDireita, forte)
            case .calves:
                pintar(bloco(0.36, 0.82, 0.12, 0.14), forte)
                pintar(bloco(0.52, 0.82, 0.12, 0.14), forte)
            case .core:
                pintar(bloco(0.39, 0.44, 0.22, 0.16), forte)
            }
        }
        .frame(width: size * 0.78, height: size)
        .accessibilityHidden(true)
    }
}

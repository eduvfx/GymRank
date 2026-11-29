import SwiftUI

struct BodyPartIcon: View {
    let parte: BodyPart
    var size: CGFloat = 26
    var comFundo: Bool = true

    var body: some View {
        Image("parte-\(parte.rawValue)")
            .resizable()
            .scaledToFit()
            .frame(width: size, height: size)
            .padding(size * 0.32)
            .background(
                RoundedRectangle(cornerRadius: size * 0.46, style: .continuous)
                    .fill(Color.gymAccent.opacity(comFundo ? 0.18 : 0))
            )
            .accessibilityHidden(true)
    }
}

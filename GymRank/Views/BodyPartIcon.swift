import SwiftUI

struct BodyPartIcon: View {
    let parte: BodyPart
    var size: CGFloat = 26

    var body: some View {
        Image("parte-\(parte.rawValue)")
            .renderingMode(.template)
            .resizable()
            .scaledToFit()
            .frame(width: size, height: size)
            .foregroundStyle(Color.gymAccent)
            .accessibilityHidden(true)
    }
}

import UIKit

enum ImagemExercicio {
    static func nome(_ id: String) -> String {
        let normal = "exercicio-\(id)-fim"
        return UIImage(named: normal) != nil ? normal : "exercicio-sem-foto"
    }
}

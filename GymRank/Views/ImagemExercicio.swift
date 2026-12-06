import UIKit

enum ImagemExercicio {
    static func nome(_ id: String) -> String {
        let normal = "exercicio-\(id)-inicio"
        return UIImage(named: normal) != nil ? normal : "exercicio-sem-foto"
    }
}

import Foundation

struct AvatarService {
    static func url(for id: UUID) -> URL {
        URL(string: "https://api.dicebear.com/7.x/thumbs/png?seed=\(id.uuidString)")!
    }
}

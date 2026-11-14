import Foundation

struct RecentPath: Codable, Identifiable, Equatable {
    var path: String
    var name: String
    var lastAccessed: Double // epoch seconds

    var id: String { path }
}

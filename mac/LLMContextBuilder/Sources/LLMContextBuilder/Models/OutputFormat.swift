import Foundation

enum OutputFormat: String, CaseIterable, Identifiable {
    case xml
    case comments
    case none

    var id: String { rawValue }

    var label: String {
        switch self {
        case .xml: return "XML files"
        case .comments: return "Comments"
        case .none: return "None"
        }
    }
}

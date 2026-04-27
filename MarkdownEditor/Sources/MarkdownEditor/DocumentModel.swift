import Foundation

struct Document: Identifiable, Equatable {
    let id = UUID()
    var title: String
    var content: String
    var fileURL: URL?
    var lastModified: Date
    var isModified: Bool
    
    init(title: String = "Untitled", content: String = "", fileURL: URL? = nil) {
        self.title = title
        self.content = content
        self.fileURL = fileURL
        self.lastModified = Date()
        self.isModified = false
    }
    
    static func == (lhs: Document, rhs: Document) -> Bool {
        lhs.id == rhs.id
    }
}

struct RecentDocument: Identifiable, Codable {
    let id = UUID()
    let fileURL: URL
    let fileName: String
    let lastOpened: Date
    
    init(fileURL: URL, fileName: String) {
        self.fileURL = fileURL
        self.fileName = fileName
        self.lastOpened = Date()
    }
    
    enum CodingKeys: String, CodingKey {
        case id
        case fileURL
        case fileName
        case lastOpened
    }
}

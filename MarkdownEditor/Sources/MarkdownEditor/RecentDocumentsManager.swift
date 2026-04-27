import Foundation

class RecentDocumentsManager: ObservableObject {
    @Published var recentDocuments: [RecentDocument] = []
    
    private let maxRecentDocuments = 20
    private let userDefaultsKey = "recentDocuments"
    
    init() {
        loadRecentDocuments()
    }
    
    func addRecentDocument(fileURL: URL, fileName: String) {
        // Remove if already exists
        recentDocuments.removeAll { $0.fileURL == fileURL }
        
        // Add new one at the beginning
        let recentDoc = RecentDocument(fileURL: fileURL, fileName: fileName)
        recentDocuments.insert(recentDoc, at: 0)
        
        // Limit the number of recent documents
        if recentDocuments.count > maxRecentDocuments {
            recentDocuments.removeLast(recentDocuments.count - maxRecentDocuments)
        }
        
        saveRecentDocuments()
    }
    
    func removeRecentDocument(at index: Int) {
        guard index >= 0 && index < recentDocuments.count else { return }
        recentDocuments.remove(at: index)
        saveRecentDocuments()
    }
    
    func clearRecentDocuments() {
        recentDocuments.removeAll()
        saveRecentDocuments()
    }
    
    private func saveRecentDocuments() {
        do {
            let data = try JSONEncoder().encode(recentDocuments)
            UserDefaults.standard.set(data, forKey: userDefaultsKey)
        } catch {
            print("Failed to save recent documents: \(error)")
        }
    }
    
    private func loadRecentDocuments() {
        guard let data = UserDefaults.standard.data(forKey: userDefaultsKey) else {
            return
        }
        
        do {
            recentDocuments = try JSONDecoder().decode([RecentDocument].self, from: data)
        } catch {
            print("Failed to load recent documents: \(error)")
        }
    }
}

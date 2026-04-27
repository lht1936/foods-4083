import SwiftUI

@main
struct MarkdownEditorApp: App {
    @StateObject private var documentManager = DocumentManager()
    @StateObject private var recentDocumentsManager = RecentDocumentsManager()
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(documentManager)
                .environmentObject(recentDocumentsManager)
                .frame(minWidth: 900, minHeight: 600)
                .onAppear {
                    // Connect the managers
                    documentManager.recentDocumentsManager = recentDocumentsManager
                }
        }
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("新建文档") {
                    documentManager.createNewDocument()
                }
                .keyboardShortcut("n", modifiers: .command)
                
                Button("打开文档") {
                    documentManager.openDocument()
                }
                .keyboardShortcut("o", modifiers: .command)
            }
            
            CommandGroup(replacing: .saveItem) {
                Button("保存") {
                    documentManager.saveCurrentDocument()
                }
                .keyboardShortcut("s", modifiers: .command)
                
                Button("另存为") {
                    documentManager.saveCurrentDocumentAs()
                }
                .keyboardShortcut("s", modifiers: [.command, .shift])
            }
            
            CommandMenu("导出") {
                Button("导出为 PDF") {
                    documentManager.exportAsPDF()
                }
                .keyboardShortcut("e", modifiers: [.command, .shift])
            }
            
            CommandGroup(replacing: .textEditing) {
                Button("搜索") {
                    documentManager.isSearching = true
                }
                .keyboardShortcut("f", modifiers: .command)
            }
        }
    }
}

import SwiftUI
import WebKit

struct ContentView: View {
    @EnvironmentObject var documentManager: DocumentManager
    @EnvironmentObject var recentDocumentsManager: RecentDocumentsManager
    
    @State private var selectedDocument: Document?
    @State private var showSidebar = true
    
    var body: some View {
        NavigationSplitView {
            SidebarView(
                selectedDocument: $selectedDocument,
                documents: documentManager.documents,
                recentDocuments: recentDocumentsManager.recentDocuments,
                onSelectDocument: { document in
                    documentManager.currentDocument = document
                    selectedDocument = document
                },
                onSelectRecentDocument: { recentDoc in
                    documentManager.openDocument(at: recentDoc.fileURL)
                }
            )
            .navigationSplitViewColumnWidth(min: 200, ideal: 250, max: 400)
        } content: {
            if let document = selectedDocument ?? documentManager.currentDocument {
                EditorView(
                    document: document,
                    isSearching: documentManager.isSearching,
                    searchText: $documentManager.searchText,
                    searchResults: documentManager.searchResults,
                    onTextChange: { newText in
                        if let index = documentManager.documents.firstIndex(where: { $0.id == document.id }) {
                            documentManager.documents[index].content = newText
                            documentManager.documents[index].isModified = true
                            documentManager.currentDocument = documentManager.documents[index]
                        }
                    },
                    onSearch: {
                        documentManager.searchInCurrentDocument()
                    }
                )
            } else {
                Text("选择或创建一个文档")
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        } detail: {
            if let document = selectedDocument ?? documentManager.currentDocument {
                PreviewView(content: document.content)
            } else {
                Text("预览区域")
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .onChange(of: documentManager.currentDocument) { newDocument in
            selectedDocument = newDocument
        }
        .toolbar {
            ToolbarItem(placement: .navigation) {
                Button(action: {
                    showSidebar.toggle()
                }) {
                    Image(systemName: "sidebar.left")
                }
            }
            
            ToolbarItem(placement: .primaryAction) {
                Menu {
                    Button("新建文档", action: {
                        documentManager.createNewDocument()
                    })
                    Button("打开文档", action: {
                        documentManager.openDocument()
                    })
                    Divider()
                    Button("保存", action: {
                        documentManager.saveCurrentDocument()
                    })
                    Button("另存为", action: {
                        documentManager.saveCurrentDocumentAs()
                    })
                    Divider()
                    Button("导出为 PDF", action: {
                        documentManager.exportAsPDF()
                    })
                } label: {
                    Image(systemName: "filemenu.and.selection")
                }
            }
            
            ToolbarItem(placement: .primaryAction) {
                Button(action: {
                    documentManager.isSearching.toggle()
                }) {
                    Image(systemName: "magnifyingglass")
                }
            }
        }
    }
}

struct SidebarView: View {
    @Binding var selectedDocument: Document?
    let documents: [Document]
    let recentDocuments: [RecentDocument]
    let onSelectDocument: (Document) -> Void
    let onSelectRecentDocument: (RecentDocument) -> Void
    
    var body: some View {
        List {
            Section(header: Text("打开的文档")) {
                ForEach(documents) { document in
                    DocumentRowView(
                        document: document,
                        isSelected: selectedDocument?.id == document.id,
                        onSelect: {
                            onSelectDocument(document)
                        }
                    )
                }
            }
            
            Section(header: Text("最近打开")) {
                ForEach(recentDocuments) { recentDoc in
                    RecentDocumentRowView(
                        recentDocument: recentDoc,
                        onSelect: {
                            onSelectRecentDocument(recentDoc)
                        }
                    )
                }
            }
        }
        .listStyle(SidebarListStyle())
        .navigationTitle("文档")
    }
}

struct DocumentRowView: View {
    let document: Document
    let isSelected: Bool
    let onSelect: () -> Void
    
    var body: some View {
        Button(action: onSelect) {
            HStack {
                Image(systemName: "doc.text")
                    .foregroundColor(.blue)
                Text(document.title)
                    .lineLimit(1)
                if document.isModified {
                    Text("•")
                        .foregroundColor(.orange)
                }
                Spacer()
            }
        }
        .buttonStyle(PlainButtonStyle())
        .padding(.vertical, 4)
        .background(isSelected ? Color.accentColor.opacity(0.1) : Color.clear)
        .cornerRadius(4)
    }
}

struct RecentDocumentRowView: View {
    let recentDocument: RecentDocument
    let onSelect: () -> Void
    
    private var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .short
        formatter.timeStyle = .short
        return formatter.string(from: recentDocument.lastOpened)
    }
    
    var body: some View {
        Button(action: onSelect) {
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Image(systemName: "clock")
                        .foregroundColor(.gray)
                    Text(recentDocument.fileName)
                        .lineLimit(1)
                    Spacer()
                }
                Text(formattedDate)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding(.vertical, 4)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

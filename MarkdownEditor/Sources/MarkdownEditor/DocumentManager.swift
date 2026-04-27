import Foundation
import SwiftUI
import PDFKit
import UniformTypeIdentifiers
import WebKit

class DocumentManager: ObservableObject {
    @Published var documents: [Document] = []
    @Published var currentDocument: Document?
    @Published var isSearching = false
    @Published var searchText = ""
    @Published var searchResults: [SearchResult] = []
    
    private let autoSaveInterval: TimeInterval = 30
    private var autoSaveTimer: Timer?
    private let draftDirectory: URL
    weak var recentDocumentsManager: RecentDocumentsManager?
    
    init() {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        draftDirectory = appSupport.appendingPathComponent("MarkdownEditor/Drafts", isDirectory: true)
        
        do {
            try FileManager.default.createDirectory(at: draftDirectory, withIntermediateDirectories: true)
        } catch {
            print("Failed to create draft directory: \(error)")
        }
        
        startAutoSaveTimer()
        loadDrafts()
        
        if documents.isEmpty {
            createNewDocument()
        }
    }
    
    deinit {
        stopAutoSaveTimer()
    }
    
    // MARK: - Document Operations
    
    func createNewDocument() {
        let document = Document(title: "Untitled.md", content: "")
        documents.append(document)
        currentDocument = document
    }
    
    func openDocument() {
        let openPanel = NSOpenPanel()
        openPanel.allowedContentTypes = [.markdown, .plainText]
        openPanel.allowsMultipleSelection = false
        openPanel.canChooseDirectories = false
        openPanel.canChooseFiles = true
        
        if openPanel.runModal() == .OK, let url = openPanel.url {
            openDocument(at: url)
        }
    }
    
    func openDocument(at url: URL) {
        // Check if document is already open
        if let existingDoc = documents.first(where: { $0.fileURL == url }) {
            currentDocument = existingDoc
            return
        }
        
        do {
            let content = try String(contentsOf: url)
            let document = Document(
                title: url.lastPathComponent,
                content: content,
                fileURL: url
            )
            
            documents.append(document)
            currentDocument = document
            
            // Add to recent documents
            recentDocumentsManager?.addRecentDocument(fileURL: url, fileName: url.lastPathComponent)
            
        } catch {
            print("Failed to open document: \(error)")
        }
    }
    
    func saveCurrentDocument() {
        guard let document = currentDocument else { return }
        
        if let fileURL = document.fileURL {
            saveDocument(document, to: fileURL)
        } else {
            saveCurrentDocumentAs()
        }
    }
    
    func saveCurrentDocumentAs() {
        guard let document = currentDocument else { return }
        
        let savePanel = NSSavePanel()
        savePanel.allowedContentTypes = [.markdown]
        savePanel.nameFieldStringValue = document.title
        savePanel.canCreateDirectories = true
        
        if savePanel.runModal() == .OK, let url = savePanel.url {
            saveDocument(document, to: url)
        }
    }
    
    private func saveDocument(_ document: Document, to url: URL) {
        do {
            try document.content.write(to: url, atomically: true, encoding: .utf8)
            
            if let index = documents.firstIndex(where: { $0.id == document.id }) {
                documents[index].fileURL = url
                documents[index].title = url.lastPathComponent
                documents[index].lastModified = Date()
                documents[index].isModified = false
                currentDocument = documents[index]
                
                // Add to recent documents
                recentDocumentsManager?.addRecentDocument(fileURL: url, fileName: url.lastPathComponent)
            }
            
        } catch {
            print("Failed to save document: \(error)")
        }
    }
    
    // MARK: - PDF Export
    
    func exportAsPDF() {
        guard let document = currentDocument else { return }
        
        let savePanel = NSSavePanel()
        savePanel.allowedContentTypes = [.pdf]
        savePanel.nameFieldStringValue = (document.title as NSString).deletingPathExtension + ".pdf"
        savePanel.canCreateDirectories = true
        
        if savePanel.runModal() == .OK, let url = savePanel.url {
            generatePDF(from: document.content, to: url)
        }
    }
    
    private func generatePDF(from markdown: String, to url: URL) {
        let html = MarkdownParser.shared.parseToHTML(markdown)
        
        let printInfo = NSPrintInfo()
        printInfo.paperSize = NSSize(width: 595.28, height: 841.89) // A4
        printInfo.horizontalPagination = .fit
        printInfo.verticalPagination = .auto
        printInfo.topMargin = 40
        printInfo.bottomMargin = 40
        printInfo.leftMargin = 40
        printInfo.rightMargin = 40
        
        // Create a web view to render the HTML
        let webView = WKWebView(frame: NSRect(x: 0, y: 0, width: 595, height: 842))
        webView.loadHTMLString(html, baseURL: nil)
        
        // Wait for web view to load and then generate PDF
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
            // Alternative approach: Use NSAttributedString for simpler PDF generation
            self.generatePDFUsingAttributedString(from: html, to: url, printInfo: printInfo)
        }
    }
    
    private func generatePDFUsingAttributedString(from html: String, to url: URL, printInfo: NSPrintInfo) {
        // Create a simple PDF using text and basic formatting
        // This is a fallback method that doesn't require WebView
        
        let pdfMetaData = [
            kCGPDFContextCreator: "Markdown Editor",
            kCGPDFContextTitle: "Document"
        ] as CFDictionary
        
        let format = UIGraphicsPDFRendererFormat()
        format.documentInfo = pdfMetaData as [String: Any]
        
        let pageRect = CGRect(x: 0, y: 0, width: 595.28, height: 841.89)
        let renderer = UIGraphicsPDFRenderer(bounds: pageRect, format: format)
        
        do {
            try renderer.writePDF(to: url) { context in
                context.beginPage()
                
                // Draw a simple title
                let titleAttributes: [NSAttributedString.Key: Any] = [
                    .font: NSFont.boldSystemFont(ofSize: 24),
                    .foregroundColor: NSColor.black
                ]
                
                let title = "Markdown Document"
                title.draw(at: NSPoint(x: 40, y: 800), withAttributes: titleAttributes)
                
                // Draw the content as plain text with basic formatting
                let textAttributes: [NSAttributedString.Key: Any] = [
                    .font: NSFont.systemFont(ofSize: 14),
                    .foregroundColor: NSColor.black
                ]
                
                // Extract text from HTML (simplified)
                let text = html.replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
                let lines = text.components(separatedBy: "\n")
                
                var yPosition: CGFloat = 750
                let lineHeight: CGFloat = 20
                
                for line in lines {
                    if yPosition < 50 {
                        context.beginPage()
                        yPosition = 800
                    }
                    
                    line.draw(at: NSPoint(x: 40, y: yPosition), withAttributes: textAttributes)
                    yPosition -= lineHeight
                }
            }
            
            print("PDF saved successfully to: \(url.path)")
        } catch {
            print("Failed to generate PDF: \(error)")
        }
    }
    
    // MARK: - Search
    
    func searchInCurrentDocument() {
        guard let document = currentDocument, !searchText.isEmpty else {
            searchResults = []
            return
        }
        
        searchResults = []
        let content = document.content as NSString
        
        var searchRange = NSRange(location: 0, length: content.length)
        while searchRange.location < content.length {
            let foundRange = content.range(of: searchText, options: .caseInsensitive, range: searchRange)
            if foundRange.location != NSNotFound {
                let lineRange = content.lineRange(for: foundRange)
                let lineNumber = content.substring(with: NSRange(location: 0, length: lineRange.location)).components(separatedBy: .newlines).count
                
                searchResults.append(SearchResult(
                    lineNumber: lineNumber,
                    lineText: content.substring(with: lineRange).trimmingCharacters(in: .newlines),
                    range: foundRange
                ))
                
                searchRange = NSRange(
                    location: foundRange.location + foundRange.length,
                    length: content.length - foundRange.location - foundRange.length
                )
            } else {
                break
            }
        }
    }
    
    // MARK: - Auto Save Drafts
    
    private func startAutoSaveTimer() {
        autoSaveTimer = Timer.scheduledTimer(withTimeInterval: autoSaveInterval, repeats: true) { [weak self] _ in
            self?.autoSaveDrafts()
        }
    }
    
    private func stopAutoSaveTimer() {
        autoSaveTimer?.invalidate()
        autoSaveTimer = nil
    }
    
    private func autoSaveDrafts() {
        for document in documents where document.isModified {
            saveDraft(for: document)
        }
    }
    
    private func saveDraft(for document: Document) {
        let draftURL = draftDirectory.appendingPathComponent("\(document.id.uuidString).md")
        
        do {
            let draftData: [String: Any] = [
                "id": document.id.uuidString,
                "title": document.title,
                "content": document.content,
                "lastModified": document.lastModified.timeIntervalSince1970
            ]
            
            let plistData = try PropertyListSerialization.data(fromPropertyList: draftData, format: .xml, options: 0)
            try plistData.write(to: draftURL)
        } catch {
            print("Failed to save draft: \(error)")
        }
    }
    
    private func loadDrafts() {
        do {
            let draftFiles = try FileManager.default.contentsOfDirectory(
                at: draftDirectory,
                includingPropertiesForKeys: nil,
                options: .skipsHiddenFiles
            ).filter { $0.pathExtension == "md" }
            
            for draftURL in draftFiles {
                if let draftData = try? Data(contentsOf: draftURL),
                   let plist = try? PropertyListSerialization.propertyList(from: draftData, options: [], format: nil) as? [String: Any],
                   let title = plist["title"] as? String,
                   let content = plist["content"] as? String,
                   let lastModifiedTimestamp = plist["lastModified"] as? TimeInterval {
                    
                    var loadedDoc = Document(title: title, content: content)
                    loadedDoc.lastModified = Date(timeIntervalSince1970: lastModifiedTimestamp)
                    loadedDoc.isModified = true
                    
                    documents.append(loadedDoc)
                }
            }
        } catch {
            print("Failed to load drafts: \(error)")
        }
    }
}

import SwiftUI
import Combine

struct EditorView: View {
    let document: Document
    let isSearching: Bool
    @Binding var searchText: String
    let searchResults: [SearchResult]
    let onTextChange: (String) -> Void
    let onSearch: () -> Void
    
    @State private var localText: String = ""
    @State private var cancellables = Set<AnyCancellable>()
    
    var body: some View {
        VStack(spacing: 0) {
            if isSearching {
                HStack {
                    TextField("搜索...", text: $searchText)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                        .frame(maxWidth: 300)
                        .onChange(of: searchText) { _ in
                            onSearch()
                        }
                    
                    Text("\(searchResults.count) 个结果")
                        .foregroundColor(.secondary)
                        .font(.caption)
                    
                    Spacer()
                    
                    Button(action: {
                        searchText = ""
                        onSearch()
                    }) {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.gray)
                    }
                    .buttonStyle(PlainButtonStyle())
                }
                .padding()
                .background(Color(nsColor: .controlBackgroundColor))
            }
            
            if isSearching && !searchResults.isEmpty {
                List(searchResults) { result in
                    VStack(alignment: .leading, spacing: 4) {
                        Text("行 \(result.lineNumber)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text(result.lineText)
                            .lineLimit(2)
                    }
                    .padding(.vertical, 4)
                }
                .frame(height: 150)
            }
            
            SyntaxHighlightedTextView(
                text: $localText,
                onTextChange: { newText in
                    onTextChange(newText)
                }
            )
            .onAppear {
                localText = document.content
            }
            .onChange(of: document.content) { newContent in
                if localText != newContent {
                    localText = newContent
                }
            }
        }
    }
}

struct SyntaxHighlightedTextView: NSViewRepresentable {
    @Binding var text: String
    let onTextChange: (String) -> Void
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    func makeNSView(context: Context) -> NSScrollView {
        let scrollView = NSTextView.scrollableTextView()
        
        guard let textView = scrollView.documentView as? NSTextView else {
            return scrollView
        }
        
        textView.delegate = context.coordinator
        textView.isRichText = false
        textView.font = NSFont.monospacedSystemFont(ofSize: 14, weight: .regular)
        textView.textColor = NSColor.textColor
        textView.drawsBackground = true
        textView.backgroundColor = NSColor.textBackgroundColor
        textView.isAutomaticQuoteSubstitutionEnabled = false
        textView.isAutomaticDashSubstitutionEnabled = false
        textView.isAutomaticTextReplacementEnabled = false
        textView.isAutomaticSpellingCorrectionEnabled = false
        
        return scrollView
    }
    
    func updateNSView(_ nsView: NSScrollView, context: Context) {
        guard let textView = nsView.documentView as? NSTextView else {
            return
        }
        
        if textView.string != text {
            let selectedRange = textView.selectedRange()
            textView.string = text
            applySyntaxHighlighting(to: textView)
            textView.setSelectedRange(selectedRange)
        }
    }
    
    private func applySyntaxHighlighting(to textView: NSTextView) {
        let text = textView.string
        let attributedString = NSMutableAttributedString(string: text)
        
        // Set default font and color
        let defaultAttributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedSystemFont(ofSize: 14, weight: .regular),
            .foregroundColor: NSColor.textColor
        ]
        attributedString.setAttributes(defaultAttributes, range: NSRange(location: 0, length: text.count))
        
        // Apply syntax highlighting
        let syntaxHighlighter = MarkdownSyntaxHighlighter()
        syntaxHighlighter.applyHighlighting(to: attributedString, text: text)
        
        textView.textStorage?.setAttributedString(attributedString)
    }
    
    class Coordinator: NSObject, NSTextViewDelegate {
        var parent: SyntaxHighlightedTextView
        
        init(_ parent: SyntaxHighlightedTextView) {
            self.parent = parent
        }
        
        func textDidChange(_ notification: Notification) {
            guard let textView = notification.object as? NSTextView else {
                return
            }
            
            let newText = textView.string
            parent.text = newText
            parent.onTextChange(newText)
            
            // Re-apply syntax highlighting
            if let textStorage = textView.textStorage {
                let attributedString = NSMutableAttributedString(attributedString: textStorage)
                let syntaxHighlighter = MarkdownSyntaxHighlighter()
                syntaxHighlighter.applyHighlighting(to: attributedString, text: newText)
                textStorage.setAttributedString(attributedString)
            }
        }
    }
}

class MarkdownSyntaxHighlighter {
    private let headingAttributes: [NSAttributedString.Key: Any] = [
        .font: NSFont.boldSystemFont(ofSize: 18),
        .foregroundColor: NSColor.systemBlue
    ]
    
    private let heading2Attributes: [NSAttributedString.Key: Any] = [
        .font: NSFont.boldSystemFont(ofSize: 16),
        .foregroundColor: NSColor.systemBlue
    ]
    
    private let heading3Attributes: [NSAttributedString.Key: Any] = [
        .font: NSFont.boldSystemFont(ofSize: 14),
        .foregroundColor: NSColor.systemBlue
    ]
    
    private let boldAttributes: [NSAttributedString.Key: Any] = [
        .font: NSFont.boldSystemFont(ofSize: 14)
    ]
    
    private let italicAttributes: [NSAttributedString.Key: Any] = [
        .font: NSFont.italicSystemFont(ofSize: 14)
    ]
    
    private let codeAttributes: [NSAttributedString.Key: Any] = [
        .font: NSFont.monospacedSystemFont(ofSize: 14, weight: .regular),
        .foregroundColor: NSColor.systemRed,
        .backgroundColor: NSColor.controlBackgroundColor
    ]
    
    private let linkAttributes: [NSAttributedString.Key: Any] = [
        .foregroundColor: NSColor.systemBlue,
        .underlineStyle: NSUnderlineStyle.single.rawValue
    ]
    
    private let listAttributes: [NSAttributedString.Key: Any] = [
        .foregroundColor: NSColor.systemOrange
    ]
    
    private let quoteAttributes: [NSAttributedString.Key: Any] = [
        .foregroundColor: NSColor.gray,
        .font: NSFont.italicSystemFont(ofSize: 14)
    ]
    
    func applyHighlighting(to attributedString: NSMutableAttributedString, text: String) {
        // Headings
        applyRegexPattern("^# .*$", to: attributedString, text: text, attributes: headingAttributes)
        applyRegexPattern("^## .*$", to: attributedString, text: text, attributes: heading2Attributes)
        applyRegexPattern("^### .*$", to: attributedString, text: text, attributes: heading3Attributes)
        
        // Bold
        applyRegexPattern("\\*\\*.*?\\*\\*", to: attributedString, text: text, attributes: boldAttributes)
        applyRegexPattern("__.*?__", to: attributedString, text: text, attributes: boldAttributes)
        
        // Italic
        applyRegexPattern("\\*.*?\\*", to: attributedString, text: text, attributes: italicAttributes)
        applyRegexPattern("_.*?_", to: attributedString, text: text, attributes: italicAttributes)
        
        // Code blocks
        applyRegexPattern("```[\\s\\S]*?```", to: attributedString, text: text, attributes: codeAttributes)
        
        // Inline code
        applyRegexPattern("`[^`]+`", to: attributedString, text: text, attributes: codeAttributes)
        
        // Links
        applyRegexPattern("\\[[^\\]]+\\]\\([^)]+\\)", to: attributedString, text: text, attributes: linkAttributes)
        
        // Lists
        applyRegexPattern("^\\s*[-*+] ", to: attributedString, text: text, attributes: listAttributes)
        applyRegexPattern("^\\s*\\d+\\. ", to: attributedString, text: text, attributes: listAttributes)
        
        // Blockquotes
        applyRegexPattern("^> .*$", to: attributedString, text: text, attributes: quoteAttributes)
    }
    
    private func applyRegexPattern(
        _ pattern: String,
        to attributedString: NSMutableAttributedString,
        text: String,
        attributes: [NSAttributedString.Key: Any]
    ) {
        do {
            let regex = try NSRegularExpression(pattern: pattern, options: [.anchorsMatchLines])
            let matches = regex.matches(in: text, options: [], range: NSRange(location: 0, length: text.count))
            
            for match in matches {
                attributedString.addAttributes(attributes, range: match.range)
            }
        } catch {
            print("Regex error: \(error)")
        }
    }
}

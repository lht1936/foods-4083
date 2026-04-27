import Foundation

class MarkdownParser {
    static let shared = MarkdownParser()
    
    private init() {}
    
    func parseToHTML(_ markdown: String) -> String {
        var html = markdown
        
        // Headings
        html = html.replacingOccurrences(of: "^### (.*)$", with: "<h3>$1</h3>", options: .regularExpression)
        html = html.replacingOccurrences(of: "^## (.*)$", with: "<h2>$1</h2>", options: .regularExpression)
        html = html.replacingOccurrences(of: "^# (.*)$", with: "<h1>$1</h1>", options: .regularExpression)
        
        // Bold
        html = html.replacingOccurrences(of: "\\*\\*(.*?)\\*\\*", with: "<strong>$1</strong>", options: .regularExpression)
        html = html.replacingOccurrences(of: "__(.*?)__", with: "<strong>$1</strong>", options: .regularExpression)
        
        // Italic
        html = html.replacingOccurrences(of: "\\*(.*?)\\*", with: "<em>$1</em>", options: .regularExpression)
        html = html.replacingOccurrences(of: "_(.*?)_", with: "<em>$1</em>", options: .regularExpression)
        
        // Links
        html = html.replacingOccurrences(of: "\\[([^\\]]+)\\]\\(([^)]+)\\)", with: "<a href=\"$2\">$1</a>", options: .regularExpression)
        
        // Images
        html = html.replacingOccurrences(of: "!\\[([^\\]]+)\\]\\(([^)]+)\\)", with: "<img src=\"$2\" alt=\"$1\" />", options: .regularExpression)
        
        // Code blocks
        html = html.replacingOccurrences(of: "```([^`]*)```", with: "<pre><code>$1</code></pre>", options: .regularExpression)
        
        // Inline code
        html = html.replacingOccurrences(of: "`([^`]+)`", with: "<code>$1</code>", options: .regularExpression)
        
        // Line breaks
        html = html.replacingOccurrences(of: "\n", with: "<br />")
        
        // Paragraphs (wrap text not in tags in <p> tags)
        // This is a simplified approach
        let lines = html.components(separatedBy: "<br />")
        var processedLines: [String] = []
        
        for line in lines {
            let trimmedLine = line.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmedLine.isEmpty {
                processedLines.append("")
            } else if trimmedLine.hasPrefix("<h1>") || trimmedLine.hasPrefix("<h2>") || trimmedLine.hasPrefix("<h3>") ||
                      trimmedLine.hasPrefix("<pre>") || trimmedLine.hasPrefix("<ul>") || trimmedLine.hasPrefix("<ol>") ||
                      trimmedLine.hasPrefix("<p>") || trimmedLine.hasPrefix("<blockquote>") {
                processedLines.append(line)
            } else {
                processedLines.append("<p>\(line)</p>")
            }
        }
        
        html = processedLines.joined(separator: "<br />")
        
        // Wrap in HTML document with styling
        return """
        <!DOCTYPE html>
        <html>
        <head>
            <meta charset="UTF-8">
            <meta name="viewport" content="width=device-width, initial-scale=1.0">
            <title>Markdown Preview</title>
            <style>
                body {
                    font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, Helvetica, Arial, sans-serif;
                    line-height: 1.6;
                    margin: 20px;
                    color: #333;
                    background-color: #fff;
                }
                h1, h2, h3 {
                    color: #2c3e50;
                    margin-top: 24px;
                    margin-bottom: 16px;
                }
                h1 {
                    font-size: 2em;
                    border-bottom: 1px solid #eaecef;
                    padding-bottom: 0.3em;
                }
                h2 {
                    font-size: 1.5em;
                    border-bottom: 1px solid #eaecef;
                    padding-bottom: 0.3em;
                }
                h3 {
                    font-size: 1.25em;
                }
                p {
                    margin-bottom: 16px;
                }
                a {
                    color: #0366d6;
                    text-decoration: none;
                }
                a:hover {
                    text-decoration: underline;
                }
                code {
                    background-color: #f6f8fa;
                    border-radius: 3px;
                    padding: 0.2em 0.4em;
                    font-family: "SFMono-Regular", Consolas, "Liberation Mono", Menlo, monospace;
                    font-size: 85%;
                }
                pre {
                    background-color: #f6f8fa;
                    border-radius: 3px;
                    padding: 16px;
                    overflow: auto;
                }
                pre code {
                    background-color: transparent;
                    padding: 0;
                }
                img {
                    max-width: 100%;
                    height: auto;
                }
                blockquote {
                    border-left: 4px solid #dfe2e5;
                    color: #6a737d;
                    padding: 0 1em;
                    margin: 16px 0;
                }
                ul, ol {
                    padding-left: 2em;
                    margin: 16px 0;
                }
                li {
                    margin-bottom: 0.5em;
                }
                table {
                    border-collapse: collapse;
                    width: 100%;
                    margin: 16px 0;
                }
                th, td {
                    border: 1px solid #dfe2e5;
                    padding: 8px 12px;
                    text-align: left;
                }
                th {
                    background-color: #f6f8fa;
                    font-weight: 600;
                }
                tr:nth-child(even) {
                    background-color: #fafbfc;
                }
                hr {
                    border: 0;
                    height: 1px;
                    background-color: #e1e4e8;
                    margin: 24px 0;
                }
            </style>
        </head>
        <body>
            \(html)
        </body>
        </html>
        """
    }
}

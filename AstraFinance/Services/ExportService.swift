import Foundation
import UIKit
import PDFKit

/// Service for exporting transactions to CSV and PDF formats
/// Requires premium subscription
final class ExportService {
    private let featureGate = FeatureGate.shared
    
    /// Exports transactions to CSV format
    /// - Parameter transactions: Array of transactions to export
    /// - Returns: URL to the exported CSV file
    /// - Throws: FeatureGateError if user is not premium
    func exportCSV(transactions: [Transaction]) async throws -> URL {
        // Check premium status
        let isPremium = await MainActor.run { featureGate.currentTier == .premium }
        guard isPremium else {
            throw FeatureGateError.aiLimitReached // Reusing error type for premium gate
        }
        
        let fileName = "transactions-\(Date().timeIntervalSince1970).csv"
        let fileURL = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)
        
        var csvContent = "Date,Type,Amount,Category,Note\n"
        
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        
        for transaction in transactions.sorted(by: { $0.date > $1.date }) {
            let dateString = formatter.string(from: transaction.date)
            let type = transaction.type.rawValue.capitalized
            let amount = String(format: "%.2f", Double(transaction.amount) / 100.0)
            let category = transaction.categoryId?.uuidString ?? "Uncategorized"
            let note = (transaction.note ?? "").replacingOccurrences(of: ",", with: ";")
            
            csvContent += "\(dateString),\(type),\(amount),\(category),\(note)\n"
        }
        
        try csvContent.write(to: fileURL, atomically: true, encoding: .utf8)
        return fileURL
    }
    
    /// Exports transactions to PDF format
    /// - Parameters:
    ///   - transactions: Array of transactions to export
    ///   - title: Optional title for the PDF document
    /// - Returns: URL to the exported PDF file
    /// - Throws: FeatureGateError if user is not premium
    func exportPDF(transactions: [Transaction], title: String = "Transaction Report") async throws -> URL {
        // Check premium status
        let isPremium = await MainActor.run { featureGate.currentTier == .premium }
        guard isPremium else {
            throw FeatureGateError.aiLimitReached // Reusing error type for premium gate
        }
        
        let fileName = "transactions-\(Date().timeIntervalSince1970).pdf"
        let fileURL = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)
        
        let pdfMetaData = [
            kCGPDFContextCreator: "Astra Finance",
            kCGPDFContextAuthor: "Astra Finance App",
            kCGPDFContextTitle: title
        ]
        
        let format = UIGraphicsPDFRendererFormat()
        format.documentInfo = pdfMetaData as [String: Any]
        
        let pageWidth = 8.5 * 72.0
        let pageHeight = 11 * 72.0
        let pageRect = CGRect(x: 0, y: 0, width: pageWidth, height: pageHeight)
        
        let renderer = UIGraphicsPDFRenderer(bounds: pageRect, format: format)
        
        let data = renderer.pdfData { context in
            context.beginPage()
            
            var yPosition: CGFloat = 72
            
            // Title
            let titleAttributes: [NSAttributedString.Key: Any] = [
                .font: UIFont.boldSystemFont(ofSize: 24),
                .foregroundColor: UIColor.label
            ]
            let titleString = NSAttributedString(string: title, attributes: titleAttributes)
            let titleSize = titleString.size()
            titleString.draw(at: CGPoint(x: 72, y: yPosition))
            yPosition += titleSize.height + 20
            
            // Date range
            let dateFormatter = DateFormatter()
            dateFormatter.dateStyle = .medium
            dateFormatter.timeStyle = .none
            
            if let firstDate = transactions.map({ $0.date }).min(),
               let lastDate = transactions.map({ $0.date }).max() {
                let dateRange = "\(dateFormatter.string(from: firstDate)) - \(dateFormatter.string(from: lastDate))"
                let dateAttributes: [NSAttributedString.Key: Any] = [
                    .font: UIFont.systemFont(ofSize: 14),
                    .foregroundColor: UIColor.secondaryLabel
                ]
                let dateString = NSAttributedString(string: dateRange, attributes: dateAttributes)
                dateString.draw(at: CGPoint(x: 72, y: yPosition))
                yPosition += dateString.size().height + 30
            }
            
            // Table header
            let headerAttributes: [NSAttributedString.Key: Any] = [
                .font: UIFont.boldSystemFont(ofSize: 12),
                .foregroundColor: UIColor.label
            ]
            
            let headers = ["Date", "Type", "Amount", "Category", "Note"]
            let columnWidths: [CGFloat] = [100, 80, 100, 120, 200]
            var xPosition: CGFloat = 72
            
            for (index, header) in headers.enumerated() {
                let headerString = NSAttributedString(string: header, attributes: headerAttributes)
                headerString.draw(at: CGPoint(x: xPosition, y: yPosition))
                xPosition += columnWidths[index]
            }
            
            yPosition += 20
            
            // Draw line under header
            context.cgContext.setStrokeColor(UIColor.separator.cgColor)
            context.cgContext.setLineWidth(1.0)
            context.cgContext.move(to: CGPoint(x: 72, y: yPosition))
            context.cgContext.addLine(to: CGPoint(x: pageWidth - 72, y: yPosition))
            context.cgContext.strokePath()
            yPosition += 10
            
            // Transactions
            let bodyAttributes: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 10),
                .foregroundColor: UIColor.label
            ]
            
            let sortedTransactions = transactions.sorted(by: { $0.date > $1.date })
            
            for transaction in sortedTransactions {
                // Check if we need a new page
                if yPosition > pageHeight - 100 {
                    context.beginPage()
                    yPosition = 72
                }
                
                let dateFormatter = DateFormatter()
                dateFormatter.dateFormat = "MM/dd/yyyy"
                let dateString = dateFormatter.string(from: transaction.date)
                let type = transaction.type.rawValue.capitalized
                let amount = String(format: "$%.2f", Double(transaction.amount) / 100.0)
                let category = transaction.categoryId?.uuidString ?? "Uncategorized"
                let note = transaction.note ?? ""
                
                let rowData = [dateString, type, amount, category, note]
                xPosition = 72
                
                for (index, data) in rowData.enumerated() {
                    let dataString = NSAttributedString(string: data, attributes: bodyAttributes)
                    dataString.draw(at: CGPoint(x: xPosition, y: yPosition))
                    xPosition += columnWidths[index]
                }
                
                yPosition += 15
            }
        }
        
        try data.write(to: fileURL)
        return fileURL
    }
}


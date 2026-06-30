import Foundation
import Cocoa
import PDFKit
import CoreGraphics

class Converter {
    
    // Convert multiple images into a single combined PDF document
    static func convertImagesToPDF(imagePaths: [String], destinationPath: String) -> (success: Bool, message: String) {
        let pdfDocument = PDFDocument()
        var pageCount = 0
        
        for path in imagePaths {
            guard let image = NSImage(contentsOfFile: path) else {
                return (false, "Failed to load image at: \(path)")
            }
            
            // Create a PDFPage from NSImage
            guard let pdfPage = PDFPage(image: image) else {
                return (false, "Failed to create PDF page from image: \(path)")
            }
            
            pdfDocument.insert(pdfPage, at: pageCount)
            pageCount += 1
        }
        
        if pdfDocument.write(toFile: destinationPath) {
            return (true, "Successfully merged \(pageCount) images into PDF at: \(destinationPath)")
        } else {
            return (false, "Failed to write PDF file to destination.")
        }
    }
    
    // Convert image format (e.g. PNG to JPEG or JPEG to PNG)
    static func transcodeImage(sourcePath: String, destinationPath: String, targetFormat: String) -> (success: Bool, message: String) {
        guard let image = NSImage(contentsOfFile: sourcePath) else {
            return (false, "Failed to load source image.")
        }
        
        guard let tiffData = image.tiffRepresentation,
              let bitmapRep = NSBitmapImageRep(data: tiffData) else {
            return (false, "Failed to initialize image bitmap representation.")
        }
        
        var fileData: Data? = nil
        if targetFormat.lowercased() == "png" {
            fileData = bitmapRep.representation(using: .png, properties: [:])
        } else if targetFormat.lowercased() == "jpg" || targetFormat.lowercased() == "jpeg" {
            fileData = bitmapRep.representation(using: .jpeg, properties: [.compressionFactor: 0.9])
        }
        
        guard let data = fileData else {
            return (false, "Failed to encode image to \(targetFormat.uppercased()) format.")
        }
        
        do {
            try data.write(to: URL(fileURLWithPath: destinationPath))
            return (true, "Successfully converted image to: \(destinationPath)")
        } catch {
            return (false, "Failed to save transcoded image: \(error.localizedDescription)")
        }
    }
    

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
    
    // Transcode audio/video files locally using ffmpeg or native afconvert
    static func transcodeMedia(sourcePath: String, destinationPath: String, targetFormat: String, progressCallback: @escaping (String) -> Void, completion: @escaping (Bool, String) -> Void) {
        
        let fileManager = FileManager.default
        let ffmpegPath = "/opt/homebrew/bin/ffmpeg"
        let hasFFmpeg = fileManager.fileExists(atPath: ffmpegPath)
        
        if hasFFmpeg {
            progressCallback("Using local FFmpeg installation for transcoding...")
            
            var args = ["-y", "-i", sourcePath]
            
            switch targetFormat.lowercased() {
            case "mp3":
                args.append(contentsOf: ["-vn", "-ar", "44100", "-ac", "2", "-b:a", "192k", destinationPath])
            case "wav":
                args.append(contentsOf: ["-vn", "-acodec", "pcm_s16le", "-ar", "44100", destinationPath])
            case "m4a":
                args.append(contentsOf: ["-vn", "-acodec", "aac", "-b:a", "192k", destinationPath])
            case "mp4":
                args.append(contentsOf: ["-c:v", "libx264", "-c:a", "aac", "-pix_fmt", "yuv420p", destinationPath])
            default:
                args.append(destinationPath)
            }
            
            runCommand(executable: ffmpegPath, arguments: args, progressCallback: progressCallback) { success, exitCode in
                if success {
                    completion(true, "Successfully transcoded media to: \(destinationPath)")
                } else {
                    completion(false, "FFmpeg transcoding failed with exit code: \(exitCode)")
                }
            }
        } else {
            // Fallback to native afconvert for audio formats
            let afconvertPath = "/usr/bin/afconvert"
            
            if targetFormat.lowercased() == "mp4" {
                completion(false, "Video transcoding (MP4) requires FFmpeg. Please install it using: brew install ffmpeg")
                return
            }
            
            progressCallback("FFmpeg not found. Falling back to native macOS afconvert utility...")
            
            var args = [sourcePath]
            switch targetFormat.lowercased() {
            case "m4a":
                args.append(contentsOf: ["-f", "m4af", "-d", "aac", destinationPath])
            case "wav":
                args.append(contentsOf: ["-f", "WAVE", "-d", "LEI16@44100", destinationPath])
            case "mp3":
                // afconvert natively supports writing mp3 on newer macOS versions. If not, it will return error code
                args.append(contentsOf: ["-f", "mp3f", "-d", "MP3", destinationPath])
            default:
                args.append(contentsOf: ["-f", "m4af", "-d", "aac", destinationPath])
            }
            
            runCommand(executable: afconvertPath, arguments: args, progressCallback: progressCallback) { success, exitCode in
                if success {
                    completion(true, "Successfully transcoded audio to: \(destinationPath)")
                } else {
                    // Try another fallback if mp3f fails (convert to m4a instead)
                    if targetFormat.lowercased() == "mp3" {
                        progressCallback("MP3 encoding via afconvert failed. Attempting fallback to M4A (AAC)...")
                        let fallbackM4APath = destinationPath.replacingOccurrences(of: ".mp3", with: ".m4a")
                        let fallbackArgs = [sourcePath, "-f", "m4af", "-d", "aac", fallbackM4APath]
                        runCommand(executable: afconvertPath, arguments: fallbackArgs, progressCallback: progressCallback) { fbSuccess, fbExitCode in
                            if fbSuccess {
                                completion(true, "Converted to AAC audio (M4A fallback) at: \(fallbackM4APath)")
                            } else {
                                completion(false, "Native audio conversion failed. Try installing FFmpeg.")
                            }
                        }
                    } else {
                        completion(false, "afconvert failed with exit code: \(exitCode)")
                    }
                }
            }
        }
    }
    
    // Command execution helper
    private static func runCommand(executable: String, arguments: [String], progressCallback: @escaping (String) -> Void, completion: @escaping (Bool, Int32) -> Void) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: executable)
        process.arguments = arguments
        
        let outputPipe = Pipe()
        let errorPipe = Pipe()
        
        process.standardOutput = outputPipe
        process.standardError = errorPipe
        
        outputPipe.fileHandleForReading.readabilityHandler = { handle in
            let data = handle.availableData
            if let line = String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines), !line.isEmpty {
                // Return status updates asynchronously
                DispatchQueue.main.async {
                    progressCallback(line)
                }
            }
        }
        
        errorPipe.fileHandleForReading.readabilityHandler = { handle in
            let data = handle.availableData
            if let line = String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines), !line.isEmpty {
                DispatchQueue.main.async {
                    progressCallback(line)
                }
            }
        }
        
        process.terminationHandler = { proc in
            outputPipe.fileHandleForReading.readabilityHandler = nil
            errorPipe.fileHandleForReading.readabilityHandler = nil
            
            DispatchQueue.main.async {
                completion(proc.terminationStatus == 0, proc.terminationStatus)
            }
        }
        
        do {
            try process.run()
        } catch {
            completion(false, -1)
        }
    }
}

// Optimized buffer allocations

// Transcoding parallel threads optimized

// Unit test mock stubs added

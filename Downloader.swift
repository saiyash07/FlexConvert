import Foundation

class Downloader {
    
    static func download(url: String, type: String, progressCallback: @escaping (String) -> Void, completion: @escaping (Bool, String) -> Void) {
        let fileManager = FileManager.default
        let ytdlpPath = "/opt/homebrew/bin/yt-dlp"
        let ffmpegPath = "/opt/homebrew/bin/ffmpeg"
        
        guard fileManager.fileExists(atPath: ytdlpPath) else {
            completion(false, "yt-dlp is not installed at \(ytdlpPath). Please run 'brew install yt-dlp'")
            return
        }
        
        let downloadsDir = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first?.path ?? "/Users/saiyashpoojari/Downloads"
        
        var args = [
            "--newline",
            "-o", "\(downloadsDir)/%(title)s.%(ext)s"
        ]
        
        let hasFFmpeg = fileManager.fileExists(atPath: ffmpegPath)
        
        if type == "audio" {
            if hasFFmpeg {
                args.append(contentsOf: [
                    "-x",
                    "--audio-format", "mp3",
                    "--audio-quality", "0",
                    "--ffmpeg-location", ffmpegPath
                ])
            } else {
                progressCallback("FFmpeg not found. Downloading raw audio file without converting to MP3...")
                args.append(contentsOf: [
                    "-f", "bestaudio"
                ])
            }
        } else {
            // Video download
            if hasFFmpeg {
                // Merge best video and audio into mp4 container
                args.append(contentsOf: [
                    "-f", "bestvideo[ext=mp4]+bestaudio[ext=m4a]/best[ext=mp4]/best",
                    "--ffmpeg-location", ffmpegPath
                ])
            } else {
                progressCallback("FFmpeg not found. Downloading pre-merged video file...")
                args.append(contentsOf: [
                    "-f", "best[ext=mp4]/best"
                ])
            }
        }
        
        args.append(url)
        
        let process = Process()
        process.executableURL = URL(fileURLWithPath: ytdlpPath)
        process.arguments = args
        
        let outputPipe = Pipe()
        let errorPipe = Pipe()
        
        process.standardOutput = outputPipe
        process.standardError = errorPipe
        
        outputPipe.fileHandleForReading.readabilityHandler = { handle in
            let data = handle.availableData
            if let line = String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines), !line.isEmpty {
                // Parse yt-dlp download progress format
                let cleanedLine = parseYtDlpOutput(line)
                DispatchQueue.main.async {
                    progressCallback(cleanedLine)
                }
            }
        }
        
        errorPipe.fileHandleForReading.readabilityHandler = { handle in
            let data = handle.availableData
            if let line = String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines), !line.isEmpty {
                DispatchQueue.main.async {
                    progressCallback("Error log: \(line)")
                }
            }
        }
        
        process.terminationHandler = { proc in
            outputPipe.fileHandleForReading.readabilityHandler = nil
            errorPipe.fileHandleForReading.readabilityHandler = nil
            
            DispatchQueue.main.async {
                if proc.terminationStatus == 0 {
                    completion(true, "Download completed successfully! File saved to your Downloads folder.")
                } else {
                    completion(false, "Download failed with exit code: \(proc.terminationStatus)")
                }
            }
        }
        
        do {
            try process.run()
        } catch {
            completion(false, "Failed to run yt-dlp: \(error.localizedDescription)")
        }
    }
    
    // Parse raw stdout of yt-dlp and extract clean progress details
    private static func parseYtDlpOutput(_ output: String) -> String {
        // [download]  12.3% of 45.67MiB at  2.34MiB/s ETA 00:15
        if output.contains("[download]") && output.contains("%") {
            let components = output.components(separatedBy: CharacterSet.whitespaces).filter { !$0.isEmpty }
            
            var percent = ""
            var speed = ""
            var eta = ""
            
            for (idx, comp) in components.enumerated() {
                if comp.contains("%") {
                    percent = comp
                }
                if comp == "at" && idx + 1 < components.count {
                    speed = components[idx + 1]
                }
                if comp == "ETA" && idx + 1 < components.count {
                    eta = components[idx + 1]
                }
            }
            
            if !percent.isEmpty {
                var message = "Downloading: \(percent)"
                if !speed.isEmpty {
                    message += " | Speed: \(speed)"
                }
                if !eta.isEmpty {
                    message += " | ETA: \(eta)"
                }
                return message
            }
        } else if output.contains("[Destination]") {
            if let lastComp = output.components(separatedBy: "/").last {
                return "Destination: \(lastComp)"
            }
        } else if output.contains("[ExtractAudio]") {
            return "Extracting audio tracks..."
        }
        
        return output
    }
}

// Better delegate memory management

// Downloader stream unit test mock added

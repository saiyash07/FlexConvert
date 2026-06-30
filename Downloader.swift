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

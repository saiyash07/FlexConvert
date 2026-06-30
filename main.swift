import Cocoa
import WebKit
import Foundation

class FlexConvertApp: NSObject, NSApplicationDelegate, WKScriptMessageHandler, WKNavigationDelegate {
    var window: NSWindow!
    var webView: WKWebView!
    
    func applicationDidFinishLaunching(_ notification: Notification) {
        // Setup Window
        let styleMask: NSWindow.StyleMask = [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView]
        window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: 980, height: 680), styleMask: styleMask, backing: .buffered, defer: false)
        window.title = "FlexConvert — Offline Media Toolkit"
        window.center()
        
        // Custom background style for window
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.isMovableByWindowBackground = true
        
        // Setup WKWebView Configuration
        let config = WKWebViewConfiguration()
        let userContentController = WKUserContentController()
        
        // Register Message Handlers
        userContentController.add(self, name: "selectFiles")
        userContentController.add(self, name: "convertImages")
        userContentController.add(self, name: "convertAudio")
        userContentController.add(self, name: "downloadMedia")
        userContentController.add(self, name: "openDownloads")
        
        config.userContentController = userContentController
        
        // DevTools enabled for debugging
        config.preferences.setValue(true, forKey: "developerExtrasEnabled")
        
        // Create WebView
        webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = self
        webView.setValue(false, forKey: "drawsBackground") // Allow transparency
        
        window.contentView = webView
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        
        // Setup Application Menu for keyboard shortcuts
        setupMenu()
        
        // Load index.html from bundle/assets folder
        let fileManager = FileManager.default
        let currentDirectory = URL(fileURLWithPath: fileManager.currentDirectoryPath)
        let htmlURL = currentDirectory.appendingPathComponent("assets/index.html")
        
        if fileManager.fileExists(atPath: htmlURL.path) {
            webView.loadFileURL(htmlURL, allowingReadAccessTo: currentDirectory)
        } else {
            // Load from fallback locations (like App Bundle resources)
            if let resourceURL = Bundle.main.url(forResource: "index", withExtension: "html", subdirectory: "assets") {
                webView.loadFileURL(resourceURL, allowingReadAccessTo: resourceURL.deletingLastPathComponent())
            } else {
                print("❌ ERROR: index.html not found.")
            }
        }
    }
    
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return true
    }
    
    private func setupMenu() {
        let mainMenu = NSMenu()
        
        // App Menu
        let appMenuItem = NSMenuItem()
        mainMenu.addItem(appMenuItem)
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: "Quit FlexConvert", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appMenuItem.submenu = appMenu
        
        // Edit Menu (Crucial for Copy/Paste shortcuts)
        let editMenuItem = NSMenuItem()
        mainMenu.addItem(editMenuItem)
        let editMenu = NSMenu(title: "Edit")
        editMenu.addItem(withTitle: "Undo", action: Selector(("undo:")), keyEquivalent: "z")
        editMenu.addItem(withTitle: "Redo", action: Selector(("redo:")), keyEquivalent: "Z")
        editMenu.addItem(NSMenuItem.separator())
        editMenu.addItem(withTitle: "Cut", action: Selector(("cut:")), keyEquivalent: "x")
        editMenu.addItem(withTitle: "Copy", action: Selector(("copy:")), keyEquivalent: "c")
        editMenu.addItem(withTitle: "Paste", action: Selector(("paste:")), keyEquivalent: "v")
        editMenu.addItem(withTitle: "Select All", action: Selector(("selectAll:")), keyEquivalent: "a")
        editMenuItem.submenu = editMenu
        
        NSApp.mainMenu = mainMenu
    }
    
    // WKScriptMessageHandler protocol handler
    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let body = message.body as? [String: Any] else { return }
        
        switch message.name {
        case "selectFiles":
            let type = body["type"] as? String ?? "image"
            handleSelectFiles(type: type)
            
        case "openDownloads":
            let downloadsDir = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first?.path ?? "/Users/saiyashpoojari/Downloads"
            NSWorkspace.shared.open(URL(fileURLWithPath: downloadsDir))
            
        case "convertImages":
            guard let files = body["files"] as? [String],
                  let format = body["format"] as? String else { return }
            handleConvertImages(files: files, format: format)
            
        case "convertAudio":
            guard let filePath = body["filePath"] as? String,
                  let format = body["format"] as? String else { return }
            handleConvertAudio(filePath: filePath, format: format)
            
        case "downloadMedia":
            guard let url = body["url"] as? String,
                  let type = body["type"] as? String else { return }
            handleDownloadMedia(url: url, type: type)
            
        default:
            break
        }
    }
    
    // File Picker via NSOpenPanel
    private func handleSelectFiles(type: String) {
        let openPanel = NSOpenPanel()
        openPanel.canChooseDirectories = false
        openPanel.canChooseFiles = true
        
        if type == "image" {
            openPanel.allowsMultipleSelection = true
            openPanel.allowedFileTypes = ["jpg", "jpeg", "png", "webp", "tiff"]
            openPanel.title = "Select Images to Convert"
        } else {
            openPanel.allowsMultipleSelection = false
            openPanel.allowedFileTypes = ["mp4", "mov", "webm", "mp3", "wav", "m4a"]
            openPanel.title = "Select Media File to Transcode"
        }
        
        openPanel.begin { [weak self] response in
            guard response == .OK, let self = self else { return }
            
            var selectedFiles: [[String: String]] = []
            
            for url in openPanel.urls {
                let name = url.lastPathComponent
                let path = url.path
                
                // Get size formatting
                var sizeStr = "Unknown"
                if let attribs = try? FileManager.default.attributesOfItem(atPath: path),
                   let size = attribs[.size] as? UInt64 {
                    sizeStr = String(format: "%.2f MB", Double(size) / (1024.0 * 1024.0))
                }
                
                selectedFiles.append([
                    "name": name,
                    "path": path,
                    "size": sizeStr
                ])
            }
            
            // Serialize and send files back to JS
            if let data = try? JSONSerialization.data(withJSONObject: selectedFiles, options: []),
               let jsonString = String(data: data, encoding: .utf8) {
                let js = "onFilesSelected('\(type)', \(jsonString));"
                self.webView.evaluateJavaScript(js, completionHandler: nil)
            }
        }
    }
    
    // Actions - Convert JPEGs / PNGs
    private func handleConvertImages(files: [String], format: String) {
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }
            
            let downloadsDir = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first?.path ?? "/Users/saiyashpoojari/Downloads"
            
            if format.lowercased() == "pdf" {
                let timestamp = Int(Date().timeIntervalSince1970)
                let destination = "\(downloadsDir)/FlexConvert_Combined_\(timestamp).pdf"
                
                let result = Converter.convertImagesToPDF(imagePaths: files, destinationPath: destination)
                DispatchQueue.main.async {
                    let js = "onConversionComplete('\(result.message)', \(result.success));"
                    self.webView.evaluateJavaScript(js, completionHandler: nil)
                }
            } else {
                // Convert individual image formats
                var count = 0
                var successCount = 0
                var lastMessage = ""
                
                for path in files {
                    let fileURL = URL(fileURLWithPath: path)
                    let baseName = fileURL.deletingPathExtension().lastPathComponent
                    let destination = "\(downloadsDir)/\(baseName)_converted.\(format)"
                    
                    let result = Converter.transcodeImage(sourcePath: path, destinationPath: destination, targetFormat: format)
                    count += 1
                    if result.success {
                        successCount += 1
                        lastMessage = result.message
                    } else {
                        lastMessage = result.message
                    }
                }
                
                let summaryMessage = successCount == count ? "Successfully transcoded \(successCount) images." : "Conversion complete with errors. \(lastMessage)"
                DispatchQueue.main.async {
                    let js = "onConversionComplete('\(summaryMessage)', \(successCount > 0));"
                    self.webView.evaluateJavaScript(js, completionHandler: nil)
                }
            }
        }
    }
    
    // Actions - Transcode Audio/Video
    private func handleConvertAudio(filePath: String, format: String) {
        let downloadsDir = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first?.path ?? "/Users/saiyashpoojari/Downloads"
        let fileURL = URL(fileURLWithPath: filePath)
        let baseName = fileURL.deletingPathExtension().lastPathComponent
        let destination = "\(downloadsDir)/\(baseName)_converted.\(format)"
        
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }
            
            Converter.transcodeMedia(sourcePath: filePath, destinationPath: destination, targetFormat: format, progressCallback: { statusLine in
                // Escape string for JS call
                let escaped = statusLine.replacingOccurrences(of: "'", with: "\\'").replacingOccurrences(of: "\n", with: " ")
                let js = "onDownloadProgress('\(escaped)');"
                self.webView.evaluateJavaScript(js, completionHandler: nil)
            }) { success, message in
                let js = "onConversionComplete('\(message.replacingOccurrences(of: "'", with: "\\'"))', \(success));"
                self.webView.evaluateJavaScript(js, completionHandler: nil)
            }
        }
    }
    
    // Actions - Download YouTube / Instagram Links
    private func handleDownloadMedia(url: String, type: String) {
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }
            
            Downloader.download(url: url, type: type, progressCallback: { statusLine in
                let escaped = statusLine.replacingOccurrences(of: "'", with: "\\'").replacingOccurrences(of: "\n", with: " ")
                let js = "onDownloadProgress('\(escaped)');"
                self.webView.evaluateJavaScript(js, completionHandler: nil)
            }) { success, message in
                let js = "onDownloadComplete('\(message.replacingOccurrences(of: "'", with: "\\'"))', \(success));"
                self.webView.evaluateJavaScript(js, completionHandler: nil)
            }
        }
    }
}

// Entry Point
let app = NSApplication.shared
let delegate = FlexConvertApp()
app.delegate = delegate
app.run()

// Added safety checks for selectFiles

// Handle empty list results safely

// Fixed weak memory delegate references

// Window transparency enhancement

// Applied Swift style formatter suggestions

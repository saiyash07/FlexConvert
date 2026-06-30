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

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

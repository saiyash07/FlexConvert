# 🛸 FlexConvert — Offline Media Toolkit

> **A Next-Generation Offline Media Conversion Engine built natively for macOS in Swift.**

---

## ⚡ Architecture & Tech Stack

FlexConvert is engineered as a hybrid native application combining low-level systems programming with high-performance web runtime interfaces.

```
       ┌────────────────────────────────────────────────────────┐
       │                 macOS App Container                    │
       │                                                        │
       │   ┌──────────────────┐          ┌──────────────────┐   │
       │   │  WebKit Frontend │ ◄──────► │   Swift Backend  │   │
       │   │   (HTML5/CSS3)   │  Message │ (Cocoa / Grand   │   │
       │   └──────────────────┘  Handler │  Central Dispatch)│  │
       │                             ▲   └────────┬─────────┘   │
       └─────────────────────────────┼────────────┼─────────────┘
                                     │            ▼
                             Native Bridge   Local File System
                             (WKScript)      (Sandbox Directory)
```

### 🏎️ Swift Core Engine (90% of Logic)
*   **Language:** Swift 5+
*   **Frameworks:** Cocoa (AppKit), WebKit (`WKWebView`, `WKUserContentController`, `WKScriptMessageHandler`)
*   **Concurrency:** Grand Central Dispatch (GCD) for non-blocking asynchronous file operations and heavy conversions.
*   **Networking:** Native `URLSession` API for fast and highly resilient concurrent downloads.
*   **Media APIs:** System-level Cocoa libraries for hardware-accelerated image formats and audio streams.

### 🎨 Frontend Shell
*   **Structure & Logic:** HTML5 + Vanilla ES6+ Javascript
*   **UI/UX Engine:** Sleek Vanilla CSS with responsive grid systems, vibrant high-contrast glassmorphic panels, and hardware-accelerated micro-animations.

---

## 🚀 Key Features

*   **Swift-Powered Audio & Image Conversion:** Lightning-fast offline batch processing.
*   **Native File Dialog Integrations:** Launches macOS system-level file prompts from JavaScript interfaces using Swift bridges.
*   **DevTools Debugging Console:** Pre-configured for standard native inspector support.
*   **Offline First:** Zero-dependency operations. All media transcoding happens locally on your Apple Silicon / Intel architecture.

---

## 📁 Repository Structure

*   [`main.swift`](file:///Users/saiyashpoojari/Desktop/FlexConvert/main.swift): Coordinates the core application lifecycle, window initialization, menu construction, and JavaScript-to-Swift bridge messages.
*   [`Converter.swift`](file:///Users/saiyashpoojari/Desktop/FlexConvert/Converter.swift): Implements low-level swift algorithms for image and audio data stream formatting.
*   [`Downloader.swift`](file:///Users/saiyashpoojari/Desktop/FlexConvert/Downloader.swift): Manages concurrent data streams via `URLSession` for network media downloads.
*   [`assets/`](file:///Users/saiyashpoojari/Desktop/FlexConvert/assets): Web assets (HTML/CSS/JS) rendered through standard WKWebView components.

---

## 🛠️ Build & Installation

To build and compile FlexConvert locally on macOS:

1. Clone this repository:
   ```bash
   git clone https://github.com/saiyash07/FlexConvert.git
   cd FlexConvert
   ```
2. Run the native build script:
   ```bash
   ./build_app.sh
   ```
3. Run the compiled application from the `/build` directory.

---

## 📄 License

This project is licensed under the terms of the [MIT License](file:///Users/saiyashpoojari/Desktop/FlexConvert/LICENSE). Feel free to use, distribute, and modify as per the license conditions.


<!-- Added tech stack diagram -->


<!-- Updated manual build execution commands -->


<!-- Updated features matrix -->

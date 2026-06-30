// Active tab state
let activeTab = 'image';

// Selected files state
let imageFiles = []; // Array of { name, path, size }
let selectedAudioFile = null; // { name, path, size }
let downloadType = 'video'; // 'video' or 'audio'

// Log system helper
function logToConsole(message, type = 'system') {
  const consoleEl = document.getElementById('console-output');
  if (!consoleEl) return;
  
  const logLine = document.createElement('div');
  logLine.className = `log-line ${type}`;
  logLine.textContent = `[${new Date().toLocaleTimeString()}] ${message}`;
  
  consoleEl.appendChild(logLine);
  consoleEl.scrollTop = consoleEl.scrollHeight;
}

function updateStatus(statusText, isWorking = false) {
  const indicator = document.getElementById('status-indicator');
  if (indicator) {
    indicator.textContent = statusText;
    if (isWorking) {
      indicator.style.color = '#8b5cf6';
      indicator.style.background = 'rgba(139, 92, 246, 0.1)';
    } else {
      indicator.style.color = '#06b6d4';
      indicator.style.background = 'rgba(6, 182, 212, 0.1)';
    }
  }
}

// Tab Switching
function switchTab(tabId) {
  activeTab = tabId;
  
  // Update nav buttons
  document.querySelectorAll('.nav-item').forEach(btn => {
    btn.classList.remove('active');
  });
  const activeBtn = document.getElementById(`nav-btn-${tabId}`);
  if (activeBtn) activeBtn.classList.add('active');
  
  // Update panels
  document.querySelectorAll('.tab-panel').forEach(panel => {
    panel.classList.remove('active');
  });
  const activePanel = document.getElementById(`panel-${tabId}`);
  if (activePanel) activePanel.classList.add('active');
  
  logToConsole(`Switched to ${tabId} panel.`);
}

// Open Downloads folder
function openDownloadsFolder() {
  if (window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers.openDownloads) {
    window.webkit.messageHandlers.openDownloads.postMessage({});
  } else {
    logToConsole("Downloads folder command sent to native environment.");
  }
}

// File Picker triggers
function selectFiles(type) {
  if (window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers.selectFiles) {
    window.webkit.messageHandlers.selectFiles.postMessage({ type: type });
  } else {
    // Mock for browser testing
    logToConsole(`Triggered native file selector for: ${type}`);
    if (type === 'image') {
      onFilesSelected('image', [
        { name: "photo1.jpg", path: "/Users/mock/Downloads/photo1.jpg", size: "1.2 MB" },
        { name: "photo2.jpg", path: "/Users/mock/Downloads/photo2.jpg", size: "2.4 MB" }
      ]);
    } else {
      onFilesSelected('audio', [
        { name: "recording.mp4", path: "/Users/mock/Downloads/recording.mp4", size: "18.5 MB" }
      ]);
    }
  }
}

// Native code triggers this when files are chosen or dropped
function onFilesSelected(type, filesList) {
  if (type === 'image') {
    imageFiles = [...imageFiles, ...filesList];
    renderImageList();
  } else if (type === 'audio') {
    if (filesList && filesList.length > 0) {
      selectedAudioFile = filesList[0];
      renderAudioFile();
    }
  }
}

// Image list rendering
function renderImageList() {
  const container = document.getElementById('image-file-list-container');
  const countEl = document.getElementById('image-file-count');
  const listEl = document.getElementById('image-file-list');
  const convertBtn = document.getElementById('btn-convert-image');
  
  listEl.innerHTML = '';
  
  if (imageFiles.length === 0) {
    container.classList.add('hidden');
    convertBtn.classList.add('disabled');
    convertBtn.disabled = true;
    countEl.textContent = '0';
    return;
  }
  
  container.classList.remove('hidden');
  convertBtn.classList.remove('disabled');
  convertBtn.disabled = false;
  countEl.textContent = imageFiles.length;
  
  imageFiles.forEach((file, index) => {
    const li = document.createElement('li');
    li.className = 'file-item';
    
    li.innerHTML = `
      <span class="file-item-name">${file.name}</span>
      <div>
        <span class="file-item-size">${file.size}</span>
        <button class="btn-remove-small" onclick="removeImage(${index})">✕</button>
      </div>
    `;
    listEl.appendChild(li);
  });
  
  logToConsole(`Added ${imageFiles.length} images to converter list.`);
}

function removeImage(index) {
  imageFiles.splice(index, 1);
  renderImageList();
}

// Audio details rendering
function renderAudioFile() {
  const detailsEl = document.getElementById('audio-file-details');
  const nameEl = document.getElementById('audio-file-name');
  const sizeEl = document.getElementById('audio-file-size');
  const convertBtn = document.getElementById('btn-convert-audio');
  
  if (!selectedAudioFile) {
    detailsEl.classList.add('hidden');
    convertBtn.classList.add('disabled');
    convertBtn.disabled = true;
    return;
  }
  
  detailsEl.classList.remove('hidden');
  convertBtn.classList.remove('disabled');
  convertBtn.disabled = false;
  
  nameEl.textContent = selectedAudioFile.name;
  sizeEl.textContent = selectedAudioFile.size;
  
  logToConsole(`Selected audio/video file: ${selectedAudioFile.name}`);
}

function clearAudioFile() {
  selectedAudioFile = null;
  renderAudioFile();
}

// Actions
function startImageConversion() {
  if (imageFiles.length === 0) return;
  const targetFormat = document.getElementById('image-target-format').value;
  
  const filesPaths = imageFiles.map(f => f.path);
  
  logToConsole(`Starting image conversion to ${targetFormat.toUpperCase()}...`, 'progress');
  updateStatus('Converting...', true);
  
  if (window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers.convertImages) {
    window.webkit.messageHandlers.convertImages.postMessage({
      files: filesPaths,
      format: targetFormat
    });
  } else {
    setTimeout(() => {
      logToConsole(`Mock: Successfully converted ${filesPaths.length} files to output.${targetFormat}!`, 'success');
      updateStatus('Idle', false);
    }, 1500);
  }
}

function startAudioConversion() {
  if (!selectedAudioFile) return;
  const targetFormat = document.getElementById('audio-target-format').value;
  
  logToConsole(`Starting transcode for ${selectedAudioFile.name} -> ${targetFormat.toUpperCase()}...`, 'progress');
  updateStatus('Transcoding...', true);
  
  if (window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers.convertAudio) {
    window.webkit.messageHandlers.convertAudio.postMessage({
      filePath: selectedAudioFile.path,
      format: targetFormat
    });
  } else {
    setTimeout(() => {
      logToConsole(`Mock: Successfully transcoded file to audio.${targetFormat}!`, 'success');
      updateStatus('Idle', false);
    }, 2000);
  }
}

// Downloader Specific logic
function setDownloadType(type) {
  downloadType = type;
  document.getElementById('opt-dl-video').classList.remove('active');
  document.getElementById('opt-dl-audio').classList.remove('active');
  
  if (type === 'video') {
    document.getElementById('opt-dl-video').classList.add('active');
  } else {
    document.getElementById('opt-dl-audio').classList.add('active');
  }
  logToConsole(`Selected download format: ${type.toUpperCase()}`);
}

function validateDownloaderUrl() {
  const urlVal = document.getElementById('downloader-url').value.trim();
  const dlBtn = document.getElementById('btn-download-media');
  
  const isYoutube = urlVal.includes('youtube.com') || urlVal.includes('youtu.be');
  const isInstagram = urlVal.includes('instagram.com');
  
  if (urlVal && (isYoutube || isInstagram)) {
    dlBtn.classList.remove('disabled');
    dlBtn.disabled = false;
  } else {
    dlBtn.classList.add('disabled');
    dlBtn.disabled = true;
  }
}

function startDownload() {
  const urlVal = document.getElementById('downloader-url').value.trim();
  if (!urlVal) return;
  
  logToConsole(`Initiating download for link: ${urlVal}`, 'progress');
  updateStatus('Downloading...', true);
  
  if (window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers.downloadMedia) {
    window.webkit.messageHandlers.downloadMedia.postMessage({
      url: urlVal,
      type: downloadType
    });
  } else {
    // Mock simulation
    let progress = 0;
    const interval = setInterval(() => {
      progress += 20;
      logToConsole(`Mock Download: ${progress}% completed (2.5 MB/s)`);
      if (progress >= 100) {
        clearInterval(interval);
        logToConsole("Mock: Media downloaded and saved to Downloads folder!", "success");
        updateStatus('Idle', false);
      }
    }, 600);
  }
}

// Callback functions executed by Swift Native backend
function onConversionComplete(message, success = true) {
  if (success) {
    logToConsole(message, 'success');
  } else {
    logToConsole(message, 'error');
  }
  updateStatus('Idle', false);
  
  // Clear file states on success to refresh UI
  if (success) {
    if (activeTab === 'image') {
      imageFiles = [];
      renderImageList();
    } else if (activeTab === 'audio') {
      selectedAudioFile = null;
      renderAudioFile();
    }
  }
}

function onDownloadProgress(message) {
  logToConsole(message, 'progress');
}

function onDownloadComplete(message, success = true) {
  if (success) {
    logToConsole(message, 'success');
  } else {
    logToConsole(message, 'error');
  }
  updateStatus('Idle', false);
}

// Setup Drag & Drop Handlers
function setupDragAndDrop() {
  ['image-drop-zone', 'audio-drop-zone'].forEach(id => {
    const el = document.getElementById(id);
    if (!el) return;
    
    // Prevent default behaviors
    ['dragenter', 'dragover', 'dragleave', 'drop'].forEach(eventName => {
      el.addEventListener(eventName, e => {
        e.preventDefault();
        e.stopPropagation();
      }, false);
    });
    
    // Visual indicators
    ['dragenter', 'dragover'].forEach(eventName => {
      el.addEventListener(eventName, () => {
        el.classList.add('dragover');
      }, false);
    });
    
    ['dragleave', 'drop'].forEach(eventName => {
      el.addEventListener(eventName, () => {
        el.classList.remove('dragover');
      }, false);
    });
    
    // Drop listener
    el.addEventListener('drop', e => {
      const type = id.startsWith('image') ? 'image' : 'audio';
      const dt = e.dataTransfer;
      
      if (dt && dt.files && dt.files.length > 0) {
        // Collect basic info. (Note: absolute path is only accessible in sandboxed/native WKWebView environments)
        const droppedFiles = Array.from(dt.files).map(file => {
          // Native macOS webview can attach path, otherwise use name/mock path
          return {
            name: file.name,
            path: file.path || `/Users/mock/Downloads/${file.name}`,
            size: `${(file.size / (1024 * 1024)).toFixed(2)} MB`
          };
        });
        
        onFilesSelected(type, droppedFiles);
      }
    });
  });
}

document.addEventListener('DOMContentLoaded', () => {
  setupDragAndDrop();
});

// Log cleanup for production build

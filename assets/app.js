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

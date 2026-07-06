
const debugMode = false;


// FiveM NUI Communication
const config = {
    stations: [],
    currentStation: 0,
    isPlaying: false,
    volume: 80,
    bass: 75,
    listenerCount: 128,
    bitrate: '320kbps'
};

// Initialize
document.addEventListener('DOMContentLoaded', function() {
    initializeStations();
    setupEventListeners();
    loadStationsList();
});

// Initialize stations from config
function initializeStations() {
    // These will be populated from the Lua config
    config.stations = [
        { name: "BBC Bassline", artist: "Various", icon: "🎵" },
        { name: "Blonded", artist: "Music Mix", icon: "🎧" },
        { name: "Channel X", artist: "Alternative", icon: "📻" },
        { name: "East Los FM", artist: "Latino Vibes", icon: "🌴" },
        { name: "Flylo FM", artist: "Jazz & Beats", icon: "🎹" },
        { name: "iFruit Radio", artist: "Pop Mix", icon: "🍎" },
        { name: "Lowdown Radio", artist: "Soul & Funk", icon: "🎺" },
        { name: "The Lab", artist: "Electronic", icon: "🔬" }
    ];
}

// Setup Event Listeners
function setupEventListeners() {
    // Play/Pause Button
    const playPauseBtn = document.getElementById('playPauseBtn');
    playPauseBtn.addEventListener('click', togglePlayPause);

    // Previous/Next Buttons
    document.getElementById('prevBtn').addEventListener('click', previousStation);
    document.getElementById('nextBtn').addEventListener('click', nextStation);

    // Repeat Button
    document.getElementById('repeatBtn').addEventListener('click', () => {
        sendNUIMessage('repeatToggle', {});
    });

    // Volume Controls
    document.getElementById('volumeDownBtn').addEventListener('click', () => {
        config.volume = Math.max(0, config.volume - 5);
        updateVolumeDisplay();
        sendNUIMessage('volumeChange', { volume: config.volume });
    });

    document.getElementById('volumeUpBtn').addEventListener('click', () => {
        config.volume = Math.min(100, config.volume + 5);
        updateVolumeDisplay();
        sendNUIMessage('volumeChange', { volume: config.volume });
    });

    // Bass Controls
    document.getElementById('bassDownBtn').addEventListener('click', () => {
        config.bass = Math.max(0, config.bass - 5);
        updateBassDisplay();
        sendNUIMessage('bassChange', { bass: config.bass });
    });

    document.getElementById('bassUpBtn').addEventListener('click', () => {
        config.bass = Math.min(100, config.bass + 5);
        updateBassDisplay();
        sendNUIMessage('bassChange', { bass: config.bass });
    });

    // Bluetooth/Custom URL Button
    document.getElementById('bluetoothBtn').addEventListener('click', toggleCustomUrlForm);
    document.getElementById('confirmUrlBtn').addEventListener('click', addCustomUrl);
    document.getElementById('cancelUrlBtn').addEventListener('click', toggleCustomUrlForm);

    // Reset Button
    document.getElementById('resetBtn').addEventListener('click', resetRadio);

    // ESC Key to close
document.addEventListener('keydown', (e) => {
    if (e.key !== 'Escape') return;

    const active = document.activeElement;

    if (
        active &&
        (active.id === 'streamName' || active.id === 'streamUrl')
    ) {
        return; // User is typing in the custom station form
    }

    e.preventDefault();
    e.stopPropagation();
    sendNUIMessage('closeRadio', {});
});
}

// Load Stations List
function loadStationsList() {
    const stationsList = document.getElementById('stationsList');
    stationsList.innerHTML = '';

    config.stations.forEach((station, index) => {
        const stationItem = document.createElement('div');
        stationItem.className = 'station-item' + (index === 0 ? ' active' : '');
        stationItem.innerHTML = `
            <div class="station-icon"><img src="${station.icon}" alt="${station.name}" /></div>
            <div>
                <div>${station.name}</div>
                <small>${station.artist}</small>
            </div>
        `;
        stationItem.addEventListener('click', () => selectStation(index));
        stationsList.appendChild(stationItem);
    });
}

// Select Station
function selectStation(index) {
    config.currentStation = index;
    updateStationDisplay();
    setPlayingNow(config.stations[index]);
    sendNUIMessage('changeStation', { station: index + 1 });
    config.isPlaying = true;
    updatePlayButton();
}

// Play/Pause Toggle
function togglePlayPause() {
    config.isPlaying = !config.isPlaying;
    updatePlayButton();
    if (config.isPlaying) {
        sendNUIMessage('play', {});
    } else {
        sendNUIMessage('pause', {});
    }
}

// Previous Station
function previousStation() {
    config.currentStation = (config.currentStation - 1 + config.stations.length) % config.stations.length;
    selectStation(config.currentStation);
}

// Next Station
function nextStation() {
    config.currentStation = (config.currentStation + 1) % config.stations.length;
    selectStation(config.currentStation);
}

// Update Station Display
function updateStationDisplay() {
    document.querySelectorAll('.station-item').forEach((item, index) => {
        item.classList.remove('active');
        if (index === config.currentStation) {
            item.classList.add('active');
        }
    });
}

// Set Now Playing
function setPlayingNow(station) {
    if (!station) {
        document.getElementById('nowPlayingTitle').textContent = 'No Station';
        document.getElementById('nowPlayingArtist').textContent = '';
        document.getElementById('nowPlayingStation').textContent = '';
        return;
    }

    document.getElementById('nowPlayingTitle').textContent = station.name || 'Unknown Station';
    document.getElementById('nowPlayingArtist').textContent = station.artist || '';
    document.getElementById('nowPlayingStation').textContent = station.stationName || 'Broken Brain Cells Radio';
}

// Update Play Button
function updatePlayButton() {
    const playBtn = document.getElementById('playPauseBtn');
    playBtn.textContent = config.isPlaying ? '⏸️' : '▶️';
    if (config.isPlaying) {
        playBtn.classList.add('playing');
    } else {
        playBtn.classList.remove('playing');
    }
}

// Update Volume Display
function updateVolumeDisplay() {
    const valueElement = document.getElementById('volumeValue');
    if (valueElement) {
        valueElement.textContent = config.volume + '%';
    }
}

// Update Bass Display
function updateBassDisplay() {
    const valueElement = document.getElementById('bassValue');
    if (valueElement) {
        valueElement.textContent = config.bass + '%';
    }
}

// Toggle Custom URL Form
function toggleCustomUrlForm() {
    const form = document.getElementById('customUrlForm');
    form.style.display = form.style.display === 'none' ? 'flex' : 'none';
    if (form.style.display === 'flex') {
        document.getElementById('streamName').focus();
    }
}

// Add Custom URL
function addCustomUrl() {
    const name = document.getElementById('streamName').value.trim();
    const url = document.getElementById('streamUrl').value.trim();

    if (!name || !url) {
        alert('Please enter both stream name and URL');
        return;
    }

    // Validate URL (YouTube or MP3)
    if (!isValidUrl(url)) {
        alert('Please enter a valid YouTube or MP3 URL');
        return;
    }

    // Add to stations
    const newStation = {
        name: name,
        artist: 'Custom Stream',
        icon: '🔗',
        url: url
    };
    config.stations.push(newStation);

    // Send to server
    sendNUIMessage('addCustomUrl', {
        name: name,
        url: url
    });

    // Reload stations list
    loadStationsList();

    // Clear form
    document.getElementById('streamName').value = '';
    document.getElementById('streamUrl').value = '';
    toggleCustomUrlForm();

    // Show confirmation
    showNotification(`Added: ${name}`);
}

// Validate URL
function isValidUrl(url) {
    try {
        const urlObj = new URL(url);
        return urlObj.protocol === 'http:' || urlObj.protocol === 'https:';
    } catch {
        return false;
    }
}

// Reset Radio
function resetRadio() {
    config.currentStation = 0;
    config.isPlaying = false;
    config.volume = 80;
    config.bass = 75;
    
    updateStationDisplay();
    updatePlayButton();
    updateVolumeDisplay();
    updateBassDisplay();
    setPlayingNow(config.stations[0]);
    
    sendNUIMessage('reset', {});
    showNotification('Radio Reset');
}

// Show Notification
function showNotification(message) {
    console.log('[BBC Radio] ' + message);
    // You can expand this to show toast notifications
}

// Send NUI Message
function sendNUIMessage(action, data) {
    fetch(`https://${GetParentResourceName()}/` + action, {
        method: 'POST',
        headers: {
            'Content-Type': 'application/json; charset=UTF-8',
        },
        body: JSON.stringify(data)
    }).catch(error => console.error('NUI Error:', error));
}

// Handle messages from Lua
window.addEventListener('message', function(event) {
    const item = event.data;
    
    if (item.type === 'setVisible') {
        if (item.data) {
            document.getElementById('radioContainer').style.display = 'flex';
            config.currentStation = 0;
            updateStationDisplay();
            if (config.stations && config.stations.length > 0) {
                setPlayingNow(config.stations[0]);
            } else {
                setPlayingNow(null);
            }
        } else {
            document.getElementById('radioContainer').style.display = 'none';
        }
    }

    // Receive station list and settings from Lua
    if (item.type === 'stations' && item.data) {
        try {
            const payload = item.data
            if (payload.stations && Array.isArray(payload.stations)) {
                // map payload to internal station format
                config.stations = payload.stations.map(s => ({
                    name: s.name || 'Unknown',
                    artist: s.artist || s.name || 'Radio',
                    icon: s.icon || '🎵',
                    url: s.url || '',
                    isCustom: s.isCustom || false
                }))
                loadStationsList()
            }

            if (typeof payload.volume === 'number') {
                config.volume = payload.volume
                updateVolumeDisplay()
            }
            if (typeof payload.bass === 'number') {
                config.bass = payload.bass
                updateBassDisplay()
            }
            if (typeof payload.current === 'number') {
                config.currentStation = payload.current - 1
                if (config.currentStation < 0) config.currentStation = 0
                updateStationDisplay()
                setPlayingNow(config.stations[config.currentStation])
            }
        } catch (e) {
            console.error('Failed to apply stations payload', e)
        }
    }
});

// Toggle radio container visibility in browser preview with D key
if (debugMode) {
    window.addEventListener('keydown', function(event) {
        if (event.key === 'd' || event.key === 'D') {
            const container = document.getElementById('radioContainer');
            if (!container) return;

            container.style.display =
                container.style.display === 'none' ? 'flex' : 'none';
        }
    });
}

// Initialize on page load
const radioContainer = document.getElementById('radioContainer');
if (radioContainer) {
    radioContainer.style.display = 'none';
}
if (config.stations && config.stations.length > 0) {
    selectStation(0);
} else {
    setPlayingNow(null);
}

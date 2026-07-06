# BBC Radio - FiveM Radio Resource

A fully featured custom radio player resource for FiveM with support for YouTube links, MP3 streams, and default GTA radio stations.

## Features

✅ **Custom Radio Stations** - Add your own YouTube & MP3 streams  
✅ **GTA Radio Stations** - Pre-configured default stations  
✅ **Bluetooth/Stream Input** - Add custom URLs via the UI  
✅ **Volume Control** - Adjustable volume with visual feedback  
✅ **Bass Control** - Control bass levels (0-100%)  
✅ **Station Switching** - Quick station switching with visual feedback  
✅ **Neon UI** - Cyberpunk-themed interface matching GTA V aesthetic  
✅ **Responsive** - Works on different resolutions  

## Installation

1. Place the entire `BBC-RADIO-FIVEM` folder in your `resources` directory
2. Add `ensure BBC-RADIO-FIVEM` to your `server.cfg`
3. Restart your server or use `refresh` command

## Usage

### Command
```
/bbcradio
```
Opens the radio player interface.

### Adding Custom Streams

1. Click the **"🔗 Add Stream"** button (Bluetooth icon)
2. Enter the stream name
3. Paste your YouTube or MP3 URL
4. Click **"Add"**

**Supported URL formats:**
- Direct MP3 URLs: `https://example.com/stream.mp3`
- YouTube: `https://www.youtube.com/watch?v=...`
- M3U8 streams: `https://example.com/stream.m3u8`

### Controls

| Button | Action |
|--------|--------|
| ▶️ Play/Pause | Play or pause the current station |
| ⏮️ Previous | Switch to previous station |
| ⏭️ Next | Switch to next station |
| 🔄 Repeat | Toggle repeat mode |
| Volume − / + | Adjust volume |
| BASS LEVEL | Adjust bass |
| RESET | Reset all settings |

### Keyboard

- **ESC** - Close the radio player

## Configuration

Edit `config.lua` to customize:

```lua
Config.Command = "bbcradio"        -- Command to open radio
Config.Volume = 0.3                 -- Default volume (0.0-1.0)
Config.Distance = 100.0             -- Hearing distance
Config.FadeSpeed = 0.05             -- Volume fade speed

-- Add stations to Config.Stations table
```

## File Structure

```
BBC-RADIO-FIVEM/
├── fxmanifest.lua          -- Resource manifest
├── config.lua              -- Configuration file
├── client/
│   └── client.lua          -- Client-side Lua
├── server/
│   └── server.lua          -- Server-side Lua
└── html/
    ├── index.html          -- Radio UI
    ├── style.css           -- Styling
    ├── js/
    │   └── script.js       -- Frontend logic
    └── assets/
        ├── icons/          -- Station icons (add custom PNGs here)
        └── sounds/         -- Sound effects (optional)
```

## Troubleshooting

### Radio not opening
- Check console for errors: `tail -f server.log`
- Ensure resource is started: `status BBC-RADIO-FIVEM`
- Check command is correct: `/bbcradio`

### Streams not playing
- Verify URL is valid and accessible
- Try using direct MP3 links first
- Check firewall/network restrictions

### UI not showing
- Clear browser cache in FiveM
- Verify HTML/CSS/JS files exist
- Check console (F8) for JavaScript errors

## Customization

### Adding Custom Icons
Place PNG files (suggested: 48x48px) in `html/assets/icons/` and reference them in config.lua

### Changing UI Theme
Edit `html/style.css` to modify colors. Main color variables:
- `#00ff00` - Primary neon green
- `#0a0a0a` - Dark background
- `#ff6400` - Accent orange

## Credits

**Created for FiveM**  
Inspired by DivineXST  
Broken Brain Cells

## License

Paid For Use And Free To Modify 

---

**Note**: For production use, consider:
- Adding proper stream authentication if needed
- Implementing volume persistence (database storage)
- Adding stream information display (now playing metadata)
- Creating admin commands for managing stations

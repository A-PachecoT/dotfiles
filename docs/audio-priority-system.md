# Audio Priority System Documentation

## Overview

The audio priority system is a sophisticated HammerSpoon-based automation that intelligently manages audio device switching on macOS. It operates in two distinct modes (HEADPHONE and SPEAKER) with device-specific priority lists, automatic device detection, and a StableBar widget for visual feedback (SketchyBar until 2026-12-10).

## Architecture

### Component Overview

```
┌─────────────────────────────────────────────────────────────────┐
│                     Audio Priority System                       │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│  ┌──────────────────┐       ┌──────────────────────────────┐   │
│  │   HammerSpoon    │       │   StableBar `audio-mode`     │   │
│  │  (Core Logic)    │◄─────►│     (Visual Feedback)        │   │
│  │                  │       │                              │   │
│  │ • Device Watcher │       │ • Mode icon (SF Symbol)      │   │
│  │ • Priority Logic │       │ • Device name in tooltip     │   │
│  │ • Mode Toggle    │       │ • Click Handler              │   │
│  │ • State Persist  │       │                              │   │
│  └──────────────────┘       └──────────────────────────────┘   │
│                                                                  │
│  ┌──────────────────────────────────────────────────────────┐   │
│  │              macOS Audio System                          │   │
│  │  • Device Connect/Disconnect Events                     │   │
│  │  • Default Device Changes                               │   │
│  │  • Audio Routing                                        │   │
│  └──────────────────────────────────────────────────────────┘   │
└─────────────────────────────────────────────────────────────────┘
```

### File Structure

```
dotfiles/
├── hammerspoon/
│   └── .hammerspoon/
│       ├── init.lua                    # Main config - hotkey bindings
│       └── audio-priority.lua          # Core audio priority logic
├── macos/stablebar/.config/stablebar/
│   ├── config.json                     # widget `audio-mode` (script, click → toggleAudioMode())
│   └── widgets/audio-mode.sh           # prints the mode icon + tooltip as JSON
└── scripts/
    └── audio-priority.sh              # DEPRECATED - legacy bash script
```

## Operating Modes

The system operates in two mutually exclusive modes that determine output device priority.

### HEADPHONE MODE (Default)

**Output Device Priority:**
1. **Philips TAT1215** - Wireless earbuds (highest priority)
2. **WH-1000XM4** - Sony wireless headphones
3. **fifine** - USB audio interface (speaker output)
4. **Echo Dot-1DH** - Amazon Echo speaker
5. **MacBook Pro Speakers** - Built-in speakers (fallback)

**Input Device Priority:**
1. **fifine Microphone** - USB microphone
2. **MacBook Pro Microphone** - Built-in microphone

**Use Cases:**
- Personal listening with headphones/earbuds
- Recording with external microphone
- Default mode for most work scenarios

**Bar indicator:**
- Icon: `headphones` (SF Symbol), tooltip «Audífonos · <device>»

### SPEAKER MODE

**Output Device Priority:**
1. **Echo Dot-1DH** - Amazon Echo speaker (highest priority)
2. **MacBook Pro Speakers** - Built-in speakers (fallback)

**Note:** This mode **skips** all headphones and the fifine speaker output.

**Input Device Priority:**
- Same as HEADPHONE MODE (fifine > MacBook Pro Microphone)

**Use Cases:**
- Room audio for shared listening
- Video calls with speaker audio
- Presentations
- Background music while moving around

**Bar indicator:**
- Icon: `hifispeaker.fill` (SF Symbol), tooltip «Parlante · <device>»

## Core Logic Flow

### 1. Initialization Sequence

```lua
-- On HammerSpoon startup:
1. Load persisted mode state from hs.settings
2. Start audio device watcher
3. Detect all available devices
4. Apply priority logic for both output/input
5. Repaint the bar widget (StableBar `audio-mode`)
6. Show startup notification
```

**File:** `hammerspoon/.hammerspoon/audio-priority.lua:152-164`

### 2. Device Change Detection

HammerSpoon uses `hs.audiodevice.watcher` to monitor three types of events:

| Event Code | Description | Action |
|------------|-------------|--------|
| `dev#` | Device connected/disconnected | Immediately re-apply priority logic |
| `dOut` | Default output device changed | Wait 0.5s, then enforce priority |
| `dIn` | Default input device changed | Wait 0.5s, then enforce priority |

**Why the 0.5s delay?**
macOS can trigger multiple rapid events during device transitions. The delay allows the system to stabilize before enforcing priorities.

**File:** `hammerspoon/.hammerspoon/audio-priority.lua:120-149`

### 3. Priority Selection Algorithm

```lua
function setOutputDevice()
    -- Step 1: Detect all available devices
    local devices = {
        fifine = deviceExists("fifine", false),
        philips = deviceExists("Philips TAT1215", false),
        wh1000xm4 = deviceExists("WH-1000XM4", false),
        echo = deviceExists("Echo Dot-1DH", false),
        macbook = deviceExists("MacBook Pro Speakers", false)
    }

    -- Step 2: Apply mode-specific priority
    if speakerMode then
        -- SPEAKER MODE: echo > macbook
        try_device(echo) OR try_device(macbook)
    else
        -- HEADPHONE MODE: philips > wh1000xm4 > fifine > echo > macbook
        try_device(philips) OR try_device(wh1000xm4) OR
        try_device(fifine) OR try_device(echo) OR try_device(macbook)
    end

    -- Step 3: Repaint the bar widget
    updateBarMode()
end
```

**Device Detection:**
- Uses fuzzy string matching (`string.find()`) to handle variations in device names
- Searches through `hs.audiodevice.allOutputDevices()` or `hs.audiodevice.allInputDevices()`
- Returns device object or `nil` if not found

**File:** `hammerspoon/.hammerspoon/audio-priority.lua:27-83`

### 4. Input Device Logic

Input device selection is **mode-independent** and always follows the same priority:

```lua
function setInputDevice()
    fifine = deviceExists("fifine", true)
    macbook = deviceExists("MacBook Pro Microphone", true)

    -- Priority: fifine > macbook
    try_input(fifine) OR try_input(macbook)
end
```

**Critical Rule:** The WH-1000XM4 microphone is **NEVER** selected, even when the headphones are connected. This is intentional because:
- The WH-1000XM4 microphone has poor quality over Bluetooth
- The fifine USB microphone provides superior audio quality
- Automatic switching to WH-1000XM4 mic would degrade call/recording quality

**File:** `hammerspoon/.hammerspoon/audio-priority.lua:85-102`

## Mode Switching

### Toggle Mechanism

```lua
function toggleMode()
    -- 1. Flip the boolean state
    speakerMode = not speakerMode

    -- 2. Persist to disk (survives restarts)
    hs.settings.set("audioMode.speakerMode", speakerMode)

    -- 3. Show notification
    hs.notify.new({
        title = "Audio Priority",
        informativeText = speakerMode ? "SPEAKER MODE" : "HEADPHONE MODE"
    }):send()

    -- 4. Immediately re-apply priority logic
    setOutputDevice()
    setInputDevice()

    -- 5. Repaint the bar widget
    updateBarMode()  -- StableBar --refresh audio-mode
end
```

**File:** `hammerspoon/.hammerspoon/audio-priority.lua:166-181`

### Persistence

The mode state is stored in HammerSpoon's persistent settings:

```lua
-- On startup - load from disk
M.speakerMode = hs.settings.get("audioMode.speakerMode") or false

-- On toggle - save to disk
hs.settings.set("audioMode.speakerMode", M.speakerMode)
```

**Storage Location:** `~/Library/Preferences/org.hammerspoon.Hammerspoon.plist`

**Benefits:**
- Mode persists across HammerSpoon reloads
- Mode persists across system restarts
- No external configuration files needed

## StableBar Integration

Since 2026-12-10 the indicator is StableBar's script widget `audio-mode`
(`macos/stablebar/.config/stablebar/config.json`).

- **Display**: `widgets/audio-mode.sh` asks Hammerspoon (`hs -c`, 2 s timeout) for
  `audioMode.speakerMode` and the default output device, and prints
  `{"icon": "headphones"|"hifispeaker.fill", "tooltip": "<Audífonos|Parlante> · <device> (clic para cambiar)"}`.
- **Refresh**: on StableBar's `outputDeviceChange` event, and whenever Hammerspoon calls
  `updateBarMode()` → `StableBar --refresh audio-mode` (mode toggle, pin, device change).
- **Click**: `onClick` runs `hs -c 'toggleAudioMode()'` (global defined in `init.lua`).

## User Interactions

### Hotkeys

| Hotkey | Action | Description |
|--------|--------|-------------|
| `Ctrl+Alt+A` | Manual trigger | Force re-apply priority logic immediately |
| `Cmd+Alt+0` | Toggle mode | Switch between HEADPHONE and SPEAKER modes |

**File:** `hammerspoon/.hammerspoon/init.lua:30-36`

### Bar Click

- **Left click** on the audio mode indicator → Toggle between modes

### Automatic Switching

The system automatically responds to:
- USB device connection (fifine microphone/speaker)
- Bluetooth device connection (WH-1000XM4, Philips TAT1215)
- Bluetooth device disconnection
- Manual system audio changes (partially - will re-enforce priority after 0.5s)

## Common Scenarios

### Scenario 1: Connect WH-1000XM4 Headphones

```
Initial State: Using MacBook Pro Speakers (HEADPHONE MODE)

1. User powers on WH-1000XM4
2. Bluetooth connects
3. macOS triggers "dev#" event
4. HammerSpoon detects WH-1000XM4 available
5. Applies priority: WH-1000XM4 > MacBook (WH-1000XM4 wins)
6. Switches output to WH-1000XM4
7. Input stays on MacBook Pro Microphone (fifine not connected)
8. Bar updates: headphones icon, «Sony WH-1000XM4»
```

### Scenario 2: Toggle to SPEAKER MODE

```
Current State: Using WH-1000XM4 (HEADPHONE MODE)
Echo Dot is available

1. User clicks the bar's audio-mode widget (or presses Cmd+Alt+0)
2. HammerSpoon toggles speakerMode = true
3. Persists state to disk
4. Applies SPEAKER MODE priority: Echo Dot > MacBook
5. Switches output to Echo Dot (WH-1000XM4 skipped!)
6. Input unchanged (fifine > MacBook priority)
7. Bar updates: speaker icon, «Echo Dot»
8. Notification: "Switched to SPEAKER MODE"
```

### Scenario 3: Connect fifine During SPEAKER MODE

```
Current State: SPEAKER MODE, using Echo Dot

1. User plugs in fifine USB device
2. macOS detects new audio device
3. HammerSpoon receives "dev#" event
4. Applies SPEAKER MODE priority: Echo Dot > MacBook
5. Output stays on Echo Dot (fifine skipped in speaker mode)
6. Applies INPUT priority: fifine > MacBook
7. Switches input to fifine Microphone
8. Bar: speaker icon, «Echo Dot» (output unchanged)
```

### Scenario 4: System Preference Manual Change

```
Current State: HEADPHONE MODE, using Philips TAT1215
User manually changes output in System Settings to MacBook Pro Speakers

1. macOS changes default output device
2. HammerSpoon receives "dOut" event
3. Waits 0.5 seconds (debounce)
4. Checks priority: Philips TAT1215 still available
5. Overrides user change, switches back to Philips TAT1215
6. Bar: headphones icon, «Philips Earbuds»

Note: The system enforces priority and will override manual changes!
```

## Debugging

### HammerSpoon Console

View real-time logs with colored output:

```bash
# Show console
hs -c "hs.console.show()"

# Example log output:
🎧 Audio Priority: Setting output device...
🎧 Audio Priority: Found fifine: NO
🎧 Audio Priority: Found Philips TAT1215: YES
🎧 Audio Priority: Found WH-1000XM4: NO
🎧 Audio Priority: Found Echo Dot-1DH: YES
🎧 Audio Priority: Found MacBook: YES
🎧 Audio Priority: Current mode: HEADPHONE MODE
🎧 Audio Priority: ✅ Output: Philips TAT1215 (headphone mode)
```

### Check Current Devices

```bash
# List all output devices
hs -c "for _, d in pairs(hs.audiodevice.allOutputDevices()) do print(d:name()) end"

# List all input devices
hs -c "for _, d in pairs(hs.audiodevice.allInputDevices()) do print(d:name()) end"

# Check current defaults
hs -c "print(hs.audiodevice.defaultOutputDevice():name())"
hs -c "print(hs.audiodevice.defaultInputDevice():name())"
```

### Check Persisted Mode

```bash
# Get current mode setting
hs -c "print(hs.settings.get('audioMode.speakerMode'))"

# Manually set mode
hs -c "hs.settings.set('audioMode.speakerMode', false)"  # HEADPHONE
hs -c "hs.settings.set('audioMode.speakerMode', true)"   # SPEAKER
```

### Force Reload

```bash
# Reload HammerSpoon configuration
hs -c "hs.reload()"

# Repaint the bar widget
/Applications/StableBar.app/Contents/MacOS/StableBar --refresh audio-mode

# Manually trigger priority check
hs -c "audioPriority.manualTrigger()"
```

## Troubleshooting

### Problem: Device not switching automatically

**Diagnosis:**
```bash
# Check if watcher is running
hs -c "print(hs.audiodevice.watcher.isRunning())"
# Should return: true

# Check available devices
hs -c "for _, d in pairs(hs.audiodevice.allOutputDevices()) do print(d:name()) end"
```

**Solution:**
1. Verify device is actually connected (check Bluetooth/USB)
2. Check device name matches the search string in `deviceExists()`
3. Reload HammerSpoon: `hs -c "hs.reload()"`

### Problem: Wrong device selected

**Diagnosis:**
Check the priority order and current mode.

```bash
# Check current mode
hs -c "print(hs.settings.get('audioMode.speakerMode') and 'SPEAKER' or 'HEADPHONE')"

# Manually trigger with logging
hs -c "audioPriority.manualTrigger()"
# Check console for device detection logs
```

**Solution:**
1. Ensure you're in the correct mode (HEADPHONE vs SPEAKER)
2. Verify priority order matches your expectations
3. Check device names match exactly (case-sensitive partial matching)

### Problem: Bar widget not updating

**Diagnosis:**
```bash
# What the widget prints (must be JSON with icon + tooltip)
~/.config/stablebar/widgets/audio-mode.sh

# What StableBar has for it
/Applications/StableBar.app/Contents/MacOS/StableBar --query audio-mode
```

**Solution:**
1. Force a repaint: `StableBar --refresh audio-mode`
2. If the script prints an empty icon, Hammerspoon's `hs` CLI did not answer: check `hs.ipc` is loaded
3. Validate the config: `StableBar --validate ~/.config/stablebar/config.json`

### Problem: Mode not persisting across restarts

**Diagnosis:**
```bash
# Check if setting is saved
hs -c "print(hs.settings.get('audioMode.speakerMode'))"
```

**Solution:**
1. Ensure HammerSpoon has proper permissions (System Settings > Privacy & Security)
2. Check plist file exists and is writable:
   ```bash
   ls -la ~/Library/Preferences/org.hammerspoon.Hammerspoon.plist
   ```
3. Manually test persistence:
   ```bash
   hs -c "hs.settings.set('audioMode.speakerMode', true)"
   hs -c "hs.reload()"
   hs -c "print(hs.settings.get('audioMode.speakerMode'))"  # Should return: true
   ```

### Problem: Click handler not working

**Diagnosis:**
```bash
# Test global function directly
hs -c "toggleAudioMode()"
```

**Solution:**
1. Ensure global function is defined in `init.lua`
2. Verify IPC is enabled: `hs.ipc.cliInstall()` in init.lua
3. Check the widget's `onClick` in `macos/stablebar/.config/stablebar/config.json`

## Legacy Components

### audio-priority.sh (DEPRECATED)

**File:** `scripts/audio-priority.sh`

**Status:** Deprecated in favor of HammerSpoon implementation

**Why deprecated:**
- Required external tool `SwitchAudioSource`
- No automatic device detection (manual execution only)
- No mode switching capability
- No SketchyBar integration
- Less reliable device matching

**Kept for:** Backup/reference purposes

**Old priority (for reference):**
- Output: WH-1000XM4 > fifine > MacBook Pro Speakers
- Input: fifine > MacBook Pro Microphone

## Design Philosophy

### Why Two Modes?

The dual-mode system addresses a common frustration: audio devices have different use cases.

**Problem:** When using speakers for room audio, you don't want the system to automatically switch to headphones just because they're paired. Conversely, when working with headphones, you want them to take priority.

**Solution:** Explicit mode switching gives the user control over the intended audio context.

### Why Persistent State?

Mode preference reflects the user's current working context, which often spans multiple days:
- Working from home office → HEADPHONE MODE for days
- Hosting a gathering → SPEAKER MODE for the event
- Recording content → HEADPHONE MODE for weeks

Requiring mode re-selection after every restart would be frustrating.

### Why Override Manual Changes?

The system enforces priority to prevent "audio device chaos":
- macOS can automatically switch devices unexpectedly
- Applications can change default devices
- Temporary device disconnections can cause fallback to wrong device

By enforcing priority, the system ensures predictable, consistent behavior.

### Why Exclude WH-1000XM4 Microphone?

The WH-1000XM4 microphone quality over Bluetooth is significantly worse than:
- USB microphones (fifine)
- Even built-in MacBook microphone

Allowing automatic selection would degrade call/recording quality. The explicit exclusion ensures quality is maintained.

## Performance Considerations

### Event Debouncing

The 0.5s delay on `dOut` and `dIn` events prevents:
- Rapid device switching loops
- Conflict with system audio transitions
- Multiple unnecessary priority checks

### Lazy Evaluation

Priority checking stops at the first successful device:
```lua
if philips then
    philips:setDefaultOutputDevice()
    return  -- Don't check remaining devices
end
```

This minimizes CPU usage and device queries.

## Future Enhancements

### Potential Improvements

1. **Per-Application Audio Routing**
   - Route Zoom/Slack to headphones even in SPEAKER MODE
   - Route music apps to speakers even in HEADPHONE MODE

2. **Time-Based Mode Switching**
   - Auto-switch to SPEAKER MODE outside work hours
   - Auto-switch to HEADPHONE MODE during meeting times

3. **Location-Based Modes**
   - Detect WiFi network to infer location
   - Home network → SPEAKER MODE
   - Office network → HEADPHONE MODE

4. **Device-Specific Profiles**
   - Save device combinations as named profiles
   - "Recording" profile: fifine input + WH-1000XM4 output
   - "Presentation" profile: Echo output + MacBook input

5. **UI Enhancements**
   - Bar popup showing all available devices
   - Quick device override without changing mode
   - Battery level indicators for Bluetooth devices

### Implementation Notes

Most enhancements would require:
- Additional HammerSpoon modules (wifi location detection)
- More complex state management (profiles, schedules)
- Extended bar UI (popups, device lists)

Current implementation prioritizes simplicity and reliability over features.

## Related Documentation

- [HammerSpoon API Reference](http://www.hammerspoon.org/docs/)
- [StableBar](https://stablebar.app/)
- [macOS Audio Device Management](https://developer.apple.com/documentation/coreaudio)

## Changelog

### 2026-12-10
- Indicator moved from SketchyBar to StableBar's `audio-mode` widget (`updateBarMode()` → `StableBar --refresh audio-mode`)

### 2025-10-21
- Added Philips TAT1215 as highest priority output device in HEADPHONE MODE
- Updated device priority documentation
- Enhanced SketchyBar display name mappings

### 2024-XX-XX
- Initial implementation with HEADPHONE/SPEAKER mode system
- HammerSpoon audio device watcher
- SketchyBar integration with click handler
- Persistent mode state across restarts
- Deprecated legacy bash script

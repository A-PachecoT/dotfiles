#!/bin/bash

# Reload all three apps: StableBar, AeroSpace, and HammerSpoon

# Reload StableBar (re-reads ~/.config/stablebar/config.json)
/Applications/StableBar.app/Contents/MacOS/StableBar --reload

# Reload AeroSpace configuration
/opt/homebrew/bin/aerospace reload-config

# Reload HammerSpoon via URL scheme
# Avoids both `hs` CLI PATH conflicts (HubSpot CLI shadows it) and
# the requirement for hs.allowAppleScript(true) in init.lua.
open -g "hammerspoon://reload"

# Show notification that reload is complete
osascript -e 'display notification "StableBar, AeroSpace, and HammerSpoon reloaded" with title "Configuration Reloaded"'

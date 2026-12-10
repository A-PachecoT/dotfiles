#!/bin/bash

# Hard reset: Force quit and reopen StableBar and HammerSpoon.
# Useful when one of them wedges and a reload doesn't recover it.
#
# AeroSpace is intentionally NOT restarted here: restarting it reshuffles all
# workspaces/spaces. StableBar reads AeroSpace by itself (`aerospace subscribe`)
# and reconnects when it starts again.

STABLEBAR=/Applications/StableBar.app/Contents/MacOS/StableBar

# Ask StableBar to quit; if it is wedged and doesn't, kill it. Then reopen.
"$STABLEBAR" --quit 2>/dev/null
sleep 0.5
pkill -9 -x StableBar 2>/dev/null
sleep 0.3
open -a StableBar

# Force quit HammerSpoon and reopen
killall Hammerspoon 2>/dev/null
sleep 0.5
open -a Hammerspoon

# Show notification
osascript -e 'display notification "Force restarting StableBar and HammerSpoon" with title "Hard Reset"'

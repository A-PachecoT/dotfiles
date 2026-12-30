#!/bin/bash

# Hard reset: Force quit and reopen StableBar and HammerSpoon.
# Useful when one of them wedges and a reload doesn't recover it.
#
# AeroSpace is only restarted when its socket file is gone (then the CLI and
# StableBar's workspaces are dead and nothing else recovers them): restarting it
# reshuffles all workspaces. Otherwise StableBar reconnects by itself.

STABLEBAR=/Applications/StableBar.app/Contents/MacOS/StableBar

if [ ! -S "/tmp/bobko.aerospace-$(id -un).sock" ]; then
	osascript -e 'quit app "AeroSpace"' 2>/dev/null
	for _ in 1 2 3 4 5 6 7 8 9 10; do pgrep -xq AeroSpace || break; sleep 0.5; done
	pkill -x AeroSpace 2>/dev/null && sleep 1
	open -a AeroSpace
	sleep 2
fi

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

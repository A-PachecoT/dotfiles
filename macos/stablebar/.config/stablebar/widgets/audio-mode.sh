#!/bin/bash
# Modo de audio de Hammerspoon (audífonos / parlante) para StableBar. Clic alterna: toggleAudioMode().
HS=/Applications/Hammerspoon.app/Contents/Frameworks/hs/hs
mode=$(perl -e 'alarm 2; exec @ARGV' "$HS" -c 'print(hs.settings.get("audioMode.speakerMode") and "speaker" or "headphone")' 2>/dev/null)
dev=$(perl -e 'alarm 2; exec @ARGV' "$HS" -c 'print(hs.audiodevice.defaultOutputDevice():name())' 2>/dev/null)
if [[ "$mode" == "speaker" ]]; then icon=hifispeaker.fill; label="Parlante"; else icon=headphones; label="Audífonos"; fi
printf '{"text":"","icon":"%s","color":"#7aa2f7","tooltip":"%s · %s (clic para cambiar)"}' "$icon" "$label" "${dev:-sin salida}"

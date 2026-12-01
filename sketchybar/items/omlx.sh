#!/usr/bin/env bash

omlx=(
  update_freq=10
  updates=on
  drawing=off
  script="$PLUGIN_DIR/omlx.sh"
)

sketchybar \
  --add item omlx right \
  --set omlx "${omlx[@]}" icon="󰚩" label="OMLX"

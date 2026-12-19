#!/bin/sh
# Run on macOS with the Swift command-line tools. No source artwork is
# read except the project's own logo in artwork/AstraPad.svg.
set -eu
cd "$(dirname "$0")/.."
mkdir -p build
cache="${TMPDIR:-/tmp}/astrapad-swift-cache"
swift -module-cache-path "$cache" artwork/Brand.swift
for part in Controls Frames Party Compass CompassDetails CompassIcons ClassGlyphs
do
    cat artwork/Canvas.swift "artwork/$part.swift" | swift -module-cache-path "$cache" -
done

#!/bin/bash
set -eu
cd "$(dirname "$0")"
export MACOSX_DEPLOYMENT_TARGET=14.0
app="Printer Plus.app/Contents"
mkdir -p .build "$app/MacOS" "$app/Resources"
clang -O2 -c Sources/USB.c -o .build/USB.o
swiftc -O -module-cache-path .build/cache -import-objc-header Sources/USB.h Sources/*.swift .build/USB.o -framework IOKit -o "$app/MacOS/PrinterPlus"
swift -module-cache-path .build/cache Tests/Icon.swift
iconutil -c icns .build/Scanner.iconset -o "$app/Resources/Scanner.icns"
cp Info.plist "$app/"
codesign --force --sign - "Printer Plus.app"
codesign --verify --strict "Printer Plus.app"

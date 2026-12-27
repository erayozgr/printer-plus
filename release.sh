#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
export MACOSX_DEPLOYMENT_TARGET=14.0
mkdir -p .build dist
stage=$(mktemp -d .build/release.XXXXXX)
bundle="$stage/Printer Plus.app"
mkdir -p "$bundle/Contents/MacOS" "$bundle/Contents/Resources"
for arch in arm64 x86_64; do
  target="$arch-apple-macosx$MACOSX_DEPLOYMENT_TARGET"
  clang -target "$target" -O2 -c Sources/USB.c -o "$stage/$arch.o"
  swiftc -target "$target" -O -module-cache-path .build/cache -import-objc-header Sources/USB.h Sources/*.swift "$stage/$arch.o" -framework IOKit -o "$stage/$arch"
done
binary="$bundle/Contents/MacOS/PrinterPlus"
lipo -create "$stage/arm64" "$stage/x86_64" -output "$binary"
for arch in arm64 x86_64; do lipo -archs "$binary" | grep -qw "$arch"; done
swiftc -module-cache-path .build/cache -import-objc-header Sources/USB.h Sources/Language.swift Sources/Scanner.swift Sources/Capabilities.swift Tests/Protocol.swift "$stage/$(uname -m).o" -framework IOKit -o "$stage/test"
"$stage/test"
swift -module-cache-path .build/cache Tests/Icon.swift
iconutil -c icns .build/Scanner.iconset -o "$bundle/Contents/Resources/Scanner.icns"
cp Info.plist "$bundle/Contents/"
codesign --force --sign - "$bundle"
codesign --verify --strict --all-architectures "$bundle"
version=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' Info.plist)
file="Printer-Plus-$version-universal.zip"
ditto -c -k --norsrc --keepParent "$bundle" "$stage/$file"
ditto -x -k "$stage/$file" "$stage/check"
codesign --verify --strict --all-architectures "$stage/check/Printer Plus.app"
mv "$stage/$file" dist/
cd dist
shasum -a 256 "$file" > "$file.sha256"
shasum -a 256 -c "$file.sha256"

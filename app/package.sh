#!/bin/sh
set -eu
cd "$(dirname "$0")"
cargo build
mkdir -p target/OwO.app/Contents/MacOS
cp target/debug/OwO target/OwO.app/Contents/MacOS/OwO
mkdir -p target/OwO.app/Contents/Resources
cp Icons/*.tiff Icons/OwO.icns target/OwO.app/Contents/Resources/
python3 - <<'PY'
import plistlib
info=dict(CFBundleIconFile='OwO.icns',CFBundleName='OwO',CFBundleDisplayName='OwO',CFBundleExecutable='OwO',CFBundleIdentifier='local.craft.owo.viewer',CFBundlePackageType='APPL',CFBundleShortVersionString='2.0',CFBundleVersion='2.0',LSMinimumSystemVersion='14.0',NSHighResolutionCapable=True,CFBundleDevelopmentRegion='zh-Hans',CFBundleLocalizations=['zh-Hans'],CFBundleDocumentTypes=[dict(CFBundleTypeName='图片',CFBundleTypeRole='Viewer',LSHandlerRank='Alternate',LSItemContentTypes=['public.jpeg','public.png','public.heic','public.heif','org.webmproject.webp','com.compuserve.gif','public.tiff','com.microsoft.bmp','public.folder'])])
with open('target/OwO.app/Contents/Info.plist','wb') as f:plistlib.dump(info,f)
PY
codesign --force --sign - target/OwO.app
codesign --verify --strict target/OwO.app
touch target/OwO.app

.PHONY: gen open build test lint screenshot screenshot-ios clean archive export dmg release-check appcast install reinstall

PROJECT := Cairn.xcodeproj
SCHEME  := Cairn
VERSION ?= 0.3.0
BUILD_DIR := build
ARCHIVE_PATH := $(BUILD_DIR)/Cairn.xcarchive
EXPORT_PATH  := $(BUILD_DIR)/export
DMG_PATH     := $(BUILD_DIR)/Cairn-$(VERSION).dmg

# Default build / test runs on macOS so it works without an iOS SDK installed and
# without a real signing team. The app is ad-hoc signed while keeping the shipped
# sandbox, network-client, and user-selected-file entitlements intact.
LOCAL_XCFLAGS := \
	CODE_SIGN_IDENTITY="-" \
	CODE_SIGN_STYLE=Manual \
	DEVELOPMENT_TEAM=""

DESTINATION ?= platform=macOS,arch=arm64

# Per-checkout DerivedData keeps parallel git worktrees from sharing build state.
DERIVED_DATA ?= $(BUILD_DIR)/DerivedData
# Keep errors, warnings, test counts, and the final status line. LOG_FILTER=cat shows full logs.
LOG_FILTER ?= grep -E ': (error|warning): |Executed [0-9]+ tests?|\*\* [A-Z ]+ \*\*'
# Focused tests: make test ONLY=CairnTests/SnapshotServiceTests
ONLY ?=
XCODEBUILD := xcodebuild -project $(PROJECT) -scheme $(SCHEME) \
	-derivedDataPath $(DERIVED_DATA)

# Mac update feed (Sparkle). Its tools arrive with the package on the first build.
SPARKLE_BIN  := $(DERIVED_DATA)/SourcePackages/artifacts/sparkle/Sparkle/bin
APPCAST_DIR  := $(BUILD_DIR)/appcast
# Feed holding earlier releases; the release workflow passes the copy on main.
APPCAST_BASE ?= docs/appcast.xml
APPCAST_FLAGS := --embed-release-notes \
	--download-url-prefix https://github.com/zhuangqh/cairn/releases/download/v$(VERSION)/ \
	-o $(APPCAST_DIR)/appcast.xml $(APPCAST_DIR)

gen:
	xcodegen generate

open: gen
	open $(PROJECT)

build: gen
	set -o pipefail; $(XCODEBUILD) \
		-destination '$(DESTINATION)' -configuration Debug \
		$(LOCAL_XCFLAGS) build | $(LOG_FILTER)

test: gen
	set -o pipefail; $(XCODEBUILD) \
		-destination '$(DESTINATION)' -configuration Debug \
		-enableCodeCoverage NO $(if $(ONLY),-only-testing:$(ONLY)) \
		$(LOCAL_XCFLAGS) test | $(LOG_FILTER)

lint:
	swiftlint lint

# Debug-only: launch with in-memory sample data and capture the window.
# make screenshot SCREEN=assets LANG_CODE=zh-Hans APPEARANCE=dark OUT=build/screenshots/assets.png
screenshot: build
	SCREEN="$(SCREEN)" LANG_CODE="$(LANG_CODE)" APPEARANCE="$(APPEARANCE)" OUT="$(OUT)" \
		scripts/screenshot-macos.sh

# Same as screenshot, on a simulator (default: the booted one). Set DEVICE=<udid> to pick one.
screenshot-ios: gen
	$(MAKE) build DESTINATION='generic/platform=iOS Simulator'
	DEVICE="$(DEVICE)" SCREEN="$(SCREEN)" LANG_CODE="$(LANG_CODE)" APPEARANCE="$(APPEARANCE)" OUT="$(OUT)" \
		scripts/screenshot-ios.sh

clean:
	rm -rf build DerivedData $(PROJECT)

archive: gen
	mkdir -p $(BUILD_DIR)
	set -o pipefail; $(XCODEBUILD) \
		-configuration Release -destination 'generic/platform=macOS' \
		-archivePath $(ARCHIVE_PATH) \
		$(LOCAL_XCFLAGS) archive | $(LOG_FILTER)

export: archive
	@printf '%s\n' \
		'<?xml version="1.0" encoding="UTF-8"?>' \
		'<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">' \
		'<plist version="1.0"><dict>' \
		'<key>method</key><string>mac-application</string>' \
		'<key>signingStyle</key><string>manual</string>' \
		'</dict></plist>' > $(BUILD_DIR)/ExportOptions.plist
	rm -rf $(EXPORT_PATH)
	xcodebuild -exportArchive -archivePath $(ARCHIVE_PATH) \
		-exportPath $(EXPORT_PATH) \
		-exportOptionsPlist $(BUILD_DIR)/ExportOptions.plist

dmg: export
	rm -rf $(BUILD_DIR)/dmg-stage
	mkdir -p $(BUILD_DIR)/dmg-stage
	cp -R $(EXPORT_PATH)/Cairn.app $(BUILD_DIR)/dmg-stage/
	ln -s /Applications $(BUILD_DIR)/dmg-stage/Applications
	rm -f $(DMG_PATH)
	hdiutil create -volname "Cairn" -srcfolder $(BUILD_DIR)/dmg-stage \
		-ov -format UDZO $(DMG_PATH)
	@echo "DMG => $(DMG_PATH)"

# Fail early when VERSION could not be offered as an update: version and build
# number in project.yml, release notes, and the feed's public key.
release-check:
	APPCAST_BASE="$(APPCAST_BASE)" scripts/release-check.sh "$(VERSION)"

# Add build/Cairn-$(VERSION).dmg and release-notes/$(VERSION).md to the update
# feed, written to build/appcast/appcast.xml. Signs with SPARKLE_ED_PRIVATE_KEY
# when set (CI), otherwise with the key in the login Keychain.
appcast:
	rm -rf $(APPCAST_DIR)
	mkdir -p $(APPCAST_DIR)
	cp $(DMG_PATH) $(APPCAST_DIR)/
	cp release-notes/$(VERSION).md $(APPCAST_DIR)/Cairn-$(VERSION).md
	if [ -f "$(APPCAST_BASE)" ]; then cp "$(APPCAST_BASE)" $(APPCAST_DIR)/appcast.xml; fi
	@set -o pipefail; if [ -n "$$SPARKLE_ED_PRIVATE_KEY" ]; then \
		printf '%s' "$$SPARKLE_ED_PRIVATE_KEY" | \
			$(SPARKLE_BIN)/generate_appcast --ed-key-file - $(APPCAST_FLAGS); \
	else \
		$(SPARKLE_BIN)/generate_appcast $(APPCAST_FLAGS); \
	fi 2>&1 | tee $(BUILD_DIR)/appcast.log
	@# generate_appcast only warns when the signing key is not the one the app
	@# trusts; installed copies would then reject the update.
	@if grep -q "does not match" $(BUILD_DIR)/appcast.log; then \
		echo "appcast: signing key does not match SUPublicEDKey in the app" >&2; \
		rm -f $(APPCAST_DIR)/appcast.xml; exit 1; \
	fi
	@echo "Feed => $(APPCAST_DIR)/appcast.xml"

# Local-only: kill any running Cairn instance and replace
# /Applications/Cairn.app with the freshly exported build.
install: export
	@echo "Stopping running Cairn instances…"
	-@osascript -e 'tell application "Cairn" to quit' >/dev/null 2>&1 || true
	-@pkill -x Cairn >/dev/null 2>&1 || true
	@for i in 1 2 3 4 5; do \
		pgrep -x Cairn >/dev/null 2>&1 || break; \
		sleep 0.3; \
	done
	-@pkill -9 -x Cairn >/dev/null 2>&1 || true
	@echo "Installing $(EXPORT_PATH)/Cairn.app to /Applications…"
	rm -rf /Applications/Cairn.app
	cp -R $(EXPORT_PATH)/Cairn.app /Applications/Cairn.app
	@xattr -dr com.apple.quarantine /Applications/Cairn.app 2>/dev/null || true
	@echo "Launching Cairn…"
	open -a /Applications/Cairn.app

# Convenience alias.
reinstall: install

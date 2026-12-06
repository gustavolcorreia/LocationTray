APP_NAME = LocationTray
BUNDLE_DIR = $(APP_NAME).app
CONTENTS_DIR = $(BUNDLE_DIR)/Contents
MACOS_DIR = $(CONTENTS_DIR)/MacOS
INSTALL_DIR = /Applications
LSREGISTER = /System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister

SOURCES = Models/NetworkLocation.swift \
          Models/AppSettings.swift \
          Services/NetworkLocationManager.swift \
          Services/UpdateChecker.swift \
          Views/TrayView.swift \
          Views/SettingsWindowController.swift \
          Controllers/TrayController.swift \
          main.swift

.PHONY: all build sign install release clean

all: build sign

build:
	@mkdir -p $(MACOS_DIR)
	@cp Info.plist $(CONTENTS_DIR)/Info.plist
	swiftc -sdk $$(xcrun --show-sdk-path) $(SOURCES) -o $(MACOS_DIR)/$(APP_NAME)

sign:
	codesign --force --deep --sign - $(BUNDLE_DIR)

install: all
	@pkill -x $(APP_NAME) || true
	@rm -rf $(INSTALL_DIR)/$(BUNDLE_DIR)
	@cp -R $(BUNDLE_DIR) $(INSTALL_DIR)/
	@$(LSREGISTER) -f $(INSTALL_DIR)/$(BUNDLE_DIR)
	@open $(INSTALL_DIR)/$(BUNDLE_DIR)

release:
	./release.sh

clean:
	rm -rf $(BUNDLE_DIR) *.dmg dmg_staging

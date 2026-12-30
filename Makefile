SDK ?= $(or $(PLAYDATE_SDK_PATH),$(HOME)/Developer/PlaydateSDK)
BUILD = build
PDX = Pingfield.pdx
VERSION = $(shell sed -n "s/^version=//p" src/pdxinfo)
ZIP = Pingfield-$(VERSION).zip
LUA ?= lua

PDUTIL = "$(SDK)/bin/pdutil"
VOLUME ?= /Volumes/PLAYDATE
# Looked up by the shell each time it is used, since the port comes and goes.
PORT = $$(ls /dev/cu.* | grep usbmodemPD | head -1)

.PHONY: build run device package test clean

build:
	mkdir -p $(BUILD)
	"$(SDK)/bin/pdc" src $(BUILD)/$(PDX)

run: build
	open -a "$(SDK)/bin/Playdate Simulator.app" $(BUILD)/$(PDX)

# Build, copy to a USB-connected (unlocked) Playdate, and launch.
# Copies over any earlier build; files since dropped from src stay behind.
device: build
	@port="$(PORT)"; \
	if [ -z "$$port" ]; then echo "No Playdate found. Plug it in and unlock it."; exit 1; fi; \
	echo "Mounting data disk..."; $(PDUTIL) "$$port" datadisk
	@n=0; until [ -d "$(VOLUME)/Games" ]; do n=$$((n+1)); \
	if [ $$n -gt 30 ]; then echo "Timed out waiting for $(VOLUME)"; exit 1; fi; sleep 1; done
	cp -RX $(BUILD)/$(PDX) "$(VOLUME)/Games/"
	diskutil eject "$(VOLUME)"
	@echo "Waiting for the Playdate to come back..."; \
	n=0; until [ -n "$(PORT)" ]; do n=$$((n+1)); \
	if [ $$n -gt 60 ]; then echo "Installed, but the Playdate did not reconnect. Launch it by hand."; exit 1; fi; sleep 1; done; \
	sleep 2; $(PDUTIL) "$(PORT)" run "/Games/$(PDX)"

# Zips a fresh build, with nothing left over from earlier ones, for release.
package:
	rm -rf $(BUILD)/$(PDX) $(BUILD)/$(ZIP)
	mkdir -p $(BUILD)
	"$(SDK)/bin/pdc" src $(BUILD)/$(PDX)
	cd $(BUILD) && zip -rqX $(ZIP) $(PDX)
	@echo "Made $(BUILD)/$(ZIP)"

test:
	$(LUA) tests/test_board.lua

clean:
	rm -rf $(BUILD)/$(PDX)

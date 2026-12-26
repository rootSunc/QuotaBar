.PHONY: build test dmg install images demos icon clean

build:   ## Build macos/dist/QuotaKite.app for this Mac
	scripts/build.sh

test:    ## Run the tests
	swift test

dmg:     ## Build the universal installer, macos/dist/QuotaKite.dmg
	scripts/build.sh dmg

install: build ## Build, then copy to /Applications (quit QuotaKite first)
	ditto dist/QuotaKite.app /Applications/QuotaKite.app

images: icon  ## Regenerate static README images and social previews
	scripts/images.sh

demos: icon  ## Also render the animated README banners and MP4s (requires FFmpeg)
	scripts/images.sh --demos

icon:    ## Regenerate the macOS, Windows and README icons together
	swift scripts/icon.swift Resources/AppIcon.icns ../windows/src/QuotaKite/QuotaKite.ico ../docs/images/icon.png

clean:   ## Remove build output
	rm -rf .build dist

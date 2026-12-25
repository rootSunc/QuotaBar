.PHONY: build test dmg install images icon clean

build:   ## Build macos/dist/QuotaKite.app for this Mac
	scripts/build.sh

test:    ## Run the tests
	swift test

dmg:     ## Build the universal installer, macos/dist/QuotaKite.dmg
	scripts/build.sh dmg

install: build ## Build, then copy to /Applications (quit QuotaKite first)
	ditto dist/QuotaKite.app /Applications/QuotaKite.app

images:  ## Regenerate the README images from sample data
	scripts/images.sh

icon:    ## Regenerate the app icon
	swift scripts/icon.swift Resources/AppIcon.icns
	sips -s format png -Z 256 Resources/AppIcon.icns --out ../docs/images/icon.png

clean:   ## Remove build output
	rm -rf .build dist

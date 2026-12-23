.PHONY: build dmg run test release clean

build:
	./scripts/build.sh

dmg: build
	./scripts/package_dmg.sh

run: build
	open dist/Milestones.app

test:
	./scripts/test.sh

release:
	./scripts/release.sh $(VERSION)

clean:
	rm -rf dist Milestones/Resources/AppIcon.iconset

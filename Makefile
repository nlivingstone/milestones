.PHONY: build dmg run test clean

build:
	./scripts/build.sh

dmg: build
	./scripts/package_dmg.sh

run: build
	open dist/Milestones.app

test:
	./scripts/test.sh

clean:
	rm -rf dist Milestones/Resources/AppIcon.iconset

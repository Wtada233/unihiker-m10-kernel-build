IMAGE ?= unihiker-kbuild:bookworm

.PHONY: all image fetch build clean

all: build

image:
	docker build -t $(IMAGE) .

fetch:
	./scripts/fetch-sources.sh

build:
	IMAGE=$(IMAGE) ./build.sh

clean:
	rm -rf .work out

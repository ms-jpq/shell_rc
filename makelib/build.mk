.PHONY: build

ifeq (x86_64-nt, $(HOSTTYPE)-$(OS))
build: ./docker/nt.Dockerfile
	docker build --tag 'shell' --file '$<' -- .
else
build: ./docker/ubuntu.Dockerfile
	docker buildx build --progress plain --output=type=cacheonly --file '$<' -- .
endif

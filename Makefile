IMAGE  := springboot-hardened-image
TAG    := latest
FULL   := $(IMAGE):$(TAG)

.PHONY: build run scan test clean

build:
	DOCKER_BUILDKIT=1 docker build --tag $(FULL) .

run: build
	docker compose up

scan: build
	trivy image --config trivy.yaml $(FULL)

test:
	mvn test

clean:
	docker compose down --rmi local
	mvn clean

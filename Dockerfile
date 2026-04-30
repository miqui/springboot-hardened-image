# syntax=docker/dockerfile:1.7
# Spring Boot 4 · distroless JVM · hardened

# ─── Stage 1: dependency resolution (cached layer) ───────────────────────────
FROM maven:3.9-eclipse-temurin-21-alpine AS deps
WORKDIR /build
COPY pom.xml .
RUN --mount=type=cache,target=/root/.m2 \
    mvn dependency:go-offline -q

# ─── Stage 2: compile & package ──────────────────────────────────────────────
FROM deps AS build
COPY src ./src
RUN --mount=type=cache,target=/root/.m2 \
    mvn package -DskipTests -q

# ─── Stage 3: extract Spring Boot layers ─────────────────────────────────────
FROM eclipse-temurin:21-jre-alpine AS extract
WORKDIR /app
COPY --from=build /build/target/*.jar app.jar
RUN java -Djarmode=layertools -jar app.jar extract

# ─── Stage 4: final hardened image ───────────────────────────────────────────
FROM gcr.io/distroless/java21-debian13:nonroot

WORKDIR /app

# Copy layers in dependency-first order to maximise cache reuse
COPY --from=extract --chown=65532:65532 /app/dependencies/          ./
COPY --from=extract --chown=65532:65532 /app/spring-boot-loader/    ./
COPY --from=extract --chown=65532:65532 /app/snapshot-dependencies/ ./
COPY --from=extract --chown=65532:65532 /app/application/           ./

# distroless:nonroot already sets USER 65532 (nonroot) — no override needed.
# No shell, no package manager, no root: attack surface is minimal by design.

EXPOSE 8080

# JVM flags:
#   UseContainerSupport  — honour cgroup CPU/memory limits
#   MaxRAMPercentage=75  — cap heap at 75 % of container memory
#   security.manager=disallow — block dynamic SecurityManager installs (JDK 17+)
#   ExitOnOutOfMemoryError — fail fast instead of thrashing
ENTRYPOINT [
  "java",
  "-XX:+UseContainerSupport",
  "-XX:MaxRAMPercentage=75.0",
  "-XX:+ExitOnOutOfMemoryError",
  "-Djava.security.manager=disallow",
  "-Djava.security.egd=file:/dev/./urandom",
  "-Dfile.encoding=UTF-8",
  "-Dspring.profiles.active=prod",
  "org.springframework.boot.loader.launch.JarLauncher"
]

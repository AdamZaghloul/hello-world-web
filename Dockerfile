# hello-world-web for a Raspberry Pi (linux/arm64), built from an x86 PC:
#
#   docker buildx build --platform linux/arm64 -t adamzaghloul/hello-world-web --push .
#
# On the Pi:
#
#   docker pull adamzaghloul/hello-world-web
#   docker run -d -p 8080:8080 --restart unless-stopped \
#     --name hello-world-web adamzaghloul/hello-world-web
#
# PORT defaults to 8080 inside the container; override with -e PORT=... (and
# change the -p mapping to match). The .env file is never copied into the
# image (see .dockerignore).
#
# The build stage runs on the PC's own architecture and cross-compiles (pure
# Go, no cgo), so there is no separate `go build` step and no emulation.

# ---------- build ----------
FROM --platform=$BUILDPLATFORM golang:1.23-bookworm AS build
ARG TARGETOS TARGETARCH TARGETVARIANT
WORKDIR /src

# Download modules first so they're cached between code changes.
COPY go.mod go.sum ./
RUN go mod download

COPY . .
# GOARM is only used for 32-bit arm (e.g. linux/arm/v7 → TARGETVARIANT=v7).
RUN CGO_ENABLED=0 GOOS=$TARGETOS GOARCH=$TARGETARCH GOARM=${TARGETVARIANT#v} \
    go build -trimpath -ldflags="-s -w" -o /out/hello-world-web .

# ---------- runtime ----------
FROM debian:stable-slim

# static/ is embedded in the binary, so this is all the image needs.
COPY --from=build /out/hello-world-web /app/hello-world-web

ENV PORT=8080
USER 10001:10001
EXPOSE 8080

# Exec form so `docker stop` signals the app directly.
CMD ["/app/hello-world-web"]

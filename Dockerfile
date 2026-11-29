FROM --platform=$BUILDPLATFORM docker.io/library/golang:1.26.11-alpine3.24 AS build

ARG SING_BOX_VERSION=v1.14.6
ARG TARGETPLATFORM

RUN apk add --no-cache ca-certificates git

WORKDIR /src

COPY reality-client-version.patch /tmp/reality-client-version.patch

RUN git clone --depth 1 --branch "${SING_BOX_VERSION}" https://github.com/SagerNet/sing-box.git . \
    && git apply /tmp/reality-client-version.patch

RUN test "${TARGETPLATFORM}" = "linux/arm/v5" \
    && CGO_ENABLED=0 GOOS=linux GOARCH=arm GOARM=5 go build \
        -trimpath \
        -tags "$(cat release/DEFAULT_BUILD_TAGS_OTHERS)" \
        -ldflags "-X github.com/sagernet/sing-box/constant.Version=${SING_BOX_VERSION#v} $(cat release/LDFLAGS) -s -w -buildid=" \
        -o /out/sing-box \
        ./cmd/sing-box

FROM scratch

COPY --from=build /out/sing-box /sing-box
COPY --from=build /etc/ssl/certs/ca-certificates.crt /etc/ssl/certs/ca-certificates.crt

WORKDIR /etc/sing-box
ENTRYPOINT ["/sing-box"]
CMD ["run", "-c", "/etc/sing-box/config.json"]

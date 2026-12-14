#!/bin/bash

set -e
echo "building for $RID variant=${VARIANT:-default}"

source ./libssh2.env

# Map RID to Docker platform for native builds (no cross-compilation).
if [[ $RID =~ arm64 ]]; then
    platform="linux/arm64"
elif [[ $RID =~ arm ]]; then
    platform="linux/arm/v7"
elif [[ $RID =~ ppc64le ]]; then
    platform="linux/ppc64le"
else
    platform="linux/amd64"
fi

# Choose the Dockerfile based on RID and variant.
if [[ $RID == linux-musl* ]]; then
    dockerfile="docker/musl"
elif [[ "$VARIANT" == "openssl1.1" ]]; then
    # Built on bullseye against OpenSSL 1.1.
    dockerfile="docker/openssl1.1"
else
    # Default: built on bookworm against OpenSSL 3.
    dockerfile="docker/linux"
fi

docker buildx build --platform "$platform" --load -t "$RID" -f "$dockerfile" --build-arg LIBSSH2_VERSION="$LIBSSH2_VERSION" --build-arg LIBSSH2_SHA256="$LIBSSH2_SHA256" .
docker run --platform "$platform" -t -e RID=$RID -e OPENSSL_VARIANT="$VARIANT" --name="$RID" "$RID"
docker cp "$RID":/nativebinaries/nuget.package/runtimes nuget.package
docker rm "$RID"

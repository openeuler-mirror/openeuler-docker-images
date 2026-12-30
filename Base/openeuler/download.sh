#!/bin/bash

set -ex

archs="x86_64 aarch64 loongarch64"
input_version=$1
versions=${input_version:-"20.03-lts 20.03-lts-sp1 20.03-lts-sp2 20.03-lts-sp3 20.03-lts-sp4 20.09 21.03 21.09 22.03-lts 22.03-lts-sp1 22.03-lts-sp2 22.03-lts-sp3 22.03-lts-sp4 22.09 23.03 23.09 24.03-lts 24.03-lts-sp1 24.03-lts-sp2 24.03-lts-sp3 24.03-lts-sp4 24.03-lts-sp5 24.09 25.03 25.09 26.09"}

for ARCH in $archs; do
    case "$ARCH" in
        "aarch64")
            DOCKER_ARCH=arm64
            ;;
        "x86_64")
            DOCKER_ARCH=amd64
            ;;
        "loongarch64")
            DOCKER_ARCH=loong64
            ;;
        *)
            echo "Unknown arch: $ARCH"
            exit 1
            ;;
    esac
    for VERSION in $versions; do
        mkdir -p $VERSION
        # "Loongarch64 is supported in 22.03-lts and 24.03-lts"
        if [ "$ARCH" == "loongarch64" ]; then
            if [[ ! "$VERSION" =~ ^(22\.03|24\.03)-lts$ ]]; then
                continue
            fi
        fi
        # Download
        cd $VERSION
        URL_VERSION=`echo $VERSION | tr 'a-z' 'A-Z'`
        if [ ! -f "openEuler-docker.$ARCH.tar.xz" ]; then
            wget https://repo.openeuler.org/openEuler-$URL_VERSION/docker_img/$ARCH/openEuler-docker.$ARCH.tar.xz
        fi
        # Re-download and validate sha256sum everytime
        rm -f openEuler-docker.$ARCH.tar.xz.sha256sum
        wget https://repo.openeuler.org/openEuler-$URL_VERSION/docker_img/$ARCH/openEuler-docker.$ARCH.tar.xz.sha256sum
        shasum -c openEuler-docker.$ARCH.tar.xz.sha256sum
        # Extract rootfs
        if [ ! -f "openEuler-docker-rootfs.$DOCKER_ARCH.tar.xz" ]; then
            tar -xf openEuler-docker.$ARCH.tar.xz --wildcards "*.tar" --exclude "layer.tar"
            mapfile -t rootfs_list < <(find . -maxdepth 1 -type f -name "*.tar" ! -name "openEuler*" -printf "%f\n")
            if [ "${#rootfs_list[@]}" -ne 1 ]; then
                echo "Expected one rootfs tar, found ${#rootfs_list[@]}"
                exit 1
            fi
            mv "${rootfs_list[0]}" "openEuler-docker-rootfs.$DOCKER_ARCH.tar"
            xz -z openEuler-docker-rootfs.$DOCKER_ARCH.tar
        fi
        cp -f ../Dockerfile ./
        cd ..
    done
done

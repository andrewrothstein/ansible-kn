#!/usr/bin/env bash
set -euo pipefail
readonly MIRROR=https://github.com/knative/client/releases/download

# https://github.com/knative/client/releases/download/knative-v1.4.1/checksums.txt
# https://github.com/knative/client/releases/download/knative-v1.4.1/kn-linux-amd64

DIR=$(mktemp -d)
readonly DIR
trap 'rm -rf "$DIR"' EXIT

fetch()
{
    curl -fsSL --proto '=https' --tlsv1.2 -o "$2" "$1"
}

dl()
{
    local lchecksum=$1
    local ver=$2
    local os=$3
    local arch=$4
    local dotexe=${5:-""}
    local platform="${os}-${arch}"
    local file="kn-${platform}${dotexe}"
    local url="${MIRROR}/knative-v${ver}/${file}"
    local sum
    # exact filename match: "<hash>  <file>"
    sum=$(awk -v f="$file" '$2 == f || $2 == "*" f {print $1}' "$lchecksum")
    if ! printf '%s' "$sum" | grep -Eqx '[0-9a-f]{64}'; then
        echo "ERROR: no valid sha256 for ${file} in ${lchecksum##*/} (got '${sum}')" >&2
        exit 1
    fi
    printf "    # %s\n" "$url"
    printf "    %s: sha256:%s\n" "$platform" "$sum"
}

dl_ver () {
    local ver=$1
    local checksum_url="${MIRROR}/knative-v${ver}/checksums.txt"
    local lchecksum="${DIR}/knative-v${ver}-checksums.txt"
    fetch "$checksum_url" "$lchecksum"

    printf "  # %s\n" "$checksum_url"
    printf "  '%s':\n" "$ver"
    dl "$lchecksum" "$ver" darwin amd64
    dl "$lchecksum" "$ver" darwin arm64
    dl "$lchecksum" "$ver" linux amd64
    dl "$lchecksum" "$ver" linux arm64
    dl "$lchecksum" "$ver" linux ppc64le
    dl "$lchecksum" "$ver" linux s390x
    dl "$lchecksum" "$ver" windows amd64 .exe
}

for v in "${@:-1.24.1}"; do
    dl_ver "$v"
done

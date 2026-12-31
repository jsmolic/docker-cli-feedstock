#!/usr/bin/env bash

set -o xtrace -o nounset -o pipefail -o errexit

rm -rf vendor
go mod init github.com/docker/cli
go get google.golang.org/genproto@latest
go mod tidy -e
go mod vendor -e
sed -i 's/archive.Gzip/compression.Gzip/' cli/command/image/build/context.go

# go-activation >=1.27.4 no longer sets -buildmode=pie on linux-ppc64le because
# golang.org/x/sys v0.49.0 crashed there (https://github.com/golang/go/issues/82324).
# The resulting fixed-address executable cannot be mapped by qemu in CI. x/sys
# >=v0.50.0 (resolved by `go mod tidy` above) has the fix, so build a PIE again.
if [[ "${target_platform}" == "linux-ppc64le" ]]; then
  export GOFLAGS="${GOFLAGS:-} -buildmode=pie"
fi

go build -mod=mod -o=${PREFIX}/bin/docker -ldflags="-s -w -X github.com/docker/cli/cli/version.Version=${PKG_VERSION}" ./cmd/docker

mkdir -p ${PREFIX}/etc/bash_completion.d
mkdir -p ${PREFIX}/share/zsh/site-functions
mkdir -p ${PREFIX}/share/fish/vendor_completions.d
install -m 644 contrib/completion/bash/docker ${PREFIX}/etc/bash_completion.d/docker
install -m 644 contrib/completion/fish/docker.fish ${PREFIX}/share/fish/vendor_completions.d/docker.fish
install -m 644 contrib/completion/zsh/_docker ${PREFIX}/share/zsh/site-functions/_docker

mkdir -p ${PREFIX}/share/man/man1
mkdir -p ${PREFIX}/share/man/man5
mkdir -p ${PREFIX}/share/man/man8
go-md2man -in=man/docker.1.md -out=${PREFIX}/share/man/man1/docker.1
go-md2man -in=man/docker-build.1.md -out=${PREFIX}/share/man/man1/docker-build.1
go-md2man -in=man/docker-run.1.md -out=${PREFIX}/share/man/man1/docker-run.1
go-md2man -in=man/Dockerfile.5.md -out=${PREFIX}/share/man/man5/Dockerfile.1
go-md2man -in=man/docker-config-json.5.md -out=${PREFIX}/share/man/man5/docker-config-json.5

go mod vendor -e
go-licenses save ./cmd/docker --save_path=license-files

#!/usr/bin/env bash
# usage: gen.sh <profile> <root...>  profile: yocto | cargo
set -euo pipefail
profile="$1"; shift
rand() { head -c "$2" /dev/urandom > "$1"; }
text() { { yes "$(base64 -w0 < <(head -c 4096 /dev/urandom))" | head -c "$2" > "$1"; } || true; }
case "$profile" in
yocto)
  dl="$1"; ss="$2"; ps="$3"
  mkdir -p "$dl" "$ss" "$ps"
  # downloads: 400 source tarballs 1-20MiB, incompressible
  for i in $(seq 1 400); do rand "$dl/src-$i.tar.xz" $(( (RANDOM % 20 + 1) * 1048576 )); done
  # sstate-cache: 256 shard dirs, ~10000 files of 4-512KiB (already compressed tarballs)
  for d in $(seq -w 0 255); do mkdir -p "$ss/$d"; for i in $(seq 1 40); do rand "$ss/$d/sstate-$i.tar.zst" $(( (RANDOM % 128 + 4) * 1024 )); done; done
  # a few big sstate objects
  for i in $(seq 1 20); do rand "$ss/big-$i.tar.zst" $(( (RANDOM % 100 + 50) * 1048576 )); done
  # persistent: small text/db files
  for i in $(seq 1 2000); do text "$ps/p-$i.json" $(( (RANDOM % 64 + 1) * 1024 )); done
  ;;
cargo)
  t="$1"; mkdir -p "$t/debug/deps" "$t/debug/incremental" "$t/debug/build" "$t/release/deps"
  # rlib/rmeta: mixed 100KiB-60MiB, half compressible
  for i in $(seq 1 700); do
    f="$t/debug/deps/libcrate$i-$RANDOM.rlib"; s=$(( (RANDOM % 600 + 1) * 102400 ))
    if (( i % 2 )); then rand "$f" "$s"; else text "$f" "$s"; fi
    text "$t/debug/deps/libcrate$i.rmeta" $(( (RANDOM % 200 + 10) * 1024 ))
    text "$t/debug/deps/crate$i.d" 2048
  done
  # incremental: many small files
  for d in $(seq 1 120); do mkdir -p "$t/debug/incremental/c$d"; for i in $(seq 1 60); do text "$t/debug/incremental/c$d/s-$i.bin" $(( (RANDOM % 256 + 4) * 1024 )); done; done
  # build script outputs
  for i in $(seq 1 300); do mkdir -p "$t/debug/build/b$i"; text "$t/debug/build/b$i/output" 8192; rand "$t/debug/build/b$i/out.bin" 262144; done
  # big binaries
  for i in 1 2 3 4; do text "$t/release/deps/deno-$i" $(( 400 * 1048576 )); done
  ;;
esac
du -sh "$@"; find "$@" -type f | wc -l

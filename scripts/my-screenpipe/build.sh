#!/bin/bash
# Build this fork's CLI and MCP server and install them side by side with the
# npm version. Does not start, stop, or reconfigure anything.
#
#   scripts/my-screenpipe/build.sh             build and install
#   scripts/my-screenpipe/build.sh --install   install the existing build only
#
# GPU audio transcription (metal, parakeet-mlx, rfdetr-mlx) is left out: it
# needs Apple's Metal toolchain, which the Command Line Tools do not include.
set -euo pipefail

repo="$(cd "$(dirname "$0")/../.." && pwd)"
prefix="${MY_SCREENPIPE_PREFIX:-$HOME/.local/opt/my-screenpipe}"
export PATH="/opt/homebrew/opt/rustup/bin:/opt/homebrew/bin:$PATH"
export RUSTUP_TOOLCHAIN=1.94.0
# Same i8mm workaround as .github/workflows/release-cli.yml.
export CFLAGS="-mcpu=apple-m1 -U__ARM_FEATURE_MATMUL_INT8"
export CXXFLAGS="$CFLAGS"

if [[ "${1:-}" != "--install" ]]; then
  (cd "$repo" && nice -n 10 cargo build --release --locked \
    -p screenpipe-engine --bin screenpipe --features redact-onnx-coreml)
  (cd "$repo/packages/screenpipe-mcp" \
    && bun install --frozen-lockfile --ignore-scripts && bun run build)
fi

mkdir -p "$prefix/bin" "$prefix/mcp"
# Rename into place: overwriting a running, signed binary makes macOS kill it.
install -m 755 "$repo/target/release/screenpipe" "$prefix/bin/.screenpipe.new"
mv -f "$prefix/bin/.screenpipe.new" "$prefix/bin/screenpipe"
for f in cli.js index.js http-server.js; do
  install -m 644 "$repo/packages/screenpipe-mcp/dist/$f" "$prefix/mcp/$f"
done
echo "installed $("$prefix/bin/screenpipe" --version) in $prefix"

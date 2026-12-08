#!/usr/bin/env bash
# 在 WSL/Linux 上交叉编译 naibao（.NET 8 SDK + NSIS）。
# 用法：bash build.sh
set -euo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)"
DOTNET="${DOTNET:-$DIR/.dotnet/dotnet}"

if [ ! -x "$DOTNET" ]; then
    echo "未找到 .NET SDK：$DOTNET"
    echo "可执行以下命令安装到本目录："
    echo "  curl -fsSL https://dot.net/v1/dotnet-install.sh | bash /dev/stdin --channel 8.0 --install-dir \"$DIR/.dotnet\""
    exit 1
fi

export DOTNET_ROOT="$(dirname "$DOTNET")"
export PATH="$DOTNET_ROOT:$PATH"
export DOTNET_CLI_HOME="$DIR/.dotnet-cli-home"
mkdir -p "$DOTNET_CLI_HOME"

VERSION="$(python3 -c 'import sys, xml.etree.ElementTree as ET; print(ET.parse(sys.argv[1]).findtext("./PropertyGroup/Version", "").strip())' "$DIR/naibao.csproj")"
if [ -z "$VERSION" ]; then
    echo "无法从 naibao.csproj 读取 <Version>"
    exit 1
fi

echo "==> 发布 win-x64 自包含单文件 (v$VERSION)..."
"$DOTNET" publish "$DIR/naibao.csproj" -c Release -r win-x64 \
    --self-contained true \
    -p:PublishSingleFile=true \
    -p:IncludeNativeLibrariesForSelfExtract=true \
    -o "$DIR/publish/win-x64"

echo "==> 复制内置动作 GIF 到发布目录..."
mkdir -p "$DIR/publish/win-x64/gifs"
cp "$DIR/assets/gifs/"*.GIF "$DIR/publish/win-x64/gifs/"

echo "==> 生成 NSIS 安装包..."
MAKENSIS="$DIR/.tools/nsis/root/usr/bin/makensis"
if [ -x "$MAKENSIS" ]; then
    export NSISDIR="$DIR/.tools/nsis/root/usr/share/nsis"
    (cd "$DIR/installer" && "$MAKENSIS" "-DAPP_VERSION=$VERSION" naibao.nsi)
else
    echo "未找到 makensis，跳过安装包生成（可单独运行 installer/naibao.nsi）。"
fi

echo "==> 打包绿色版压缩包..."
python3 - "$DIR" "$VERSION" <<'PY'
import sys, zipfile, os
base = os.path.join(sys.argv[1], "publish", "win-x64")
version = sys.argv[2]
out = os.path.join(sys.argv[1], "publish", f"naibao-portable-{version}.zip")
with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
    for root, dirs, files in os.walk(base):
        for name in sorted(files):
            full = os.path.join(root, name)
            rel = os.path.relpath(full, base)
            z.write(full, f"naibao/{rel}")
PY

echo "==> 完成："
ls -lh "$DIR/publish/win-x64/naibao.exe" "$DIR/publish"/naibao-setup-*.exe "$DIR/publish"/naibao-portable-*.zip 2>/dev/null || true

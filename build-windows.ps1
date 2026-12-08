# 在 Windows 10 上构建 naibao。
# 需要安装 .NET 8 SDK：https://dotnet.microsoft.com/download/dotnet/8.0
$ErrorActionPreference = "Stop"

[xml]$csproj = Get-Content -Path .\naibao.csproj -Encoding UTF8
$version = ($csproj.Project.PropertyGroup.Version | Where-Object { $_ } | Select-Object -First 1).Trim()
if (-not $version) {
    throw "无法从 naibao.csproj 读取 <Version>"
}

Write-Host "==> 发布 win-x64 自包含单文件 (v$version)..."
dotnet publish .\naibao.csproj -c Release -r win-x64 `
    --self-contained true `
    -p:PublishSingleFile=true `
    -p:IncludeNativeLibrariesForSelfExtract=true `
    -o .\publish\win-x64

Write-Host "==> 复制内置动作 GIF 到发布目录..."
New-Item -ItemType Directory -Force -Path .\publish\win-x64\gifs | Out-Null
Copy-Item .\assets\gifs\*.GIF .\publish\win-x64\gifs\ -Force

Write-Host "==> 打包绿色版压缩包..."
$portableZip = ".\publish\naibao-portable-$version.zip"
Compress-Archive -Path .\publish\win-x64\* -DestinationPath $portableZip -Force

Write-Host "==> 产物：.\publish\win-x64\naibao.exe"
Write-Host "==> 产物：$portableZip"
Write-Host "==> 如需安装包：安装 NSIS 后运行  makensis .\installer\naibao.nsi"

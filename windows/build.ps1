# Builds the Windows version with the compiler that is part of Windows.
#   build.bat              build and run
#   build.ps1 -NoRun       only build
#   build.ps1 -Check       build the check program instead (see tests/Check.cs)
param([switch]$NoRun, [switch]$Check)
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot

$name = 'Today-HangulClock-11'
$version = $env:VERSION
if (-not $version) {
    $project = Get-Content "..\$name.xcodeproj\project.pbxproj" -Raw
    $version = [regex]::Match($project, 'MARKETING_VERSION = ([\d.]+);').Groups[1].Value
}
$date = [DateTime]::UtcNow.AddHours(9).ToString('yyyy-MM-dd HH:mm')
$commit = ''
if (Get-Command git -ErrorAction SilentlyContinue) {
    $commit = git rev-parse --short HEAD
    if ($commit) { $date += " ($commit)" }
}

New-Item -ItemType Directory -Force build | Out-Null
@"
using System.Reflection;
[assembly: AssemblyVersion("$version.0")]
namespace HangulClock
{
    static class BuildInfo
    {
        public const string Version = "$version";
        public const string Date = "$date";
    }
}
"@ | Set-Content -Encoding UTF8 build\BuildInfo.cs

$compiler = "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
if (-not (Test-Path $compiler)) {
    $compiler = "$env:WINDIR\Microsoft.NET\Framework\v4.0.30319\csc.exe"
}
$options = @(
    '/nologo', '/optimize+', '/warn:4', '/warnaserror+', '/utf8output',
    '/win32icon:src\app.ico', '/win32manifest:src\app.manifest',
    '/resource:src\app.ico,app.ico'
)
if ($Check) {
    $output = 'build\check.exe'
    & $compiler $options '/target:exe' '/main:HangulClock.Check' "/out:$output" `
        'src\*.cs' 'tests\Check.cs' 'build\BuildInfo.cs'
} else {
    $output = "build\$name.exe"
    # it can't be replaced while it is running
    Get-Process $name -ErrorAction SilentlyContinue | Stop-Process -Force
    Start-Sleep -Milliseconds 500
    & $compiler $options '/target:winexe' "/out:$output" 'src\*.cs' 'build\BuildInfo.cs'
}
if ($LASTEXITCODE -ne 0) { throw '빌드 실패' }
Write-Host "빌드 성공: $(Resolve-Path $output) ($version, $((Get-Item $output).Length) bytes)"
if (-not $NoRun -and -not $Check) { Start-Process $output }

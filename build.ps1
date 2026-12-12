param([switch]$SkipLiveChecks)
$ErrorActionPreference = 'Stop'
$env:DOTNET_CLI_TELEMETRY_OPTOUT = '1'
Push-Location $PSScriptRoot
function Invoke-DotnetChecked {
    & dotnet @args
    if ($LASTEXITCODE -ne 0) { throw "dotnet failed with exit code $LASTEXITCODE" }
}
try {
    Invoke-DotnetChecked build Tests/Checks.csproj -c Release
    if ($SkipLiveChecks) {
        Invoke-DotnetChecked run --project Tests -c Release --no-build -- --pure
    } else {
        Invoke-DotnetChecked run --project Tests -c Release --no-build
        Invoke-DotnetChecked run --project Tests -c Release --no-build -- --workflow
    }
    Invoke-DotnetChecked run --project Tests -c Release --no-build -- --layout
    Invoke-DotnetChecked publish App/WhereDidItGo.csproj -c Release --no-restore -o out/portable '-p:DebugType=None' '-p:DebugSymbols=false'
    $output = Join-Path $PSScriptRoot 'out/portable'
    $notices = Join-Path $output 'notices'
    [void][IO.Directory]::CreateDirectory($notices)
    $deps = Get-Content -Raw -LiteralPath 'App/obj/project.assets.json' | ConvertFrom-Json
    $packages = $deps.packageFolders.PSObject.Properties.Name
    foreach ($dep in $deps.project.frameworks.PSObject.Properties.Value.downloadDependencies) {
        if ($dep.name -notin @('Microsoft.NETCore.App.Runtime.win-x64','Microsoft.WindowsDesktop.App.Runtime.win-x64')) { continue }
        $version = ($dep.version.Trim('[',']') -split ',')[0]
        $relative = Join-Path $dep.name $version
        $dir = $packages | ForEach-Object { Join-Path $_ $relative } | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
        Get-ChildItem -LiteralPath $dir -File | Where-Object { $_.Name -match '^(LICENSE|THIRD-PARTY-NOTICES)' } | ForEach-Object {
            Copy-Item -LiteralPath $_.FullName -Destination (Join-Path $notices ($dep.name + '-' + $_.Name))
        }
    }
    if ((Get-ChildItem -LiteralPath $notices -File).Count -lt 3) { throw 'Runtime license files not found.' }
    Copy-Item -LiteralPath 'README.md' -Destination $output
    Compress-Archive -Path 'out/portable/*' -DestinationPath 'out/WhereDidItGo-win-x64.zip' -Force
    $source = @('App/*.cs','App/*.xaml','App/*.csproj','App/*.manifest','App/*.ico','App/Core/*.cs',
        'Tests/*.cs','Tests/*.csproj','*.props','*.ps1','README.md','.gitignore')
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $zipPath = Join-Path $PSScriptRoot 'out/WhereDidItGo-source.zip'
    $file = [IO.File]::Create($zipPath)
    try {
        $zip = [IO.Compression.ZipArchive]::new($file,[IO.Compression.ZipArchiveMode]::Create)
        try {
            Get-ChildItem -Path $source -File -Force | ForEach-Object {
                $path = $_.FullName.Substring($PSScriptRoot.Length + 1).Replace('\','/')
                [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip,$_.FullName,$path)
            }
        } finally { $zip.Dispose() }
    } finally { $file.Dispose() }
    Get-FileHash -LiteralPath 'out/portable/WhereDidItGo.exe','out/WhereDidItGo-win-x64.zip','out/WhereDidItGo-source.zip' |
        Format-Table Hash,Path -AutoSize
} finally { Pop-Location }


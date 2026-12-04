$ErrorActionPreference='Stop'
$Root=$PSScriptRoot
$Project=Join-Path $Root '..'
$Project=(Resolve-Path $Project).Path
$Out=Join-Path $Project 'out'
$Tools=Join-Path $Project 'tools'
$Source=Join-Path $Project '_OrbisPkgTool-v1.0.0'
$DotnetDir=Join-Path $Project '_dotnet10'
New-Item -ItemType Directory -Force -Path $Out,$Tools | Out-Null
python -m pip install --disable-pip-version-check pillow
python (Join-Path $Root 'generate_assets.py')
$dotnet=(Get-Command dotnet -ErrorAction SilentlyContinue | Select-Object -First 1 -ExpandProperty Source)
if (!$dotnet -or ((& $dotnet --list-sdks | Out-String) -notmatch '10\.0\.')) {
  Invoke-WebRequest 'https://dot.net/v1/dotnet-install.ps1' -OutFile (Join-Path $Project 'dotnet-install.ps1')
  & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $Project 'dotnet-install.ps1') -Channel 10.0 -InstallDir $DotnetDir
  $dotnet=Join-Path $DotnetDir 'dotnet.exe'
}
if (!(Test-Path $Source)) {
  $zip=Join-Path $Project 'orbis-source.zip'
  Invoke-WebRequest 'https://github.com/pearlxcore/OrbisPkgTool/archive/refs/tags/v1.0.0.zip' -OutFile $zip
  Expand-Archive $zip -DestinationPath $Project -Force
  Move-Item (Join-Path $Project 'OrbisPkgTool-1.0.0') $Source
}
$builder=Join-Path $Source 'OrbisPkgTool/Pkg/PkgBuilder.cs'
$code=[IO.File]::ReadAllText($builder)
$old='sfo.SetString("CATEGORY", project.VolumeType == VolumeType.PkgPs4Patch ? "gp" : "gd", 0x4);'
$new=@'
        string category = project.VolumeType switch
        {
            VolumeType.PkgPs4Patch => "gp",
            VolumeType.PkgPs4Theme => "ac",
            _ => "gd"
        };
        sfo.SetString("CATEGORY", category, 0x4);
        if (project.VolumeType == VolumeType.PkgPs4Theme)
            sfo.SetInt("IRO_TAG", 2);
'@
if ($code.Contains($old)) { $code=$code.Replace($old,$new.TrimEnd()); [IO.File]::WriteAllText($builder,$code,[Text.UTF8Encoding]::new($false)) }
elseif ($code -notmatch 'IRO_TAG') { throw 'Cannot safely apply PS4 theme SFO patch.' }
$cli=Join-Path $Tools 'OrbisPkgTool'
& $dotnet publish (Join-Path $Source 'OrbisPkgTool/OrbisPkgTool.csproj') -c Release -r win-x64 --self-contained true -o $cli
if ($LASTEXITCODE -ne 0) { throw 'OrbisPkgTool compilation failed.' }
$exe=Join-Path $cli 'OrbisPkgTool.exe'
& $exe build (Join-Path $Project 'Christmas_Dream_PS4.gp4') (Join-Path $Project 'package') --out (Join-Path $Out 'Christmas_Dream_PS4.pkg') --validate
if ($LASTEXITCODE -ne 0) { throw 'PKG build/validation failed.' }
if ((Get-Item (Join-Path $Out 'Christmas_Dream_PS4.pkg')).Length -lt 1MB) { throw 'PKG unexpectedly small.' }
Write-Host 'PKG built and validated on the runner.'

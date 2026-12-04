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
$methodMarker='private static List<BuildEntry> BuildAssembleEntries('
$methodAt=$code.IndexOf($methodMarker,[StringComparison]::Ordinal)
if ($methodAt -lt 0) { throw 'Cannot locate BuildAssembleEntries in OrbisPkgTool.' }
$sfoStart=$code.IndexOf('        var sfo = new ParamSfo();',$methodAt,[StringComparison]::Ordinal)
$playgoMarker='        entries.Add(new BuildEntry { Id = PkgEntryIds.PlaygoChunkDat, Name = "playgo-chunk.dat", Data = MakePlayGoChunkDat(1) });'
$playgoAt=$code.IndexOf($playgoMarker,$sfoStart,[StringComparison]::Ordinal)
if ($sfoStart -lt 0 -or $playgoAt -lt 0) { throw 'Cannot safely locate the package SFO generation block.' }
$sfoReplacement=@'
        var sfo = new ParamSfo();
        if (project.VolumeType == VolumeType.PkgPs4Theme)
        {
            // Retail PS4 theme SFO: ATTRIBUTE=0 + CATEGORY=ac + IRO_TAG=2.
            // APP_TYPE, APP_VER and app ATTRIBUTE bits must not be written for themes.
            sfo.SetInt("ATTRIBUTE", 0);
            sfo.SetString("CATEGORY", "ac", 0x4);
            sfo.SetString("CONTENT_ID", project.ContentId, 0x30);
            sfo.SetString("CONTENT_VER", project.Version, 0x8);
            sfo.SetString("FORMAT", "obs", 0x4);
            sfo.SetInt("IRO_TAG", 2);
            sfo.SetString("TITLE", project.Title, 0x80);
            sfo.SetString("TITLE_ID", project.TitleId, 0xC);
            sfo.SetString("VERSION", project.Version, 0x8);
            sfo.SetString("PUBTOOLINFO", $"c_date={DateTime.UtcNow:yyyyMMdd}", 0x200);
        }
        else
        {
            sfo.SetInt("APP_TYPE", 1);
            sfo.SetString("APP_VER", project.AppVersion, 0x8);
            sfo.SetInt("ATTRIBUTE", 0x00800002);
            sfo.SetInt("ATTRIBUTE2", 0);
            sfo.SetString("CATEGORY", project.VolumeType == VolumeType.PkgPs4Patch ? "gp" : "gd", 0x4);
            sfo.SetString("CONTENT_ID", project.ContentId, 0x30);
            sfo.SetInt("DEV_FLAG", 0);
            sfo.SetInt("DOWNLOAD_DATA_SIZE", 0);
            sfo.SetString("FORMAT", "obs", 0x4);
            sfo.SetInt("PARENTAL_LEVEL", 5);
            sfo.SetInt("REMOTE_PLAY_KEY_ASSIGN", 0);
            for (int i = 1; i <= 7; i++) sfo.SetString($"SERVICE_ID_ADDCONT_ADD_{i}", "", 0x14);
            sfo.SetInt("SYSTEM_VER", 0x02700000);
            sfo.SetString("TITLE", project.Title, 0x80);
            sfo.SetString("TITLE_ID", project.TitleId, 0xC);
            for (int i = 1; i <= 4; i++) sfo.SetInt($"USER_DEFINED_PARAM_{i}", 0);
            sfo.SetString("VERSION", project.Version, 0x8);
            long img0Mb = innerPfsSize / (1000 * 1000);
            sfo.SetString("PUBTOOLINFO", $"c_date={DateTime.UtcNow:yyyyMMdd},img0_l0_size={img0Mb},img0_l1_size=0,img0_sc_ksize=512,img0_pc_ksize=832", 0x200);
            sfo.SetInt("PUBTOOLVER", 0x02890000);
        }
        entries.Add(new BuildEntry { Id = PkgEntryIds.ParamSfo, Name = "param.sfo", Data = sfo.Serialize() });
'@ + "
";
$code=$code.Substring(0,$sfoStart)+$sfoReplacement+$code.Substring($playgoAt)
if ($code -notmatch 'sfo.SetInt\("ATTRIBUTE", 0\);' -or $code -notmatch 'sfo.SetInt\("IRO_TAG", 2\);') { throw 'Theme SFO patch verification failed.' }
[IO.File]::WriteAllText($builder,$code,[Text.UTF8Encoding]::new($false))
Write-Host 'Applied a theme-only retail SFO block to the package builder.'
$cli=Join-Path $Tools 'OrbisPkgTool'
& $dotnet publish (Join-Path $Source 'OrbisPkgTool/OrbisPkgTool.csproj') -c Release -r win-x64 --self-contained true -o $cli
if ($LASTEXITCODE -ne 0) { throw 'OrbisPkgTool compilation failed.' }
$exe=Join-Path $cli 'OrbisPkgTool.exe'
$pkgPath=Join-Path $Out 'Christmas_Dream_PS4.pkg'
& $exe build (Join-Path $Project 'Christmas_Dream_PS4.gp4') (Join-Path $Project 'package') --out $pkgPath --validate
if ($LASTEXITCODE -ne 0) { throw 'PKG build/validation failed.' }
if ((Get-Item $pkgPath).Length -lt 1MB) { throw 'PKG unexpectedly small.' }

# Extract and inspect the SFO actually embedded in the final PKG.
$verifyDir=Join-Path $Out 'theme-sfo-check'
if (Test-Path $verifyDir) { Remove-Item $verifyDir -Recurse -Force }
& $exe extract ($pkgPath + ':Sc0/param.sfo') $verifyDir
if ($LASTEXITCODE -ne 0) { throw 'Could not extract embedded Sc0/param.sfo from the PKG.' }
$sfoFile=Get-ChildItem $verifyDir -Recurse -File -Filter 'param.sfo' | Select-Object -First 1
if (!$sfoFile) { throw 'Embedded param.sfo was not found after extraction.' }
$validator=@'
import struct,sys
p=sys.argv[1]
b=open(p,"rb").read()
if len(b)<20: raise SystemExit("SFO is too short")
magic,version,keyoff,dataoff,count=struct.unpack_from("<4sIIII",b,0)
if magic!=b"\x00PSF": raise SystemExit("Embedded file is not a PARAM.SFO")
values={}
for i in range(count):
    ko,fmt,n,maxlen,do=struct.unpack_from("<HHIII",b,20+i*16)
    end=b.find(b"\x00",keyoff+ko)
    key=b[keyoff+ko:end].decode("ascii")
    raw=b[dataoff+do:dataoff+do+n]
    if fmt==0x0404:
        values[key]=struct.unpack_from("<I",raw,0)[0]
    else:
        values[key]=raw.split(b"\x00",1)[0].decode("utf-8","replace")
required={"ATTRIBUTE":0,"CATEGORY":"ac","IRO_TAG":2,"CONTENT_VER":"01.00"}
for k,v in required.items():
    if values.get(k)!=v: raise SystemExit(f"Bad theme SFO: {k}={values.get(k)!r}, expected {v!r}")
for k in ("APP_TYPE","APP_VER"):
    if k in values: raise SystemExit(f"App-only SFO key unexpectedly present: {k}")
print("Embedded theme SFO verified:", {k:values[k] for k in required})
'@
python -c $validator $sfoFile.FullName
if ($LASTEXITCODE -ne 0) { throw 'Embedded theme SFO verification failed.' }
Write-Host 'PKG built, structurally validated, and its embedded theme SFO verified.'

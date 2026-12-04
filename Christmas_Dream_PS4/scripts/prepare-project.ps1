param(
  [string]$ProjectRoot = (Split-Path -Parent $PSScriptRoot)
)
$ErrorActionPreference = 'Stop'
$required = @(
  (Join-Path $ProjectRoot 'design/theme-spec.md'),
  (Join-Path $ProjectRoot 'assets/source/README.md')
)
foreach ($file in $required) {
  if (!(Test-Path $file)) { throw "Missing project input: $file" }
}
Write-Host 'Christmas Dream project structure verified.'
Write-Host 'Package generation is intentionally blocked until valid PS4 theme metadata and artwork are present.'

<#
.SYNOPSIS
	Regenerates HardSpace\Properties\App.ico and the logos in Package\Images from MakeIcon.cs.

.DESCRIPTION
	The icon is drawn rather than authored, so changing it means changing a few numbers in
	MakeIcon.cs and running this. The results are committed as well: nothing in the build depends on
	this script, and a normal build must not need System.Drawing.

	MakeIcon.cs lives outside both project directories on purpose -- a .cs file under HardSpace\
	would be swept into the compilation by the SDK's source glob.

.EXAMPLE
	.\Build-Icon.ps1
#>

[CmdletBinding()]
param(
	[string] $OutputPath,
	[int[]] $Sizes = @(16, 20, 24, 32, 48, 64, 128, 256)
)

$ErrorActionPreference = 'Stop'

# $PSScriptRoot is not populated while parameter defaults are being bound under `powershell -File`,
# so the script's own folder is worked out here, in the body, and the defaults are filled in after.
$root = $PSScriptRoot
if (-not $root) { $root = Split-Path -Parent $MyInvocation.MyCommand.Definition }

if (-not $OutputPath) { $OutputPath = Join-Path (Split-Path -Parent $root) 'HardSpace\Properties\App.ico' }

Add-Type -Path (Join-Path $root 'MakeIcon.cs') -ReferencedAssemblies System.Drawing
Write-Host ([MakeIcon]::Build($OutputPath, $Sizes))

$images = Join-Path (Split-Path -Parent $root) 'Package\Images'

# The unqualified name is the 100% image; the sparse package, which has no resource index, uses only
# that one. The medium tile keeps a margin around the icon, the small logos fill their square.
foreach ($logo in @(
		@{ Name = 'Square150x150Logo'; Size = 150; Fill = 0.66 },
		@{ Name = 'Square44x44Logo'; Size = 44; Fill = 1 },
		@{ Name = 'StoreLogo'; Size = 50; Fill = 1 })) {
	foreach ($scale in 100, 200, 400) {
		$suffix = if ($scale -eq 100) { '' } else { ".scale-$scale" }
		$canvas = [int]($logo.Size * $scale / 100)
		[MakeIcon]::Logo((Join-Path $images "$($logo.Name)$suffix.png"), $canvas, [int]($canvas * $logo.Fill))
	}
}

# Exact pixel sizes for the taskbar, Start and Explorer. "unplated" stops Windows putting the icon on
# an accent-coloured square.
foreach ($size in 16, 24, 32, 48, 256) {
	foreach ($form in '', '_altform-unplated') {
		[MakeIcon]::Logo((Join-Path $images "Square44x44Logo.targetsize-$size$form.png"), $size, $size)
	}
}

Write-Host "$images  (logos written)"

# Runs every case, records whether the app stays up and what it threw, and checks that against what is expected
$ErrorActionPreference = 'Stop'
New-Item -ItemType Directory -Force results | Out-Null
$exe = (Get-ChildItem -Recurse -Filter Repro.exe bin/Release | Select-Object -First 1).FullName

$expected = [ordered]@{
	'null-color'        = 'running'
	'color'             = 'running'
	'null-brush'        = 'running'
	'workaround'        = 'running'
	'stroke-null-color' = 'crashed with NullReferenceException'
	'stroke-color'      = 'running'
}
$failed = $false

foreach ($case in $expected.Keys) {
	$log = Join-Path $PWD "results/windows-$case.log"
	$env:REPRO_CASE = $case
	$env:REPRO_LOG = $log
	$app = Start-Process $exe -PassThru

	foreach ($attempt in 1..60) {
		Start-Sleep -Seconds 1
		if ($app.HasExited -or ((Test-Path $log) -and (Select-String -Path $log -SimpleMatch "case=$case ALIVE" -Quiet))) { break }
	}

	$text = if (Test-Path $log) { Get-Content $log -Raw } else { '' }
	$actual = if (-not $app.HasExited -and $text -match "case=$case ALIVE") {
		'running'
	}
	elseif ($app.HasExited -and $text -match 'NullReferenceException') {
		'crashed with NullReferenceException'
	}
	else {
		'something else'
	}

	$exit = if ($app.HasExited) { '0x{0:X8}' -f $app.ExitCode } else { 'none' }
	if (-not $app.HasExited) { Stop-Process -Id $app.Id -Force }

	Write-Host "--- $case"
	Write-Host $text
	"RESULT windows case=$case $actual, exit code $exit, expected $($expected[$case])" | Tee-Object -FilePath results/windows-results.txt -Append
	if ($actual -ne $expected[$case]) { $failed = $true }
}

if ($failed) { exit 1 }

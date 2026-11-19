<#
.SYNOPSIS
  Rename MDEC docket downloads to NNNN_YYYYMMDD_Description.pdf, reversibly.

.DESCRIPTION
  Files are ordered by creation time (download order = page order). Each file's
  stem is its name with the " (n)" duplicate suffix and the "-<CASEID>" tail
  removed. NNNN is the file's 1-based position in download order.

  The date comes from -DatesCsv when given (columns Seq,Date; Seq is the file's
  1-based position in download order, Date is YYYY-MM-DD). Otherwise the file's
  creation date is used and "_DLDATE" is appended so it is not mistaken for a
  filing date.

  A real run writes _ORIGINAL_NAMES_manifest.csv in the folder; -Undo uses it to
  restore every original name. Runs only on the folder given; touches only .pdf
  files directly inside it. Makes no network calls.

.EXAMPLE
  .\rename_mdec_docket.ps1 -Folder "D:\Case\downloads" -CaseId "C-00-CV-00-000000" -DryRun
.EXAMPLE
  .\rename_mdec_docket.ps1 -Folder "D:\Case\downloads" -Undo
#>
[CmdletBinding(DefaultParameterSetName = 'Rename')]
param(
    [Parameter(Mandatory = $true)][string]$Folder,
    [Parameter(ParameterSetName = 'Rename')][string]$CaseId = '',
    [Parameter(ParameterSetName = 'Rename')][string]$DatesCsv = '',
    [Parameter(ParameterSetName = 'Rename')][switch]$DryRun,
    [Parameter(ParameterSetName = 'Undo')][switch]$Undo
)

$ErrorActionPreference = 'Stop'
if (-not (Test-Path -LiteralPath $Folder -PathType Container)) {
    throw "Folder not found: $Folder  (check the spelling; a wrong path renames nothing)"
}
$Folder = (Resolve-Path -LiteralPath $Folder).Path
$manifest = Join-Path $Folder '_ORIGINAL_NAMES_manifest.csv'

if ($Undo) {
    if (-not (Test-Path -LiteralPath $manifest)) { throw "No manifest at $manifest; nothing to undo." }
    $rows = Import-Csv -LiteralPath $manifest
    $restored = 0
    foreach ($r in $rows) {
        $from = Join-Path $Folder $r.New
        $to = Join-Path $Folder $r.Original
        if (-not (Test-Path -LiteralPath $from)) { Write-Warning "Missing, skipped: $($r.New)"; continue }
        if (Test-Path -LiteralPath $to) { Write-Warning "Original name already exists, skipped: $($r.Original)"; continue }
        Rename-Item -LiteralPath $from -NewName $r.Original
        $restored++
    }
    Rename-Item -LiteralPath $manifest -NewName ('_UNDONE_manifest_{0}.csv' -f (Get-Date -Format 'yyyyMMdd_HHmmss'))
    Write-Host "Restored $restored of $($rows.Count) files."
    return
}

if ((Test-Path -LiteralPath $manifest) -and -not $DryRun) {
    throw "A manifest already exists ($manifest). Run -Undo first, or move it, so earlier names are not lost."
}

$files = @(Get-ChildItem -LiteralPath $Folder -Filter '*.pdf' -File |
    Where-Object { $_.Name -notmatch '^\d{4}_\d{8}_' } |
    Sort-Object CreationTime, Name)
if ($files.Count -eq 0) { throw "No unrenamed PDFs found in $Folder. Check the path." }

$dates = @{}
if ($DatesCsv) {
    foreach ($row in (Import-Csv -LiteralPath $DatesCsv)) {
        $d = [datetime]::ParseExact($row.Date.Trim(), 'yyyy-MM-dd', $null)
        $dates[[int]$row.Seq] = $d.ToString('yyyyMMdd')
    }
}

$invalid = '[{0}]' -f [regex]::Escape(([string]::new([IO.Path]::GetInvalidFileNameChars())))
$plan = New-Object System.Collections.Generic.List[object]
$seen = @{}
$seq = 0
foreach ($f in $files) {
    $seq++
    $stem = [IO.Path]::GetFileNameWithoutExtension($f.Name)
    $stem = $stem -replace '\s*\(\d+\)$', ''
    if ($CaseId) { $stem = $stem -replace ('-' + [regex]::Escape($CaseId) + '$'), '' }
    $desc = ($stem -replace $invalid, '_' -replace '\s+', '_' -replace '_+', '_').Trim('_', '.', ' ')
    if (-not $desc) { $desc = 'Untitled' }
    if ($desc.Length -gt 120) { $desc = $desc.Substring(0, 120).TrimEnd('_') }

    if ($dates.ContainsKey($seq)) { $date = $dates[$seq]; $suffix = '' }
    else { $date = $f.CreationTime.ToString('yyyyMMdd'); $suffix = '_DLDATE' }

    $new = '{0:D4}_{1}_{2}{3}.pdf' -f $seq, $date, $desc, $suffix
    if ($seen.ContainsKey($new)) { throw "Name collision on $new; refusing to continue." }
    $seen[$new] = $true
    $plan.Add([pscustomobject]@{ Seq = $seq; Original = $f.Name; New = $new })
}

$plan | Format-Table -AutoSize Seq, Original, New | Out-String -Width 400 | Write-Host
if ($DryRun) {
    Write-Host "DRY RUN: $($plan.Count) files would be renamed. Nothing was changed."
    return
}

$plan | Select-Object Original, New | Export-Csv -LiteralPath $manifest -NoTypeInformation -Encoding UTF8
foreach ($p in $plan) {
    Rename-Item -LiteralPath (Join-Path $Folder $p.Original) -NewName $p.New
}
Write-Host "Renamed $($plan.Count) files. Manifest: $manifest"

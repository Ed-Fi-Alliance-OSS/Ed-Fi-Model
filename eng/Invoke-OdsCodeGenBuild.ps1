# SPDX-License-Identifier: Apache-2.0
# Licensed to the Ed-Fi Alliance under one or more agreements.
# The Ed-Fi Alliance licenses this file to you under the Apache License, Version 2.0.
# See the LICENSE and NOTICES files in the project root for more information.

<#
.SYNOPSIS
    Places the MetaEd output for the core model over an Ed-Fi-ODS checkout,
    runs ODS/API CodeGen, and builds EdFi.Ods.Standard. Used by CI and for
    local runs.

.DESCRIPTION
    Run 'npm start' first. The script overwrites the MetaEd-generated files in
    Ed-Fi-ODS Application/EdFi.Ods.Standard/Standard/<version>/Artifacts. It
    never deletes that folder, because it also holds files that are maintained
    by hand in Ed-Fi-ODS (security metadata, authorization views and other SQL
    scripts, DatabaseViews.generated.json).

    The Ed-Fi-ODS checkout is modified. In CI it is discarded after the run.
    Locally, the script stops if that folder already has changes, or if git
    can't check it (for example, it is not a git clone), unless you pass
    -Force. To undo the changes afterwards, run:
    git -C <Ed-Fi-ODS> checkout -- Application/EdFi.Ods.Standard

.PARAMETER EdFiOdsPath
    Path to an Ed-Fi-ODS checkout. The folder must be named 'Ed-Fi-ODS'
    because CodeGen walks up from it looking for that name.
    Default: ../Ed-Fi-ODS relative to the repo root. A relative value that you
    pass is resolved against the current directory.

.PARAMETER MetaEdOutput
    MetaEd output folder (contains EdFi/). Default: package/MetaEdOutput
    relative to the repo root. A relative value that you pass is resolved
    against the current directory.

.PARAMETER CodeGenVersion
    Version of the EdFi.Suite3.Ods.CodeGen tool. Pinned; change it here only.

.PARAMETER Force
    Run even if the Ed-Fi-ODS EdFi.Ods.Standard folder has local changes, or
    if git can't check it.

.PARAMETER WarningsNotAsErrors
    Optional. Warning codes (for example NU1902) that should not fail the
    build. For temporary local triage only; never commit a change that
    depends on it. Each code is letters followed by digits. Pass several as a
    comma-separated list. The codes are passed to 'dotnet build' as a global
    property, so they apply to every project in the build graph.
    Default: none, so every warning is an error. CI passes none.
#>
[CmdletBinding()]
param(
    [string] $EdFiOdsPath,
    [string] $MetaEdOutput,
    [string] $CodeGenVersion = '7.3.20424',
    [switch] $Force,
    [string[]] $WarningsNotAsErrors = @()
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# ---- Constants (each defined once) ----------------------------------------
$CodeGenPackage  = 'EdFi.Suite3.Ods.CodeGen'
$CodeGenCommand  = 'EdFi.Ods.CodeGen'
$StandardVersion = '6.2.0'
$MetaEdNamespace = 'EdFi'
$StandardProject = 'Application/EdFi.Ods.Standard'

# ---- Paths: derived from the script location, never from the cwd ----------
$RepoRoot = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$ToolPath = Join-Path $RepoRoot '.tools'

function Resolve-InputPath([string] $Value, [string] $DefaultRelativeToRepo) {
    if ([string]::IsNullOrWhiteSpace($Value)) {
        $Value = Join-Path $RepoRoot $DefaultRelativeToRepo
    }
    # GetFullPath resolves relative values against the current directory.
    # PowerShell's location can differ from the process cwd, so anchor on it.
    $full = [System.IO.Path]::GetFullPath($Value, (Get-Location -PSProvider FileSystem).ProviderPath)
    return $full.TrimEnd([char[]]@('/', '\'))
}

function Invoke-Native([string] $Description, [string] $Exe, [string[]] $Arguments) {
    & $Exe @Arguments
    if ($LASTEXITCODE -ne 0) {
        throw "$Description failed with exit code $LASTEXITCODE."
    }
}

function Write-Step([string] $Message) {
    Write-Host ''
    Write-Host "=== $Message ==="
}

function Test-HasFile([string] $Path) {
    return [bool](Get-ChildItem -LiteralPath $Path -Force -File -Recurse | Select-Object -First 1)
}

# ---- Step 0: validate inputs before touching anything ---------------------
Write-Step 'Step 0/4: Validate inputs'

$EdFiOdsPath  = Resolve-InputPath $EdFiOdsPath '../Ed-Fi-ODS'
$MetaEdOutput = Resolve-InputPath $MetaEdOutput 'package/MetaEdOutput'

# 'pwsh -File' passes 'A,B' as one string, so accept commas as separators too.
$WarningsNotAsErrors = @($WarningsNotAsErrors |
    ForEach-Object { $_ -split ',' } |
    ForEach-Object { $_.Trim() } |
    Where-Object { $_ })
foreach ($code in $WarningsNotAsErrors) {
    # \A and \z: '$' would also match before a trailing newline.
    if ($code -notmatch '\A[A-Za-z]+[0-9]+\z') {
        throw "Invalid -WarningsNotAsErrors entry '$code'. Each entry must be a warning code such as NU1902 (letters followed by digits)."
    }
}

if (-not (Test-Path -LiteralPath $EdFiOdsPath -PathType Container)) {
    throw "Ed-Fi-ODS checkout not found at '$EdFiOdsPath'. Clone Ed-Fi-ODS next to this repo or pass -EdFiOdsPath."
}
if ((Split-Path $EdFiOdsPath -Leaf) -cne 'Ed-Fi-ODS') {
    throw "EdFiOdsPath '$EdFiOdsPath' must be a folder named 'Ed-Fi-ODS'; CodeGen walks up from it looking for that name."
}

$StandardDir   = Join-Path $EdFiOdsPath $StandardProject
$StandardCsproj = Join-Path $StandardDir 'EdFi.Ods.Standard.csproj'
$VersionDir    = Join-Path $StandardDir "Standard/$StandardVersion"
$ArtifactsDir  = Join-Path $VersionDir 'Artifacts'
$OdsNuGetConfig = Join-Path $EdFiOdsPath 'NuGet.Config'
foreach ($required in @($StandardCsproj, $OdsNuGetConfig)) {
    if (-not (Test-Path -LiteralPath $required -PathType Leaf)) {
        throw "Expected Ed-Fi-ODS file '$required' is missing."
    }
}
if (-not (Test-Path -LiteralPath $ArtifactsDir -PathType Container)) {
    throw "Ed-Fi-ODS has no artifacts for Data Standard $StandardVersion at '$ArtifactsDir'."
}

if (-not (Test-Path -LiteralPath $MetaEdOutput -PathType Container)) {
    throw "MetaEd output not found at '$MetaEdOutput'. Run 'npm start' first or pass -MetaEdOutput."
}
$MetaEdCore = Join-Path $MetaEdOutput $MetaEdNamespace
$ApiModel   = Join-Path $MetaEdCore 'ApiMetadata/ApiModel.json'
if (-not (Test-Path -LiteralPath $ApiModel -PathType Leaf)) {
    throw "Expected MetaEd output file '$ApiModel' is missing."
}

# Source folder in the MetaEd output -> target folder under Artifacts/.
# Only these MetaEd-generated files are copied; files with the same name are
# overwritten and every other file in Artifacts/ is left as it is.
$CopyMap = [ordered]@{
    'Database/SQLServer/ODS/Structure'  = 'MsSql/Structure/Ods'
    'Database/SQLServer/ODS/Data'       = 'MsSql/Data/Ods'
    'Database/PostgreSQL/ODS/Structure' = 'PgSql/Structure/Ods'
    'Database/PostgreSQL/ODS/Data'      = 'PgSql/Data/Ods'
    'XSD'                               = 'Schemas'
}
foreach ($source in $CopyMap.Keys) {
    $path = Join-Path $MetaEdCore $source
    if (-not (Test-Path -LiteralPath $path -PathType Container) -or -not (Test-HasFile $path)) {
        throw "Expected MetaEd output folder '$path' is missing or empty."
    }
}

# Local safety: do not overwrite someone's work in Ed-Fi-ODS. If git can't
# tell (git is missing, or the folder is not a git clone), stop as well.
if (-not $Force) {
    if (-not (Get-Command git -CommandType Application -ErrorAction SilentlyContinue)) {
        throw "git was not found, so the script can't check '$EdFiOdsPath' for local changes. Install git, or pass -Force to overwrite its files anyway."
    }
    $status = & git -C $EdFiOdsPath status --porcelain -- $StandardProject 2>$null
    if ($LASTEXITCODE -ne 0) {
        throw "Could not check '$EdFiOdsPath' for local changes (git exit code $LASTEXITCODE). Use a git clone of Ed-Fi-ODS, or pass -Force to overwrite its files anyway."
    }
    if ($status) {
        throw "Ed-Fi-ODS has local changes under '$StandardProject'. Commit or discard them, or pass -Force to overwrite them."
    }
}

Write-Host "Repo root:    $RepoRoot"
Write-Host "Ed-Fi-ODS:    $EdFiOdsPath"
Write-Host "MetaEdOutput: $MetaEdOutput"
if ($WarningsNotAsErrors.Count -gt 0) {
    Write-Host "Exempt codes: $($WarningsNotAsErrors -join ', ') (triage only)"
}

# ---- Step 1: place the MetaEd output over the Ed-Fi-ODS artifacts ---------
Write-Step "Step 1/4: Copy MetaEd output into Ed-Fi-ODS Standard/$StandardVersion/Artifacts"

Copy-Item -LiteralPath $ApiModel -Destination (Join-Path $ArtifactsDir 'Metadata') -Force
$copied = 1
foreach ($source in $CopyMap.Keys) {
    $sourceDir = Join-Path $MetaEdCore $source
    $targetDir = Join-Path $ArtifactsDir $CopyMap[$source]
    foreach ($file in Get-ChildItem -LiteralPath $sourceDir -Force -File -Recurse) {
        $relative = [System.IO.Path]::GetRelativePath($sourceDir, $file.FullName)
        $target = Join-Path $targetDir $relative
        New-Item -ItemType Directory -Path (Split-Path $target -Parent) -Force | Out-Null
        Copy-Item -LiteralPath $file.FullName -Destination $target -Force
        $copied++
    }
}
Write-Host "Copied $copied files to $ArtifactsDir"

# Remove CodeGen output from earlier runs, so that stale files never hide a
# CodeGen run that produced nothing. Artifacts/ (which has a tracked
# DatabaseViews.generated.json) is not touched.
$stale = @(Get-ChildItem -LiteralPath $VersionDir -Recurse -File -Include '*.generated.cs', '*.generated.hbm.xml' |
    Where-Object { $_.FullName -notlike (Join-Path $ArtifactsDir '*') })
$stale | Remove-Item -Force
Write-Host "Removed $($stale.Count) generated files from an earlier run."

# ---- Step 2: install CodeGen ----------------------------------------------
Write-Step "Step 2/4: Install $CodeGenPackage $CodeGenVersion"

$installed = $false
if (Test-Path -LiteralPath $ToolPath) {
    $list = & dotnet tool list --tool-path $ToolPath
    if ($LASTEXITCODE -ne 0) { throw "'dotnet tool list' failed with exit code $LASTEXITCODE." }
    $installed = [bool]($list | Where-Object { $_ -match "^$([regex]::Escape($CodeGenPackage))\s+$([regex]::Escape($CodeGenVersion))\s" })
}
if ($installed) {
    Write-Host "$CodeGenPackage $CodeGenVersion already installed in $ToolPath"
}
else {
    if (Test-Path -LiteralPath $ToolPath) {
        $previous = & dotnet tool list --tool-path $ToolPath
        if ($LASTEXITCODE -ne 0) { throw "'dotnet tool list' failed with exit code $LASTEXITCODE." }
        if ($previous | Where-Object { $_ -match "^$([regex]::Escape($CodeGenPackage))\s" }) {
            Invoke-Native "Uninstalling previous $CodeGenPackage" 'dotnet' @(
                'tool', 'uninstall', $CodeGenPackage, '--tool-path', $ToolPath)
        }
    }
    # Ed-Fi-ODS's NuGet.Config has nuget.org and the Ed-Fi feed, with source
    # mapping, so this repo needs no NuGet.Config of its own.
    Invoke-Native "Installing $CodeGenPackage $CodeGenVersion" 'dotnet' @(
        'tool', 'install', $CodeGenPackage,
        '--version', $CodeGenVersion,
        '--tool-path', $ToolPath,
        '--configfile', $OdsNuGetConfig)
}

# ---- Step 3: run CodeGen ---------------------------------------------------
Write-Step 'Step 3/4: Run CodeGen'

$codeGenExe = @($CodeGenCommand, "$CodeGenCommand.exe") |
    ForEach-Object { Join-Path $ToolPath $_ } |
    Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } |
    Select-Object -First 1
if (-not $codeGenExe) {
    throw "CodeGen executable '$CodeGenCommand' not found in '$ToolPath' after install."
}

# CodeGen may target an older .NET runtime than the one on the machine (CI
# installs only .NET 10), so allow roll-forward for this process only and
# restore the caller's value afterwards.
$previousRollForward = $env:DOTNET_ROLL_FORWARD
$env:DOTNET_ROLL_FORWARD = 'Major'
try {
    Invoke-Native 'CodeGen' $codeGenExe @(
        '-r', $EdFiOdsPath,
        '-e', 'SQLServer',
        '--standardVersion', $StandardVersion)
}
finally {
    if ($null -eq $previousRollForward) {
        Remove-Item Env:DOTNET_ROLL_FORWARD -ErrorAction SilentlyContinue
    }
    else {
        $env:DOTNET_ROLL_FORWARD = $previousRollForward
    }
}

# CodeGen can exit 0 without writing anything useful. The project includes the
# generated files by glob, so an empty result would still compile; assert
# that the output exists instead.
$generated = @(Get-ChildItem -LiteralPath $VersionDir -Recurse -File -Include '*.generated.cs', '*.generated.hbm.xml' |
    Where-Object { $_.FullName -notlike (Join-Path $ArtifactsDir '*') })
$generatedCs  = @($generated | Where-Object { $_.Name -like '*.cs' })
$generatedHbm = @($generated | Where-Object { $_.Name -like '*.hbm.xml' })
if ($generatedCs.Count -eq 0) {
    throw "CodeGen exited 0 but produced no *.generated.cs files under '$VersionDir'."
}
if ($generatedHbm.Count -eq 0) {
    throw "CodeGen exited 0 but produced no *.generated.hbm.xml files under '$VersionDir'."
}
Write-Host "CodeGen produced $($generatedCs.Count) .cs and $($generatedHbm.Count) .generated.hbm.xml files."

# ---- Step 4: build ---------------------------------------------------------
Write-Step 'Step 4/4: Build EdFi.Ods.Standard'

Write-Host "dotnet SDK: $(& dotnet --version)"
$buildArgs = @('build', $StandardCsproj, '-c', 'Release')
if ($WarningsNotAsErrors.Count -gt 0) {
    # %3B is MSBuild's escape for ';' inside a -p: value.
    $buildArgs += "-p:WarningsNotAsErrors=$($WarningsNotAsErrors -join '%3B')"
    Write-Host "Warnings exempt from TreatWarningsAsErrors (triage only): $($WarningsNotAsErrors -join ', ')"
}
Invoke-Native 'Build of EdFi.Ods.Standard' 'dotnet' $buildArgs

Write-Host ''
Write-Host "Core model build succeeded: CodeGen and EdFi.Ods.Standard for Data Standard $StandardVersion."

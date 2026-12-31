#requires -Version 5.1
# A file-backed entry point keeps the module paths independent of the caller's working directory.
param([Parameter(Mandatory)]$Request,[Parameter(Mandatory)]$ProgressData,[ValidateSet('en','ar')][string]$Locale)
$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'Tools.ps1') -Task functions -Language $Locale
. (Join-Path $PSScriptRoot 'Gaming.ps1')
Initialize-Frames
Invoke-MintCapture $Request $ProgressData

param([Parameter(ValueFromRemainingArguments=$true)][string[]]$AnkaArgs)
$env:XDG_CONFIG_HOME = Join-Path $PSScriptRoot '.local-state'
$env:PYTHONUTF8 = '1'
& (Join-Path $PSScriptRoot '.venv\Scripts\anka.exe') @AnkaArgs
exit $LASTEXITCODE

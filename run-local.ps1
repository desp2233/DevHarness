param([Parameter(ValueFromRemainingArguments=$true)][string[]]$DevHarnessArgs)
$env:XDG_CONFIG_HOME = Join-Path $PSScriptRoot '.local-state'
$env:PYTHONUTF8 = '1'
$env:PYTHONPATH = Join-Path $PSScriptRoot 'src'
& (Join-Path $PSScriptRoot '.venv\Scripts\python.exe') -m devharness @DevHarnessArgs
exit $LASTEXITCODE

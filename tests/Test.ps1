$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot '..\Flags.ps1')
$root=Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString())
$folder=Join-Path $root 'flags'
$backup=Join-Path $root 'backup'
[void][IO.Directory]::CreateDirectory($folder)
$d=Join-Path $folder 'default.json'
$a=Join-Path $folder '123.json'
$index=Join-Path $folder 'active_account.json'
function Assert-Result($ok,$label) {
    if (!$ok) { throw "FAIL $label" }
    "PASS $label"
}
try {
    $first='{"signedOutProxyResolver":true,"flags":{"45927467": false,"other":false}}'
    $second='{"flags":{"45927467":false}}'
    [IO.File]::WriteAllText($d,$first)
    [IO.File]::WriteAllText($a,$second)
    [IO.File]::WriteAllText($index,'untouched')
    Assert-Result ((Set-GeminiProxyFlags $folder $backup Check) -eq 2 -and !(Test-Path $backup) -and [IO.File]::ReadAllText($d) -ceq $first) 'read-only'
    Assert-Result ((Set-GeminiProxyFlags $folder $backup Enable) -eq 2) 'enable'
    Assert-Result ([IO.File]::ReadAllText($d) -ceq $first.Replace(': false',': true') -and [IO.File]::ReadAllText($index) -ceq 'untouched') 'only proxy flags'
    Assert-Result ((Set-GeminiProxyFlags $folder $backup Enable) -eq 0) 'idempotent'
    [IO.File]::WriteAllText($d,$first.Replace('true','false').Replace('other','new'))
    Assert-Result ((Set-GeminiProxyFlags $folder $backup Enable) -eq 1) 'repair after sync'
    Assert-Result ((Set-GeminiProxyFlags $folder $backup Restore) -eq 2 -and [IO.File]::ReadAllText($d) -ceq $first.Replace('other','new') -and [IO.File]::ReadAllText($a) -ceq $second) 'restore without reverting unrelated changes'
    foreach ($bad in @('{}','{"flags":{"45927467":"false"}}','{"flags":{"45927467":false,"45927467":true}}','{')) {
        [IO.File]::WriteAllText($d,$bad)
        $failed=$false
        try { $null=Set-GeminiProxyFlags $folder $backup Enable } catch { $failed=$true }
        Assert-Result ($failed -and [IO.File]::ReadAllText($a) -ceq $second -and [IO.File]::ReadAllText($d) -ceq $bad) 'reject incompatible input before write'
    }
} finally {
    foreach ($path in @($d,$a,$index,(Join-Path $backup '123.json'),(Join-Path $backup 'default.json'))) {
        [IO.File]::Delete($path)
    }
    foreach ($dir in @($folder,$backup,$root)) {
        if ([IO.Directory]::Exists($dir)) { [IO.Directory]::Delete($dir) }
    }
}

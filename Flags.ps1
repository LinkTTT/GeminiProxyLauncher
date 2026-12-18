function Set-GeminiProxyFlags {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Folder,
        [Parameter(Mandatory)][string]$Backup,
        [ValidateSet('Check','Enable','Restore')][string]$Mode = 'Check'
    )
    $ErrorActionPreference = 'Stop'
    $utf8 = [Text.UTF8Encoding]::new($false, $true)
    $files = @(Get-ChildItem -LiteralPath $Folder -File | Where-Object {
        $_.Name -cmatch '^(default|[0-9]+)\.json$'
    })
    if ('default.json' -notin $files.Name) { throw '没有 default.json，请先运行原版 Gemini 或检查版本。' }
    # Validate every candidate before writing. Never serialize the whole flag cache.
    $plan = foreach ($file in $files) {
        $saved = Join-Path $Backup $file.Name
        if ($Mode -eq 'Restore' -and ![IO.File]::Exists($saved)) { continue }
        $before = [IO.File]::ReadAllText($file.FullName, $utf8)
        $obj = ConvertFrom-Json -InputObject $before
        $current = [ordered]@{'45927467' = $obj.flags.'45927467'}
        if ($file.Name -eq 'default.json') {
            $current['signedOutProxyResolver'] = $obj.signedOutProxyResolver
        }
        $original = $null
        if ([IO.File]::Exists($saved)) {
            $original = ConvertFrom-Json -InputObject ([IO.File]::ReadAllText($saved, $utf8))
        }
        $after = $before
        foreach ($key in $current.Keys) {
            $pattern = '("' + $key + '"\s*:\s*)(true|false)\b'
            $hits = [regex]::Matches($before, $pattern)
            if ($current[$key] -isnot [bool] -or $hits.Count -ne 1 -or
                $hits[0].Groups[2].Value -ne $current[$key].ToString()) {
                throw '开关缺失、重复或格式不兼容，未写入。请核对客户端版本。'
            }
            if ([IO.File]::Exists($saved) -and $original.$key -isnot [bool]) {
                throw '本地备份格式异常，已停止。'
            }
            $target = if ($Mode -eq 'Restore') { $original.$key } else { $true }
            $after = [regex]::Replace($after, $pattern, ('${1}' + $target.ToString().ToLowerInvariant()))
        }
        if ($after -cne $before) {
            [pscustomobject]@{Path=$file.FullName; Before=$before; After=$after
                Saved=$saved; Values=($current | ConvertTo-Json -Compress)}
        }
    }
    $changes = @($plan | Where-Object { $null -ne $_ })
    if ($Mode -eq 'Check') { return $changes.Count }
    foreach ($item in $changes) {
        if ($Mode -eq 'Enable' -and ![IO.File]::Exists($item.Saved)) {
            [void][IO.Directory]::CreateDirectory($Backup)
            $stream = [IO.File]::Open($item.Saved,'CreateNew','Write','None')
            try {
                $bytes = $utf8.GetBytes($item.Values)
                $stream.Write($bytes,0,$bytes.Length)
            } finally { $stream.Dispose() }
        }
        $tmp = Join-Path $Folder ([IO.Path]::GetRandomFileName())
        try {
            [IO.File]::WriteAllText($tmp,$item.After,$utf8)
            if ([IO.File]::ReadAllText($item.Path,$utf8) -cne $item.Before) {
                throw '配置正在同步，请完全退出 Gemini 后重试。'
            }
            [IO.File]::Replace($tmp,$item.Path,[NullString]::Value)
            if ([IO.File]::ReadAllText($item.Path,$utf8) -cne $item.After) {
                throw '写入后校验失败，请退出 Gemini 后重试。'
            }
        } finally {
            if ([IO.File]::Exists($tmp)) { [IO.File]::Delete($tmp) }
        }
    }
    return $changes.Count
}

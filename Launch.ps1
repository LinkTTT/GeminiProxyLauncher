[CmdletBinding()]
param([ValidateSet('Launch','Check','Restore','Shortcut')][string]$Action='Launch')
$ErrorActionPreference = 'Stop'
try {
    . (Join-Path $PSScriptRoot 'Flags.ps1')
    $exe = Join-Path $env:LOCALAPPDATA 'Google\Gemini\Gemini.exe'
    $folder = Join-Path $env:APPDATA 'gemini\flags'
    $backup = Join-Path $env:LOCALAPPDATA 'GeminiProxyLauncher\original-flags'
    if ($Action -eq 'Check') {
        $count = Set-GeminiProxyFlags $folder $backup Check
        Write-Output "需要调整的文件数：$count（只读检查）"
        return
    }
    $running = [bool](Get-Process Gemini -ErrorAction SilentlyContinue)
    if ($Action -eq 'Restore') {
        if ($running) { throw '请先完全退出 Gemini，包括托盘。' }
        $count = Set-GeminiProxyFlags $folder $backup Restore
        Write-Output "已恢复 $count 个文件中的原始开关。"
        return
    }
    if (![IO.File]::Exists($exe)) { throw '找不到 Gemini.exe，请检查安装位置。' }
    if ($Action -eq 'Shortcut') {
        $path = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Gemini Proxy Launcher.lnk'
        if (Test-Path -LiteralPath $path) { throw '同名快捷方式已存在。如需重建，请先移走旧快捷方式。' }
        $link = (New-Object -ComObject WScript.Shell).CreateShortcut($path)
        $link.TargetPath = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
        $link.Arguments = '-NoProfile -WindowStyle Hidden -File "' + $PSCommandPath + '"'
        $link.WorkingDirectory = $PSScriptRoot
        $link.IconLocation = "$exe,0"
        $link.Save()
        Write-Output '已创建桌面快捷方式，请保留当前文件夹。'
        return
    }
    if (!$running) { $null = Set-GeminiProxyFlags $folder $backup Enable }
    Start-Process -FilePath $exe -WorkingDirectory (Split-Path $exe)
} catch {
    if ($Action -ne 'Launch') { throw }
    Add-Type -AssemblyName PresentationFramework
    [void][System.Windows.MessageBox]::Show($_.Exception.Message,'Gemini Proxy Launcher')
    exit 1
}

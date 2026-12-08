# register_vis_key.ps1
# VIS3Ext.exe で data.vis から VIS KEY を取り出し、bin\vis_key.txt に追記する。
#
# 使い方: powershell -NoProfile -ExecutionPolicy Bypass -File register_vis_key.ps1 [visファイル]
#  - VIS3Ext.exe と vis_key.txt は、このスクリプトと同じ bin フォルダに置く
#  - visファイルを省略すると、カレントフォルダの data.vis を使う

param(
    [string]$VisFile = 'data.vis',
    [string]$Label = 'Deponia The Complete Journey'
)

$ErrorActionPreference = 'Stop'

try {
    $binDir  = $PSScriptRoot
    $exe     = Join-Path $binDir 'VIS3Ext.exe'
    $keyFile = Join-Path $binDir 'vis_key.txt'

    if (-not (Test-Path -LiteralPath $exe)) {
        throw 'bin フォルダに VIS3Ext.exe がありません。anb.zip の VISExt\bin\main にある VIS3Ext.exe を bin にコピーしてください。'
    }
    if (-not (Test-Path -LiteralPath $keyFile)) {
        throw 'bin フォルダに vis_key.txt がありません。tools_win32bin の bin の中身を bin にコピーしたか確認してください。'
    }
    if (-not (Test-Path -LiteralPath $VisFile)) {
        throw "$VisFile がありません。ゲームのインストール先から $VisFile をこのフォルダにコピーしてください。"
    }

    # VIS3Ext を実行してキーを読み取る
    # （PowerShell 5.1 ではエラー出力の取り込みで止まらないよう、一時的に Continue にする）
    $ErrorActionPreference = 'Continue'
    $output = @(& $exe $VisFile '/force' '/keyonly' 2>&1 | ForEach-Object { "$_" })
    $ErrorActionPreference = 'Stop'

    $key = $null
    foreach ($line in $output) {
        if ($line -match 'Found key\s+([0-9A-Fa-f]{8,})') { $key = $Matches[1]; break }
    }
    if (-not $key) {
        Write-Host 'VIS3Ext の出力:'
        foreach ($line in $output) { Write-Host "  $line" }
        throw 'キーを読み取れませんでした。'
    }
    Write-Host "キーを取得しました: $key"

    # vis_key.txt はバイト列を崩さないよう Latin-1 で読み書きする（キーと名前は ASCII のみ）
    $latin1  = [System.Text.Encoding]::GetEncoding(28591)
    $keyPath = (Resolve-Path -LiteralPath $keyFile).ProviderPath
    $text    = [System.IO.File]::ReadAllText($keyPath, $latin1)

    foreach ($line in ($text -split '\r?\n')) {
        if ($line -match '^\s*([0-9A-Fa-f]+)' -and $Matches[1] -ieq $key) {
            Write-Host 'このキーはすでに vis_key.txt に登録されています。'
            exit 0
        }
    }

    # 既存の行と同じ区切り文字・改行コードに合わせる
    $sep = ' '
    $m = [System.Text.RegularExpressions.Regex]::Match($text, '(?m)^[0-9A-Fa-f]{8,}([ \t]+)\S')
    if ($m.Success) { $sep = $m.Groups[1].Value }
    if ($text.Contains("`r`n")) { $nl = "`r`n" } elseif ($text.Contains("`n")) { $nl = "`n" } else { $nl = "`r`n" }

    $prefix = ''
    if ($text.Length -gt 0 -and -not $text.EndsWith("`n")) { $prefix = $nl }

    [System.IO.File]::AppendAllText($keyPath, "$prefix$key$sep$Label$nl", $latin1)
    Write-Host 'vis_key.txt に登録しました。'
    exit 0
}
catch {
    Write-Host "エラー: $($_.Exception.Message)"
    exit 1
}

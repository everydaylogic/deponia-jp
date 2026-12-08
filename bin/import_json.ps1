# import_json.ps1
# translation.json の訳文を original.txt に取り込み、original_ja.txt を作る。
# （以前の import_json.py と同じ処理を、Windows 標準の PowerShell で行う）
#
# 使い方: powershell -NoProfile -ExecutionPolicy Bypass -File import_json.ps1 <入力テキスト> <JSONファイル> <出力テキスト>

param(
    [string]$InputFile,
    [string]$JsonFile,
    [string]$OutputFile
)

$ErrorActionPreference = 'Stop'

if (-not $InputFile -or -not $JsonFile -or -not $OutputFile) {
    Write-Host '使い方: import_json.ps1 <入力テキスト> <JSONファイル> <出力テキスト>'
    exit 1
}

try {
    # BOM なし UTF-8。不正なバイト列があればエラーにする
    $utf8 = New-Object System.Text.UTF8Encoding($false, $true)

    $jsonPath   = (Resolve-Path -LiteralPath $JsonFile).ProviderPath
    $inputPath  = (Resolve-Path -LiteralPath $InputFile).ProviderPath
    $outputPath = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputFile)

    # 翻訳データ（ID → 訳文）を辞書にする
    $json = [System.IO.File]::ReadAllText($jsonPath, $utf8) | ConvertFrom-Json
    $translations = New-Object 'System.Collections.Generic.Dictionary[string,string]'
    foreach ($p in $json.PSObject.Properties) {
        $translations[$p.Name] = [string]$p.Value
    }

    $content = [System.IO.File]::ReadAllText($inputPath, $utf8)
    if ($content.Contains("`r`n")) { $lineEnding = "`r`n" } else { $lineEnding = "`n" }

    # Python の str.splitlines() と同じ区切りで行に分ける
    $lines = [System.Text.RegularExpressions.Regex]::Split($content, '\r\n|[\n\r\x0B\x0C\x1C\x1D\x1E\x85  ]')
    $count = $lines.Length
    if ($count -gt 0 -and $lines[$count - 1] -eq '') { $count-- }
    if ($count -lt 1) { throw '入力テキストが空です。' }

    $sb = New-Object System.Text.StringBuilder
    [void]$sb.Append($lines[0]).Append($lineEnding)   # ヘッダー行はそのまま

    $matched = 0
    for ($i = 1; $i -lt $count; $i++) {
        $cols = New-Object 'System.Collections.Generic.List[string]'
        $cols.AddRange([string[]]$lines[$i].Split([char]9))
        while ($cols.Count -lt 4) { $cols.Add('') }
        $text = $null
        if ($translations.TryGetValue($cols[0], [ref]$text)) {
            $cols[2] = $text
            $cols[3] = $text
            $matched++
        }
        [void]$sb.Append([string]::Join("`t", $cols)).Append($lineEnding)
    }

    [System.IO.File]::WriteAllText($outputPath, $sb.ToString(), (New-Object System.Text.UTF8Encoding($false)))

    Write-Host "$matched 件を翻訳適用、$OutputFile に出力しました"
    if ($matched -eq 0) {
        Write-Host '警告: 一致するIDがありませんでした。JSONと入力テキストの対応を確認してください'
        exit 1
    }
    exit 0
}
catch {
    Write-Host "エラー: $($_.Exception.Message)"
    exit 1
}

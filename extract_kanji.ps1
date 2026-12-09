# extract_kanji.ps1
# フォルダ内の .txt から使われている漢字を集め、kanji_only.txt に書き出す。
# （以前の extract_kanji_all_txt.py と同じ処理を、Windows 標準の PowerShell で行う）
#
# 使い方: powershell -NoProfile -ExecutionPolicy Bypass -File extract_kanji.ps1 [対象フォルダ] [出力ファイル] [-Width 64]

param(
    [string]$Dir = '.',
    [string]$Output = 'kanji_only.txt',
    [int]$Width = 64
)

$ErrorActionPreference = 'Stop'

# Python 版の判定（Unicode の文字名に "CJK UNIFIED IDEOGRAPH" を含む）と同じ範囲
$ranges = @(
    @(0x3400, 0x4DBF), @(0x4E00, 0x9FFF),
    @(0x1F210, 0x1F212), @(0x1F214, 0x1F23B), @(0x1F240, 0x1F248),
    @(0x20000, 0x2A6DF), @(0x2A700, 0x2B739), @(0x2B740, 0x2B81D), @(0x2B820, 0x2CEA1),
    @(0x2CEB0, 0x2EBE0), @(0x2EBF0, 0x2EE5D), @(0x30000, 0x3134A), @(0x31350, 0x323AF)
)
function Test-Kanji([int]$cp) {
    foreach ($r in $ranges) { if ($cp -ge $r[0] -and $cp -le $r[1]) { return $true } }
    return $false
}

try {
    $dirPath = (Resolve-Path -LiteralPath $Dir).ProviderPath
    $outPath = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Output)
    if (-not [System.IO.Path]::IsPathRooted($Output)) { $outPath = Join-Path $dirPath $Output }

    $utf8 = New-Object System.Text.UTF8Encoding($false, $true)
    $found = New-Object 'System.Collections.Generic.HashSet[int]'
    $fileCount = 0
    Write-Host "漢字を抽出しています: $dirPath"

    foreach ($f in [System.IO.Directory]::GetFiles($dirPath)) {
        if (-not $f.EndsWith('.txt', [System.StringComparison]::Ordinal)) { continue }
        if ([string]::Equals($f, $outPath, [System.StringComparison]::OrdinalIgnoreCase)) { continue }  # 前回の出力は読まない
        $fileCount++
        Write-Host "  $([System.IO.Path]::GetFileName($f))"
        $text = [System.IO.File]::ReadAllText($f, $utf8)

        # よく使う漢字（基本多言語面）: 正規表現で漢字以外を取り除き、重複をまとめてから登録する
        $bmp = [System.Text.RegularExpressions.Regex]::Replace($text, '[^\u3400-\u4DBF\u4E00-\u9FFF]', '')
        $chars = New-Object 'System.Collections.Generic.HashSet[char]' (,[char[]]$bmp.ToCharArray())
        foreach ($c in $chars) { [void]$found.Add([int]$c) }

        # 拡張漢字など（サロゲートペアで表される文字）: 数が少ないので 1 つずつ判定する
        foreach ($m in [System.Text.RegularExpressions.Regex]::Matches($text, '[\uD800-\uDBFF][\uDC00-\uDFFF]')) {
            $cp = [char]::ConvertToUtf32($m.Value, 0)
            if (Test-Kanji $cp) { [void]$found.Add($cp) }
        }
    }

    $list = New-Object 'System.Collections.Generic.List[int]'
    $list.AddRange($found)
    $list.Sort()   # Python と同じく文字コード順

    $lines = New-Object 'System.Collections.Generic.List[string]'
    $sb = New-Object System.Text.StringBuilder
    for ($i = 0; $i -lt $list.Count; $i++) {
        [void]$sb.Append([char]::ConvertFromUtf32($list[$i]))
        if (($i + 1) % $Width -eq 0) { $lines.Add($sb.ToString()); [void]$sb.Clear() }
    }
    if ($sb.Length -gt 0) { $lines.Add($sb.ToString()) }

    [System.IO.File]::WriteAllText($outPath, [string]::Join("`n", $lines), (New-Object System.Text.UTF8Encoding($false)))
    Write-Host "$fileCount 個のファイルから漢字 $($list.Count) 字を抽出し、$outPath に出力しました"
    exit 0
}
catch {
    Write-Host "エラー: $($_.Exception.Message)"
    exit 1
}

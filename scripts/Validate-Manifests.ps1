#requires -Version 7.0
[CmdletBinding()]
param(
    [string]$RepositoryPath = (Split-Path $PSScriptRoot -Parent),
    [switch]$CheckUrls,
    [switch]$VerifyApkHash
)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath $RepositoryPath).Path
$run = Join-Path $root ('.local-validation/' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '-' + [guid]::NewGuid().ToString('N').Substring(0,8))
New-Item -ItemType Directory -Path $run -Force | Out-Null
$results = @()
$expectedKeys = @('packageName','versionCode','versionName','apkUrl','sha256','notes')
$specs = @(
    @{File='tcotv-update.json'; Package='br.com.tcotv.player'; Prefix='v'; Apk='TCOTV.apk'; MaxVersion=36; MaxNotes=500},
    @{File='compras-franci-teco-update.json'; Package='br.com.franciteco.compras'; Prefix='compras-v'; Apk='Compras-Franci-Teco.apk'; MaxVersion=32; MaxNotes=400}
)
foreach ($spec in $specs) {
    $row = [ordered]@{file=$spec.File; valid=$false; manifestSha256=$null; versionCode=$null; versionName=$null; apkUrl=$null; httpStatus=$null; apkBytes=$null; apkHashVerified=$false; error=$null}
    try {
        $path = Join-Path $root $spec.File
        $row.manifestSha256 = (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash.ToLowerInvariant()
        $bytes = [IO.File]::ReadAllBytes($path)
        if ($bytes.Length -gt 128000) { throw 'Manifesto excede 128000 bytes.' }
        $utf8 = [Text.UTF8Encoding]::new($false,$true)
        $json = $utf8.GetString($bytes).TrimStart([char]0xFEFF)
        $doc = [System.Text.Json.JsonDocument]::Parse($json)
        try {
            if ($doc.RootElement.ValueKind.ToString() -ne 'Object') { throw 'A raiz deve ser objeto.' }
            $keys = @($doc.RootElement.EnumerateObject() | ForEach-Object Name)
            if (@($keys | Sort-Object -Unique).Count -ne $keys.Count) { throw 'Chaves duplicadas.' }
            if (@(Compare-Object $expectedKeys $keys -CaseSensitive).Count) { throw 'Campos ausentes, extras ou com capitalizacao diferente.' }
            foreach ($key in @('packageName','versionName','apkUrl','sha256','notes')) {
                if ($doc.RootElement.GetProperty($key).ValueKind.ToString() -ne 'String') { throw "Campo $key deve ser string." }
            }
            [long]$code = 0
            if (!$doc.RootElement.GetProperty('versionCode').TryGetInt64([ref]$code) -or $code -le 0) { throw 'versionCode deve ser inteiro positivo de 64 bits.' }
        } finally { $doc.Dispose() }
        $m = ConvertFrom-Json -InputObject $json
        $row.versionCode=$m.versionCode; $row.versionName=$m.versionName; $row.apkUrl=$m.apkUrl
        if ($m.packageName -cne $spec.Package) { throw 'packageName incorreto.' }
        if ([string]::IsNullOrWhiteSpace($m.versionName) -or $m.versionName.Length -gt $spec.MaxVersion) { throw 'versionName invalido.' }
        if ($spec.Prefix -eq 'compras-v' -and $m.versionName -cnotmatch '^[a-zA-Z0-9._-]{1,32}$') { throw 'versionName incompativel com Compras.' }
        if ($m.sha256 -cnotmatch '^[a-fA-F0-9]{64}$') { throw 'SHA-256 invalido.' }
        if ($m.notes.Length -gt $spec.MaxNotes) { throw 'notes seria truncado pelo aplicativo.' }
        $uri = [uri]$m.apkUrl
        $expectedPath = '/netfirerm-afk/TCOTV-Updates/releases/download/' + $spec.Prefix + $m.versionName + '/' + $spec.Apk
        if (!$uri.IsAbsoluteUri -or $uri.Scheme -ne 'https' -or $uri.Host -ne 'github.com' -or !$uri.IsDefaultPort -or $uri.UserInfo -or $uri.Fragment -or $uri.Query -or $uri.AbsolutePath -cne $expectedPath) { throw 'URL fora do padrao oficial de distribuicao.' }
        if ($CheckUrls -or $VerifyApkHash) {
            # HTTP somente leitura; o HttpClient padrao nao envia credenciais.
            $client = [Net.Http.HttpClient]::new()
            $client.Timeout = [TimeSpan]::FromSeconds(120)
            $client.DefaultRequestHeaders.UserAgent.ParseAdd('TCOTV-LocalValidation/1.0')
            try {
                $method = if ($VerifyApkHash) { [Net.Http.HttpMethod]::Get } else { [Net.Http.HttpMethod]::Head }
                $request = [Net.Http.HttpRequestMessage]::new($method,$uri)
                $response = $client.SendAsync($request,[Net.Http.HttpCompletionOption]::ResponseHeadersRead).GetAwaiter().GetResult()
                try {
                    $row.httpStatus = [int]$response.StatusCode
                    if ($row.httpStatus -ne 200) { throw "APK respondeu HTTP $($row.httpStatus)." }
                    if ($response.RequestMessage.RequestUri.Scheme -ne 'https') { throw 'Destino final sem HTTPS.' }
                    $row.apkBytes = $response.Content.Headers.ContentLength
                    if ($row.apkBytes -gt 150000000) { throw 'APK excede limite dos aplicativos.' }
                    if ($VerifyApkHash) {
                        $stream = $response.Content.ReadAsStreamAsync().GetAwaiter().GetResult()
                        $hasher = [Security.Cryptography.IncrementalHash]::CreateHash([Security.Cryptography.HashAlgorithmName]::SHA256)
                        try {
                            $buffer = [byte[]]::new(65536); [long]$total=0
                            while (($n=$stream.ReadAsync($buffer,0,$buffer.Length).GetAwaiter().GetResult()) -gt 0) {
                                $total += $n
                                if ($total -gt 150000000) { throw 'APK excede limite de bytes.' }
                                $hasher.AppendData($buffer,0,$n)
                            }
                            $actual = [Convert]::ToHexString($hasher.GetHashAndReset()).ToLowerInvariant()
                            $row.apkBytes=$total
                            if ($total -eq 0 -or $actual -ne $m.sha256.ToLowerInvariant()) { throw 'Conteudo do APK difere do SHA-256 declarado.' }
                            $row.apkHashVerified=$true
                        } finally { $stream.Dispose(); $hasher.Dispose() }
                    }
                } finally { $response.Dispose(); $request.Dispose() }
            } finally { $client.Dispose() }
        }
        $row.valid=$true
    } catch { $row.error=$_.Exception.Message }
    $results += [pscustomobject]$row
}
$report = [ordered]@{
    timestamp=(Get-Date -Format o); repository=$root; powershell=$PSVersionTable.PSVersion.ToString()
    checkUrls=[bool]($CheckUrls -or $VerifyApkHash); verifyApkHash=[bool]$VerifyApkHash
    scope='Manifestos locais; HTTP opcional. Certificados e metadados internos dos APKs nao verificados.'
    results=$results
}
$report | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath (Join-Path $run 'validation.json') -Encoding utf8
$results | Format-Table file,valid,versionCode,versionName,httpStatus,apkHashVerified,error -AutoSize
Write-Host "Relatorio preservado: $run"
if (@($results | Where-Object { !$_.valid }).Count) { exit 1 }
exit 0

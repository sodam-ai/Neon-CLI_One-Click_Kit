# selfcheck.ps1 - Neon CLI One-Click Kit : 자가진단
# 이 파일은 UTF-8 (BOM) 로 저장됩니다.
. (Join-Path $PSScriptRoot 'common.ps1')
Set-Utf8Console

function Show-Line {
    param([string]$Label, [bool]$Ok, [string]$Detail = '')
    $mark = if ($Ok) { '[ 정상 ]' } else { '[ 확인 ]' }
    $color = if ($Ok) { 'Green' } else { 'Yellow' }
    $line = '{0,-8} {1}' -f $mark, $Label
    if ($Detail) { $line = $line + '  -> ' + $Detail }
    Write-Host $line -ForegroundColor $color
}

Write-Host ''
Write-Host '======================================================'
Write-Host '   Neon CLI 자가진단 (무엇이 되고 안 되는지 확인)'
Write-Host '======================================================'
Write-Host ''

# 1) 인터넷 연결
$net = $false
try {
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    $r = Invoke-WebRequest -Uri 'https://neon.com' -UseBasicParsing -TimeoutSec 8
    if ($r.StatusCode -ge 200 -and $r.StatusCode -lt 500) { $net = $true }
} catch { $net = $false }
Show-Line '인터넷 연결' $net $(if ($net) { 'OK' } else { '인터넷이 안 되면 설치/로그인이 안 됩니다' })

# 2) Node.js / npm (없어도 됨 - 바이너리 방식이면 불필요)
$node = Get-NodeInfo
$nodeDetail = if ($node.HasNode) { 'v' + $node.Major + ($(if ($node.Ok) { ' (충분)' } else { ' (18 미만 - 바이너리 방식 권장)' })) } else { '없음 (바이너리 방식이면 필요 없음)' }
Show-Line 'Node.js' $node.HasNode $nodeDetail
Show-Line 'npm' $node.HasNpm $(if ($node.HasNpm) { 'OK' } else { '없음 (바이너리 방식이면 필요 없음)' })

# 3) neonctl 설치 여부 + 버전
$exe = Find-Neonctl
$ver = Get-NeonctlVersion
Show-Line 'neonctl 설치' ([bool]$exe) $(if ($exe) { $exe } else { '아직 안 됨 -> INSTALL.bat 실행' })
if ($ver) { Show-Line 'neonctl 버전' $true ('v' + $ver) }

# 4) 설치 방법 기록
$method = Read-MarkerMethod
Show-Line '설치 방법 기록' ([bool]$method) $(if ($method) { $method } else { '기록 없음 (이전 설치가 아닐 수 있음)' })

# 5) 로그인 여부
$login = Test-NeonLoggedIn
Show-Line '로그인(이 PC)' $login $(if ($login) { 'OK' } else { '아직 안 됨 -> RUN.bat 의 3) 로그인' })

# 6) Claude Code 연결 도구(claude) 존재 여부 (AI 연동용 - 선택)
$claude = Test-CommandExists 'claude'
Show-Line 'Claude Code(claude)' $claude $(if ($claude) { 'AI 연동(11번) 사용 가능' } else { '없음 (AI 연동을 안 쓰면 무관)' })

Write-Host ''
Write-Host '------------------------------------------------------'
Write-Host '처방(무엇을 하면 되나요?)'
if (-not $exe) {
    Write-Host '  -> 아직 설치 전입니다. INSTALL.bat 을 더블클릭하세요.'
} elseif (-not $login) {
    Write-Host '  -> 설치는 됐어요. RUN.bat 을 열고 3) 로그인 을 누르세요.'
} else {
    Write-Host '  -> 설치와 로그인 모두 정상입니다! RUN.bat 에서 6) 프로젝트 목록 등을 써보세요.'
}
if (-not $net) {
    Write-Host '  -> 인터넷 연결을 먼저 확인하세요. (와이파이/랜선)'
}
Write-Host '------------------------------------------------------'

# 7) 진단 결과를 파일로도 저장 -> 막혔을 때 콘솔을 옮겨 적지 말고 이 파일만 보내면 됩니다.
$report = @()
$report += '=== Neon CLI 키트 자가진단 결과 ==='
$report += ('생성 시각 : ' + (Get-Date))
$report += ('Windows   : ' + [System.Environment]::OSVersion.VersionString)
$report += ('PowerShell: ' + $PSVersionTable.PSVersion.ToString())
$report += ''
$report += ('인터넷 연결 : ' + $(if ($net) { 'OK' } else { '안 됨' }))
$report += ('Node.js     : ' + $(if ($node.HasNode) { 'v' + $node.Major } else { '없음' }))
$report += ('npm         : ' + $(if ($node.HasNpm) { '있음' } else { '없음' }))
$report += ('neonctl     : ' + $(if ($exe) { $exe } else { '없음' }))
$report += ('버전        : ' + $(if ($ver) { $ver } else { '미상' }))
$report += ('설치 방법   : ' + $(if ($method) { $method } else { '기록 없음' }))
$report += ('로그인      : ' + $(if ($login) { '됨' } else { '안 됨' }))
$report += ('Claude Code : ' + $(if ($claude) { '있음' } else { '없음' }))

$savePath = $null
foreach ($dir in @([Environment]::GetFolderPath('Desktop'), (Get-KitDataDir), $env:TEMP)) {
    if ($dir -and (Test-Path $dir)) {
        try {
            $p = Join-Path $dir 'Neon키트_진단결과.txt'
            Set-Content -Path $p -Value $report -Encoding UTF8 -ErrorAction Stop
            $savePath = $p
            break
        } catch { }
    }
}
Write-Host ''
if ($savePath) {
    Write-Host '진단 결과를 파일로 저장했어요. 문제가 생겨 도움을 요청할 땐 이 파일을 그대로 보내 주세요:' -ForegroundColor Cyan
    Write-Host ('  ' + $savePath)
}
Write-Host '------------------------------------------------------'
Pause-Enter
exit 0

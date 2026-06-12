# install.ps1 - Neon CLI One-Click Kit : 설치
# 이 파일은 UTF-8 (BOM) 로 저장됩니다.
. (Join-Path $PSScriptRoot 'common.ps1')
Set-Utf8Console

Write-Host ''
Write-Host '======================================================'
Write-Host '   Neon CLI 원클릭 설치'
Write-Host '======================================================'
Write-Host ''
Write-Host 'Neon = 인터넷에 있는 무료 데이터베이스(Postgres) 서비스이고,'
Write-Host 'Neon CLI(neonctl) = 그걸 명령으로 다루는 작은 도구예요.'
Write-Host ''

# 0) 이미 설치되어 있는지 확인
$existing = Find-Neonctl
if ($existing) {
    $ver = Get-NeonctlVersion
    Write-Host "이미 'neonctl' 이 설치되어 있습니다:" -ForegroundColor Green
    Write-Host ("  위치: " + $existing)
    if ($ver) { Write-Host ("  버전: " + $ver) }
    Write-Host ''
    Write-Host '최신으로 올리려면 RUN.bat 을 열고 14) 최신 업데이트 를 사용하세요.'
    Pause-Enter
    exit 0
}

# 1) 설치 방법 결정: Node.js(18+)+npm 이 있으면 npm, 없으면 독립 실행 파일(.exe)
$node = Get-NodeInfo
Write-Host ('설치 환경 확인: Node.js ' + ($(if ($node.HasNode) { 'v' + $node.Major + ' 있음' } else { '없음' })) + ', npm ' + ($(if ($node.HasNpm) { '있음' } else { '없음' })))
Write-Host ''
Write-Host '다운로드와 설치에 1~2분 정도 걸릴 수 있어요.'
Write-Host '진행 중에는 이 창을 닫지 말고 잠시 기다려 주세요.'
Write-Host ''

$usedMethod = $null
$installPath = $null

if ($node.Ok) {
    # --- 방법 A: npm 으로 전역 설치 (장점: 나중에 'npm update' 로 갱신이 쉬움) ---
    Write-Host 'Node.js 가 있어 npm 으로 설치합니다... (npm i -g neonctl)'
    try {
        & cmd /c 'npm i -g neonctl'
    } catch {
        Write-Host ('  npm 설치 중 오류: ' + $_.Exception.Message) -ForegroundColor Yellow
    }
    Start-Sleep -Seconds 2
    if (Find-Neonctl) { $usedMethod = 'npm' }
}

if (-not $usedMethod) {
    # --- 방법 B: 독립 실행 파일(.exe) 직접 내려받기 (장점: Node 가 전혀 필요 없음) ---
    if ($node.HasNode -and -not $node.Ok) {
        Write-Host ('Node.js 버전이 낮아(현재 v' + $node.Major + ', 18 이상 필요) 독립 실행 파일 방식으로 설치합니다.') -ForegroundColor Yellow
    } elseif (-not $node.HasNode) {
        Write-Host 'Node.js 가 없어 독립 실행 파일(.exe) 방식으로 설치합니다. (Node 설치가 필요 없는 가장 간단한 방법)'
    } else {
        Write-Host 'npm 설치가 안 되어 독립 실행 파일(.exe) 방식으로 다시 시도합니다.' -ForegroundColor Yellow
    }

    $binDir = Get-KitBinDir
    $exePath = Join-Path $binDir 'neonctl.exe'
    $url = 'https://github.com/neondatabase/neonctl/releases/latest/download/neonctl-win-x64.exe'
    Write-Host ('내려받는 중: ' + $url)
    Write-Host '(파일이 조금 큽니다. 진행 막대가 없어도 멈춘 게 아니니 잠시만 기다려 주세요.)'
    try {
        $ProgressPreference = 'SilentlyContinue'   # PS 5.1 에서 진행막대가 다운로드를 크게 느리게 함 -> 끔(체감 속도 대폭 향상)
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        Invoke-WebRequest -Uri $url -OutFile $exePath -UseBasicParsing
    } catch {
        Write-Host ('  다운로드 오류: ' + $_.Exception.Message) -ForegroundColor Red
    }
    if (Test-Path $exePath) {
        # Windows 의 '인터넷에서 받은 파일' 차단 표식(MOTW) 제거 -> SmartScreen/Defender 경고를 줄입니다.
        try { Unblock-File -LiteralPath $exePath } catch {}
        # 키트 bin 폴더를 사용자 PATH 에 추가 -> 어디서든 'neonctl' 로 실행 가능
        Add-ToUserPath $binDir
        Start-Sleep -Seconds 1
        if (Find-Neonctl) { $usedMethod = 'binary'; $installPath = $binDir }
    }
}

# 2) 결과 확인 + 기록
Write-Host ''
$found = Find-Neonctl
if ($found) {
    Write-MarkerMethod $usedMethod
    if ($usedMethod -eq 'binary' -and $installPath) { Write-MarkerPath $installPath }
    $ver = Get-NeonctlVersion
    Write-Host '설치 완료!' -ForegroundColor Green
    Write-Host ("  위치: " + $found)
    if ($ver) { Write-Host ("  버전: " + $ver) }
    Write-Host ("  설치 방법: " + $usedMethod)
    Write-Host ''
    Write-Host ''
    Write-Host '================ 설치가 끝났습니다! (성공) ================' -ForegroundColor Green
    Write-Host '다음 단계:'
    Write-Host '  1) 이 창은 닫아도 됩니다. (맨 아래에서 Enter 를 누르면 닫혀요)'
    Write-Host '  2) RUN.bat 을 더블클릭해서 메뉴를 엽니다.'
    Write-Host '  3) 메뉴에서 3) 로그인 을 눌러 브라우저에서 Neon 계정으로 로그인합니다.'
    Write-Host '     (계정이 없으면 로그인 화면에서 무료로 바로 만들 수 있어요.)'
    $code = 0
} else {
    Write-Host '설치를 이 창에서 확인하지 못했습니다.' -ForegroundColor Yellow
    Write-Host ''
    Write-Host '먼저: 이 창을 닫고 RUN.bat 을 새로 실행해 2) 설치/상태 확인 을 눌러보세요.'
    Write-Host '      (설치는 됐지만 이 창이 PATH 변경을 아직 모를 수 있습니다.)'
    Write-Host '그래도 안 되면: 이 화면을 캡처해서 도움을 요청하세요.'
    Write-Host '             또는 자가진단.bat 을 실행해 무엇이 빠졌는지 확인하세요.'
    $code = 1
}

Pause-Enter
exit $code

# uninstall.ps1 - Neon CLI One-Click Kit : 제거(안전한 완전 제거)
# 이 파일은 UTF-8 (BOM) 로 저장됩니다.
. (Join-Path $PSScriptRoot 'common.ps1')
Set-Utf8Console

Write-Host ''
Write-Host '======================================================'
Write-Host '   Neon CLI 원클릭 제거'
Write-Host '======================================================'
Write-Host ''
Write-Host '이 작업은 "이 컴퓨터에 깔린 neonctl 도구"만 지웁니다.'
Write-Host '인터넷(클라우드)에 있는 실제 데이터베이스/프로젝트는 절대 건드리지 않습니다.' -ForegroundColor Green
Write-Host ''

$method = Read-MarkerMethod
$exe = Find-Neonctl

if (-not $exe -and -not $method) {
    Write-Host '설치 흔적을 찾지 못했습니다. 이미 제거되었을 수 있습니다.' -ForegroundColor Yellow
    Pause-Enter
    exit 0
}

$methodLabel = if ($method) { $method } else { '알 수 없음' }
Write-Host ("설치 방법 기록: " + $methodLabel)
if ($exe) { Write-Host ("현재 위치: " + $exe) }
Write-Host ''
$go = (Read-Host '정말 도구를 제거할까요? 제거하려면 yes 를 입력하세요').Trim().ToLower()
if ($go -ne 'yes') {
    Write-Host '취소했습니다.'
    Pause-Enter
    exit 0
}
Write-Host ''

$removed = $false

# 1) npm 으로 설치했으면 npm 으로 깔끔하게 제거
if ($method -eq 'npm' -and (Test-CommandExists 'npm')) {
    Write-Host 'npm 으로 제거합니다... (npm uninstall -g neonctl)'
    try { & cmd /c 'npm uninstall -g neonctl' } catch { Write-Host ('오류: ' + $_.Exception.Message) -ForegroundColor Yellow }
    Start-Sleep -Seconds 2
    if (-not (Find-Neonctl)) { $removed = $true }
}

# 2) 바이너리 설치였거나 위 제거가 안 됐으면 -> 키트 폴더를 안전하게 삭제
if (-not $removed) {
    $recorded = Read-MarkerPath
    $binDir = Get-KitBinDir
    # 지울 폴더 결정: 기록된 경로 우선, 없으면 키트 bin 폴더
    $dir = $null
    if ($recorded -and (Test-Path (Join-Path $recorded 'neonctl.exe'))) {
        $dir = $recorded
    } elseif (Test-Path (Join-Path $binDir 'neonctl.exe')) {
        $dir = $binDir
    }

    if ($dir) {
        # 2차 안전망: 드라이브 루트/Windows 폴더가 아니고 'neon' 포함 + 경로 길이 확인
        $isRoot = ($dir -match '(?i)^[A-Za-z]:\\?$')
        $isWin  = ($dir -match '(?i)\\Windows($|\\)')
        $safe = ($dir -match '(?i)neon') -and (-not $isRoot) -and (-not $isWin) -and ($dir.Length -gt 10)
        if ($safe) {
            Write-Host ("삭제 대상 폴더: " + $dir)
            Write-Host '삭제하는 중...'
            try {
                Get-Process -Name 'neonctl' -ErrorAction SilentlyContinue | ForEach-Object { try { $_.Kill() } catch {} }
                Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction Stop
                Remove-FromUserPath $dir
                $removed = $true
            } catch {
                Write-Host ("삭제 중 오류: " + $_.Exception.Message) -ForegroundColor Red
            }
        } else {
            Write-Host ("안전 검사를 통과하지 못해 자동 삭제하지 않습니다: " + $dir) -ForegroundColor Yellow
            Write-Host '직접 확인 후 수동으로 삭제하세요.'
        }
    } elseif ($method -eq 'npm') {
        Write-Host "npm 전역 패키지는 제거를 시도했습니다. 'neonctl' 이 아직 보이면 새 창에서 다시 확인하세요."
    } else {
        Write-Host "neonctl 실행 파일을 찾지 못해 폴더 삭제는 건너뜁니다."
    }
}

# 3) 별도 확인: 로그인/설정 정보까지 완전히 지울지 (완전 제거)
Write-Host ''
$cfg = Get-NeonConfigDir
if (Test-Path $cfg) {
    Write-Host '추가: 이 컴퓨터에 저장된 Neon 로그인/설정 정보가 남아 있습니다.'
    Write-Host ('  위치: ' + $cfg)
    Write-Host '이것까지 지우면 "완전 제거"가 됩니다. (클라우드 데이터와는 무관)'
    $delCfg = (Read-Host ' 로그인/설정 정보도 지울까요? 지우려면 yes 입력').Trim().ToLower()
    if ($delCfg -eq 'yes') {
        try {
            Remove-Item -LiteralPath $cfg -Recurse -Force -ErrorAction Stop
            Write-Host '로그인/설정 정보까지 삭제했습니다.' -ForegroundColor Green
        } catch {
            Write-Host ('설정 삭제 중 오류: ' + $_.Exception.Message) -ForegroundColor Red
        }
    } else {
        Write-Host '로그인/설정 정보는 남겨 두었습니다. (나중에 같은 계정으로 바로 쓸 수 있어요.)'
    }
}

# 4) 키트가 만든 데이터 폴더(설치 기록 등) 정리
$kitData = Get-KitDataDir
$pathBackup = Join-Path $kitData 'path-backup.txt'

Write-Host ''
if ($removed) {
    Write-Host '제거 완료!' -ForegroundColor Green
} else {
    Write-Host '완전히 제거되지 않았을 수 있습니다. 위 안내를 확인하세요.' -ForegroundColor Yellow
}
Write-Host ''
Write-Host '참고:'
Write-Host '  - 인터넷(클라우드)의 실제 데이터베이스/프로젝트는 그대로 있습니다.'
Write-Host '    (지우려면 17) 웹 콘솔 또는 https://console.neon.tech 에서 직접 하세요.)'
if (Test-Path $pathBackup) {
    Write-Host ('  - PATH 를 바꿨다면 원래 값은 여기에 백업돼 있습니다: ' + $pathBackup)
}
Write-Host ('  - 키트 기록 폴더: ' + $kitData + '  (남겨둬도 무방, 직접 지워도 됩니다.)')
Pause-Enter
exit 0

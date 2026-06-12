# welcome.ps1 - Neon CLI One-Click Kit : 시작하기(단일 출입구 허브)
# 이 파일은 UTF-8 (BOM) 로 저장됩니다.
. (Join-Path $PSScriptRoot 'common.ps1')
Set-Utf8Console

function Invoke-Script {
    param([string]$Name)
    $path = Join-Path $PSScriptRoot $Name
    if (Test-Path $path) {
        & $path
    } else {
        Write-Host ("파일을 찾을 수 없습니다: " + $Name) -ForegroundColor Red
        Write-Host '키트 폴더 안의 lib 폴더가 통째로 있는지 확인하세요.'
        Pause-Enter
    }
}

:hub while ($true) {
    Clear-Host
    Write-Host '======================================================'
    Write-Host '   Neon CLI 원클릭 키트 - 시작하기'
    Write-Host '======================================================'
    $exe = Find-Neonctl
    if ($exe) {
        $ver = Get-NeonctlVersion
        $login = if (Test-NeonLoggedIn) { '로그인 됨' } else { '로그인 안 됨' }
        Write-Host ("   상태: 설치됨 " + $(if ($ver) { 'v' + $ver } else { '' }) + '  |  ' + $login) -ForegroundColor Green
    } else {
        Write-Host '   상태: 아직 설치 안 됨 (먼저 1번을 누르세요)' -ForegroundColor Yellow
    }
    Write-Host '------------------------------------------------------'
    if (-not $exe) { $hubHint = '지금 추천:  1) 설치하기' }
    elseif (-not (Test-NeonLoggedIn)) { $hubHint = '지금 추천:  2) 사용하기 -> 3) 로그인' }
    else { $hubHint = '지금 추천:  2) 사용하기 (로그인 완료 - 마음껏 쓰세요)' }
    Write-Host ('   ' + $hubHint) -ForegroundColor Cyan
    Write-Host '   (처음이면 5) 쉬운 설명 부터 보셔도 좋아요)'
    Write-Host ''
    Write-Host '    1) 설치하기            (도구를 이 컴퓨터에 깝니다)'
    Write-Host '    2) 사용하기 (메뉴 열기) (로그인/프로젝트/DB/AI 연동)'
    Write-Host '    3) 자가진단            (무엇이 되고 안 되는지 점검)'
    Write-Host '    4) 제거하기            (안전하게 완전 삭제)'
    Write-Host '    5) 쉬운 설명           (이게 다 뭔가요?)'
    Write-Host '    0) 종료'
    Write-Host '======================================================'
    $sel = (Read-Host ' 번호를 입력하고 Enter').Trim()

    switch ($sel) {
        '1' { Invoke-Script 'install.ps1' }
        '2' { Invoke-Script 'menu.ps1' }
        '3' { Invoke-Script 'selfcheck.ps1' }
        '4' { Invoke-Script 'uninstall.ps1' }
        '5' {
            Write-Host ''
            Write-Host '== 이게 다 뭔가요? =='
            Write-Host 'Neon = 인터넷에 자료를 저장하는 무료 데이터베이스 서비스.'
            Write-Host 'neonctl = 그것을 명령으로 다루는 작은 도구(이 키트가 설치).'
            Write-Host ''
            Write-Host '이 키트로 할 수 있는 것:'
            Write-Host '  - 설치/제거를 더블클릭으로 (터미널 몰라도 됨)'
            Write-Host '  - 브라우저 로그인, 프로젝트/데이터베이스 보기'
            Write-Host '  - Claude Code 같은 AI 도구와 연결(MCP)'
            Write-Host ''
            Write-Host '안전: 이 키트의 사용 메뉴에는 "삭제" 같은 위험 기능을 넣지 않았어요.'
            Write-Host '      도구 제거는 4번이 따로, yes 를 물어본 뒤에만 합니다.'
            Pause-Enter
        }
        '0' { break hub }
        default { Write-Host '잘못된 입력입니다.'; Pause-Enter }
    }
}

Write-Host ''
Write-Host '시작하기를 종료했습니다.'
exit 0

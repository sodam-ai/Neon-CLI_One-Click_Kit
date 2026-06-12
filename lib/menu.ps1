# menu.ps1 - Neon CLI One-Click Kit : 메뉴(RUN)
# 이 파일은 UTF-8 (BOM) 로 저장됩니다.
. (Join-Path $PSScriptRoot 'common.ps1')
Set-Utf8Console

function Invoke-Neon {
    # neonctl 을 실행하면서, 무엇을 실행하는지 먼저 보여줍니다.
    param([string[]]$ArgList)
    $exe = Find-Neonctl
    if (-not $exe) {
        Write-Host "'neonctl' 을 찾을 수 없습니다. 먼저 INSTALL.bat 을 실행하세요." -ForegroundColor Red
        return
    }
    Write-Host (">> neonctl " + ($ArgList -join ' ')) -ForegroundColor DarkGray
    try { & $exe @ArgList } catch { Write-Host ('실행 오류: ' + $_.Exception.Message) -ForegroundColor Red }
}

function Read-ProjectId {
    # 프로젝트 ID 를 입력받습니다. (6번 목록의 'Id' 칸 값을 복사해 붙여넣기)
    Write-Host '먼저 6) 프로젝트 목록 에서 Id 값을 확인해 복사해 두면 편해요.'
    $id = (Read-Host ' 프로젝트 Id (모르면 그냥 Enter)').Trim()
    if (-not $id) {
        Write-Host '  (Id 없이 진행합니다. 프로젝트가 여러 개면 오류가 날 수 있어요 -> 그때는 6번에서 Id 복사 후 다시.)' -ForegroundColor DarkGray
    }
    return $id
}

# 메뉴를 다시 그릴 때마다 neonctl --version 을 실행하면 느려서, 버전은 한 번만 계산해 캐시합니다.
$script:verCached = $false
$script:verValue = $null
function Get-CachedVersion {
    if (-not $script:verCached) {
        $script:verValue = Get-NeonctlVersion
        $script:verCached = $true
    }
    return $script:verValue
}
function Reset-VersionCache { $script:verCached = $false }

function Show-StatusLine {
    $exe = Find-Neonctl
    if (-not $exe) { return '설치 안 됨  (먼저 INSTALL.bat 실행)' }
    $ver = Get-CachedVersion
    $verText = if ($ver) { 'v' + $ver } else { '설치됨' }
    $login = if (Test-NeonLoggedIn) { '로그인: 됨' } else { '로그인: 안 됨' }
    return ($verText + '   |   ' + $login)
}

function Get-NextStepHint {
    # 지금 상태에서 무엇을 누르면 좋은지 한 줄로 안내합니다.
    if (-not (Find-Neonctl)) { return '지금 추천:  2) 를 눌러 설치부터 하세요.' }
    if (-not (Test-NeonLoggedIn)) { return '지금 추천:  3) 로그인 을 먼저 하세요.' }
    return '지금 추천:  6) 내 프로젝트 목록 부터 구경해 보세요.'
}

function Invoke-NeonLogin {
    # 로그인(OAuth)을 백그라운드로 실행하면서 '인증 주소(URL)'를 가로채,
    # 화면에 크게 보여주고 + 우리가 직접 브라우저를 엽니다.
    # (neonctl 이 URL 을 stderr 로만 내보내 화면에 안 보이거나, 브라우저 자동열기가
    #  실패하는 환경 문제를 우회 — 이게 '아무것도 안 열림' 의 실제 해결책입니다.)
    $exe = Find-Neonctl
    if (-not $exe) {
        Write-Host "'neonctl' 을 찾을 수 없습니다. 먼저 INSTALL.bat 을 실행하세요." -ForegroundColor Red
        return
    }

    # 로그인을 '백그라운드 작업'으로 실행하고 모든 출력을 로그 파일로 모읍니다.
    # (Start-Job + *> 는 인증 주소를 확실히 잡아내고, Stop-Job 이 로그인 프로세스를
    #  깨끗이 종료해 포트 점유(orphan)를 남기지 않음 — 실측으로 확인됨.)
    $log = Join-Path $env:TEMP ('neon_auth_' + $PID + '.log')
    if (Test-Path $log) { Remove-Item $log -Force -ErrorAction SilentlyContinue }

    Write-Host '로그인 준비 중... (인증 주소를 가져오는 데 몇 초 걸려요)'
    $job = Start-Job -ScriptBlock { param($e, $f) & $e auth *> $f } -ArgumentList $exe, $log

    # 인증 주소(URL) 대기 (최대 ~24초)
    $url = $null
    for ($i = 0; $i -lt 30; $i++) {
        Start-Sleep -Milliseconds 800
        $txt = if (Test-Path $log) { [string](Get-Content $log -Raw -ErrorAction SilentlyContinue) } else { '' }
        if ($txt -match 'Auth Url:\s*(https?://\S+)') { $url = $Matches[1].Trim(); break }
        if ($txt -match '(https?://oauth2\.neon\.tech/\S+)') { $url = $Matches[1].Trim(); break }
        if ($job.State -ne 'Running') { break }
    }

    if ($url) {
        Write-Host ''
        Write-Host '================== 로그인 주소 ==================' -ForegroundColor Cyan
        Write-Host $url
        Write-Host '================================================='
        Write-Host '브라우저를 자동으로 엽니다. 안 열리면 위 주소 전체를 복사해 브라우저 주소창에 붙여넣으세요.' -ForegroundColor Cyan
        try { Start-Process $url } catch { Write-Host '(자동 열기 실패 - 위 주소를 직접 여세요.)' -ForegroundColor Yellow }
        Write-Host ''
        Write-Host '브라우저에서 Neon 로그인을 끝내면 이 창이 자동으로 알아챕니다. (기다리는 중... 최대 4분)'
        $waited = 0
        while ($waited -lt 240) {
            if (Test-NeonLoggedIn) { break }
            if ($job.State -ne 'Running') { break }
            Start-Sleep -Seconds 2; $waited += 2
        }
    } else {
        Write-Host '인증 주소를 가져오지 못했습니다.' -ForegroundColor Yellow
        Write-Host '잠시 후 다시 3) 을 누르거나, 17) 웹 콘솔 열기 로 먼저 로그인해 보세요.'
    }

    # 정리: Stop-Job 이 로그인 프로세스(node)를 깨끗이 종료 (orphan/포트 점유 없음 - 실측 확인).
    try { Stop-Job $job -ErrorAction SilentlyContinue } catch { }
    try { Remove-Job $job -Force -ErrorAction SilentlyContinue } catch { }
    if (Test-Path $log) { Remove-Item $log -Force -ErrorAction SilentlyContinue }

    if (Test-NeonLoggedIn) {
        Write-Host ''
        Write-Host '로그인 성공! 다음은 6) 내 프로젝트 목록 을 눌러보세요.' -ForegroundColor Green
    } else {
        Write-Host ''
        Write-Host '아직 로그인이 확인되지 않았어요. 브라우저에서 로그인을 끝까지 마쳤는지 확인하고, 3) 을 다시 눌러 주세요.' -ForegroundColor Yellow
    }
}

# 처음 사용자가 INSTALL 없이 RUN 을 먼저 연 경우: 설치가 안 돼 있으면 바로 설치를 안내합니다.
if (-not (Find-Neonctl)) {
    Clear-Host
    Write-Host '======================================================'
    Write-Host '   아직 Neon CLI 가 설치되어 있지 않습니다'
    Write-Host '======================================================'
    Write-Host ''
    Write-Host '이 메뉴를 쓰려면 먼저 설치가 필요해요. (보통 1~2분)'
    $go = (Read-Host ' 지금 바로 설치할까요? (Y/n)').Trim().ToLower()
    if ($go -ne 'n') {
        $inst = Join-Path $PSScriptRoot 'install.ps1'
        if (Test-Path $inst) { & $inst } else { Write-Host 'install.ps1 을 찾을 수 없습니다.' -ForegroundColor Red; Pause-Enter }
        Reset-VersionCache
    } else {
        Write-Host '알겠습니다. 메뉴에서 2) 를 눌러 언제든 설치할 수 있어요.'
        Start-Sleep -Seconds 1
    }
}

:menu while ($true) {
    Clear-Host
    Write-Host '======================================================'
    Write-Host '   Neon CLI 원클릭 메뉴'
    Write-Host '======================================================'
    Write-Host ("   상태: " + (Show-StatusLine))
    Write-Host '------------------------------------------------------'
    Write-Host '  [시작]'
    Write-Host '    1) 쉬운 설명 (이게 다 뭔가요?)'
    Write-Host '    2) 설치 / 상태 확인'
    Write-Host '  [로그인]'
    Write-Host '    3) 로그인 (브라우저로 Neon 계정 연결)'
    Write-Host '    4) 로그아웃 (이 컴퓨터의 로그인 정보 지우기)'
    Write-Host '    5) 내 계정 정보 보기'
    Write-Host '  [프로젝트 / 데이터베이스]'
    Write-Host '    6) 내 프로젝트 목록 보기'
    Write-Host '    7) 새 프로젝트 만들기'
    Write-Host '    8) 브랜치 목록 보기'
    Write-Host '    9) 데이터베이스 목록 보기'
    Write-Host '   10) 연결 문자열(접속 주소) 가져오기'
    Write-Host '  [AI 연동]'
    Write-Host '   11) Neon 을 Claude Code 에 연결 (MCP)'
    Write-Host '   12) 빠른 자동 설정 (로그인+키+Claude 설정 한 번에)'
    Write-Host '  [관리]'
    Write-Host '   13) 버전 확인'
    Write-Host '   14) 최신으로 업데이트'
    Write-Host '   15) 도움말 (개발자용, 영어)'
    Write-Host '   16) 명령 직접 입력 (고급)'
    Write-Host '   17) Neon 웹 콘솔 열기 (브라우저)'
    Write-Host '    0) 종료'
    Write-Host '======================================================'
    Write-Host ('   ' + (Get-NextStepHint)) -ForegroundColor Cyan
    Write-Host '   (처음이면 1) 쉬운 설명 부터 보셔도 좋아요)'
    $sel = (Read-Host ' 원하는 번호를 입력하고 Enter 를 누르세요').Trim()

    # 로그인이 필요한 기능(5~10)을 로그인 전에 누르면, 영어 오류 대신 친절히 안내합니다.
    if (($sel -in @('5','6','7','8','9','10')) -and -not (Test-NeonLoggedIn)) {
        Write-Host ''
        Write-Host '먼저 로그인이 필요해요. 3) 로그인 을 눌러 Neon 계정으로 로그인한 뒤 다시 시도하세요.' -ForegroundColor Yellow
        Pause-Enter
        continue
    }

    switch ($sel) {
        '1' {
            Write-Host ''
            Write-Host '== 이게 다 뭔가요? (쉬운 설명) =='
            Write-Host 'Neon = 인터넷에 저장되는 무료 데이터베이스(자료 보관함) 서비스입니다.'
            Write-Host 'neonctl = 그 보관함을 명령으로 다루는 작은 도구(이 키트가 설치한 것)입니다.'
            Write-Host ''
            Write-Host '이 메뉴에서 할 수 있는 일:'
            Write-Host '  3) 로그인   5) 내 계정 보기'
            Write-Host '  6) 내 프로젝트(보관함) 목록   7) 새 프로젝트 만들기'
            Write-Host '  8) 브랜치(자료의 복사본) 목록   9) 데이터베이스 목록'
            Write-Host '  10) 연결 문자열 = 다른 프로그램이 이 데이터베이스에 접속할 때 쓰는 주소'
            Write-Host '  11/12) Claude Code 같은 AI 도구와 연결'
            Write-Host ''
            Write-Host '안심하세요: 이 메뉴에는 무언가 "삭제"하는 위험한 기능을 넣지 않았습니다.'
            Write-Host '         (도구 자체를 지우는 것은 UNINSTALL.bat 이 따로, yes 를 물어본 뒤에만 합니다.)'
            Write-Host '처음이면 3) 로그인 부터 해보세요. 계정이 없으면 그 화면에서 무료로 만들 수 있어요.'
            Pause-Enter
        }
        '2' {
            $exe = Find-Neonctl
            if ($exe) {
                Write-Host '설치 정상 확인됨!' -ForegroundColor Green
                Write-Host ("위치: " + $exe)
                $ver = Get-NeonctlVersion
                if ($ver) { Write-Host ("버전: v" + $ver) }
                if (Test-NeonLoggedIn) {
                    Write-Host '로그인: 되어 있습니다.' -ForegroundColor Green
                } else {
                    Write-Host '로그인: 아직 안 했습니다. 3) 로그인 을 눌러 주세요.' -ForegroundColor Yellow
                }
            } else {
                Write-Host '설치되어 있지 않습니다. INSTALL.bat 을 먼저 실행하세요.' -ForegroundColor Red
            }
            Pause-Enter
        }
        '3' {
            Write-Host '브라우저에서 Neon 계정으로 로그인(또는 무료 가입)합니다.'
            Write-Host '계정이 없으면 그 화면에서 무료로 바로 만들 수 있어요.'
            Write-Host ''
            Invoke-NeonLogin
            Pause-Enter
        }
        '4' {
            $cred = Join-Path (Get-NeonConfigDir) 'credentials.json'
            if (-not (Test-Path $cred)) {
                Write-Host '이미 로그아웃 상태입니다. (저장된 로그인 정보가 없어요.)'
            } else {
                Write-Host '이 컴퓨터에 저장된 Neon 로그인 정보를 지웁니다.'
                Write-Host '(클라우드의 데이터는 그대로이고, 다음에 다시 3) 로그인 하면 됩니다.)'
                $ok = (Read-Host ' 로그아웃할까요? (y/N)').Trim().ToLower()
                if ($ok -eq 'y') {
                    try {
                        Remove-Item -LiteralPath $cred -Force -ErrorAction Stop
                        Write-Host '로그아웃 완료. 로그인 정보를 지웠습니다.' -ForegroundColor Green
                    } catch {
                        Write-Host ('지우는 중 오류: ' + $_.Exception.Message) -ForegroundColor Red
                    }
                } else { Write-Host '취소했습니다.' }
            }
            Pause-Enter
        }
        '5' { Invoke-Neon @('me'); Pause-Enter }
        '6' {
            Write-Host '아래 표의 "Id" 칸이 각 프로젝트의 고유번호예요. (8/9/10 에서 입력할 때 씁니다)'
            Invoke-Neon @('projects','list')
            Pause-Enter
        }
        '7' {
            $name = (Read-Host ' 새 프로젝트(보관함) 이름 (그냥 Enter 치면 자동 이름)').Trim()
            if ($name) { Invoke-Neon @('projects','create','--name',$name) }
            else { Invoke-Neon @('projects','create') }
            Write-Host ''
            Write-Host '잘 만들어졌다면 6) 목록 에 보이고, 10) 으로 접속 주소를 받을 수 있어요.'
            Pause-Enter
        }
        '8' {
            $projId = Read-ProjectId
            if ($projId) { Invoke-Neon @('branches','list','--project-id',$projId) }
            else { Invoke-Neon @('branches','list') }
            Pause-Enter
        }
        '9' {
            $projId = Read-ProjectId
            if ($projId) { Invoke-Neon @('databases','list','--project-id',$projId) }
            else { Invoke-Neon @('databases','list') }
            Pause-Enter
        }
        '10' {
            Write-Host '연결 문자열 = 다른 프로그램/앱이 이 데이터베이스에 접속할 때 붙여넣는 주소예요.'
            Write-Host '주의: 이 주소에는 비밀번호가 들어 있으니 아무 데나 올리지 마세요.' -ForegroundColor Yellow
            $projId = Read-ProjectId
            if ($projId) { Invoke-Neon @('connection-string','--project-id',$projId) }
            else { Invoke-Neon @('connection-string') }
            Pause-Enter
        }
        '11' {
            Write-Host 'Neon 을 Claude Code 에 "MCP" 로 연결합니다. (AI 가 Neon 을 직접 다룰 수 있게 됨)'
            if (Test-CommandExists 'claude') {
                Write-Host '아래 명령을 실행합니다:'
                Write-Host '  claude mcp add --transport http neon https://mcp.neon.tech/mcp' -ForegroundColor DarkGray
                try {
                    & claude mcp add --transport http neon https://mcp.neon.tech/mcp
                    Write-Host ''
                    Write-Host '완료! 다음에 Claude Code 를 켜면 Neon 에 대한 OAuth 로그인 창이 한 번 뜹니다.' -ForegroundColor Green
                } catch {
                    Write-Host ('실행 오류: ' + $_.Exception.Message) -ForegroundColor Red
                }
            } else {
                Write-Host 'Claude Code(claude 명령)를 찾지 못했습니다.' -ForegroundColor Yellow
                Write-Host '먼저 Claude Code 가 설치돼 있어야 합니다. 설치돼 있다면, 아래를 직접 복사해 실행하세요:'
                Write-Host '  claude mcp add --transport http neon https://mcp.neon.tech/mcp'
                Write-Host ''
                Write-Host 'Cursor / Windsurf / Cline / Zed 등 다른 도구 연결 안내:'
                Write-Host '  https://neon.com/docs/ai/connect-mcp-clients-to-neon'
            }
            Pause-Enter
        }
        '12' {
            Write-Host '빠른 자동 설정: 로그인 + API 키 만들기 + Claude Code 설정을 한 번에 합니다.'
            Write-Host '(이 기능은 Node.js 가 있어야 동작합니다.)'
            $node = Get-NodeInfo
            if (-not $node.HasNode) {
                Write-Host 'Node.js 가 없어 이 기능은 쓸 수 없습니다.' -ForegroundColor Yellow
                Write-Host '대신 11) 로 Claude Code 연결, 3) 으로 로그인 을 따로 하시면 됩니다.'
            } else {
                Write-Host '주의: 이 기능은 "지금 이 폴더"를 기준으로 설정 파일을 만들 수 있습니다.' -ForegroundColor Yellow
                Write-Host '      원래는 "내 프로젝트 폴더"에서 쓰는 고급 기능이에요.'
                Write-Host '      단순히 로그인만 원하면 3) 로그인, AI 연결만 원하면 11) 을 쓰세요.'
                Write-Host '아래 명령을 실행합니다:'
                Write-Host '  npx neonctl@latest init' -ForegroundColor DarkGray
                $ok = (Read-Host ' 그래도 진행할까요? (y/N)').Trim().ToLower()
                if ($ok -eq 'y') {
                    try { & cmd /c 'npx -y neonctl@latest init' }
                    catch { Write-Host ('실행 오류: ' + $_.Exception.Message) -ForegroundColor Red }
                } else { Write-Host '취소했습니다.' }
            }
            Pause-Enter
        }
        '13' {
            $ver = Get-NeonctlVersion
            if ($ver) { Write-Host ("설치된 버전: v" + $ver) -ForegroundColor Green }
            else { Write-Host '버전을 확인하지 못했습니다. 설치 상태를 확인하세요(2번).' -ForegroundColor Yellow }
            Pause-Enter
        }
        '14' {
            $method = Read-MarkerMethod
            Write-Host ('현재 설치 방법: ' + $(if ($method) { $method } else { '알 수 없음' }))
            if ($method -eq 'npm') {
                Write-Host 'npm 으로 최신 버전으로 올립니다...'
                try { & cmd /c 'npm i -g neonctl@latest' } catch { Write-Host ('오류: ' + $_.Exception.Message) -ForegroundColor Red }
            } elseif ($method -eq 'binary') {
                $binDir = Get-KitBinDir
                $exePath = Join-Path $binDir 'neonctl.exe'
                $url = 'https://github.com/neondatabase/neonctl/releases/latest/download/neonctl-win-x64.exe'
                Write-Host '최신 독립 실행 파일(.exe)을 다시 내려받아 교체합니다...'
                try {
                    Get-Process -Name 'neonctl' -ErrorAction SilentlyContinue | ForEach-Object { try { $_.Kill() } catch {} }
                    $ProgressPreference = 'SilentlyContinue'   # PS 5.1 진행막대 끄기 -> 다운로드 체감 속도 향상
                    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
                    Invoke-WebRequest -Uri $url -OutFile $exePath -UseBasicParsing
                    try { Unblock-File -LiteralPath $exePath } catch {}   # 차단 표식(MOTW) 제거
                    Write-Host '교체 완료.' -ForegroundColor Green
                } catch { Write-Host ('오류: ' + $_.Exception.Message) -ForegroundColor Red }
            } else {
                Write-Host '설치 방법 기록이 없어 자동 업데이트를 건너뜁니다. INSTALL.bat 으로 재설치하면 됩니다.' -ForegroundColor Yellow
            }
            Reset-VersionCache
            $ver = Get-NeonctlVersion
            if ($ver) { Write-Host ("현재 버전: v" + $ver) }
            Pause-Enter
        }
        '15' { Invoke-Neon @('--help'); Pause-Enter }
        '16' {
            Write-Host '고급: neonctl 뒤에 붙일 내용을 직접 입력하세요. (예: projects list)'
            Write-Host '팁: 전체 명령이 궁금하면 15) 도움말 을 보세요.'
            $raw = (Read-Host ' neonctl').Trim()
            if ($raw) {
                $argList = $raw -split '\s+'
                Invoke-Neon $argList
            } else { Write-Host '취소했습니다.' }
            Pause-Enter
        }
        '17' {
            Write-Host 'Neon 웹 콘솔(인터넷 관리 화면)을 엽니다...'
            try {
                Start-Process 'https://console.neon.tech/app/projects'
                Write-Host '브라우저가 열렸습니다.' -ForegroundColor Green
            } catch {
                Write-Host '브라우저를 자동으로 못 열었습니다. 아래 주소를 직접 여세요:' -ForegroundColor Yellow
                Write-Host '   https://console.neon.tech/app/projects'
            }
            Pause-Enter
        }
        '0' { break menu }
        default { Write-Host '잘못된 입력입니다. 화면의 번호 중 하나를 입력하세요.'; Pause-Enter }
    }
}

Write-Host ''
Write-Host '메뉴를 종료했습니다.'
exit 0

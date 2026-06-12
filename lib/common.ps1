# common.ps1 - Neon CLI One-Click Kit : 공용 도우미(헬퍼)
# 이 파일은 UTF-8 (BOM) 로 저장됩니다. (한글이 깨지지 않도록)
# 다른 .ps1 들이 맨 위에서 이 파일을 불러와 함께 씁니다.

function Set-Utf8Console {
    # 콘솔(검은 창)에 한글이 제대로 보이도록 출력 인코딩을 UTF-8 로 맞춥니다.
    try {
        [Console]::OutputEncoding = [System.Text.Encoding]::UTF8
        $global:OutputEncoding = [System.Text.Encoding]::UTF8
    } catch { }
}

function Get-KitDataDir {
    # 설치 방법 기록 / PATH 백업 / (바이너리 설치 시) 실행파일을 둘 폴더
    $d = Join-Path $env:LOCALAPPDATA 'neon-cli-one-click-kit'
    if (-not (Test-Path $d)) { New-Item -ItemType Directory -Path $d -Force | Out-Null }
    return $d
}

function Get-KitBinDir {
    # 독립 실행 파일(neonctl.exe)을 둘 폴더
    $d = Join-Path (Get-KitDataDir) 'bin'
    if (-not (Test-Path $d)) { New-Item -ItemType Directory -Path $d -Force | Out-Null }
    return $d
}

function Get-NeonConfigDir {
    # Neon CLI 가 로그인 정보를 저장하는 폴더 (기본값: 홈\.config\neonctl)
    return (Join-Path $env:USERPROFILE '.config\neonctl')
}

function Update-SessionPath {
    # 설치 직후엔 현재 창의 PATH 에 새 경로가 아직 없을 수 있습니다.
    # 레지스트리(시스템+사용자)에서 최신 PATH 를 읽어 현재 세션에 반영합니다.
    $m = [System.Environment]::GetEnvironmentVariable('Path','Machine')
    $u = [System.Environment]::GetEnvironmentVariable('Path','User')
    $joined = @($m, $u) | Where-Object { $_ }
    $env:Path = ($joined -join ';')
}

function Test-CommandExists {
    param([string]$Name)
    return [bool](Get-Command $Name -ErrorAction SilentlyContinue)
}

function Find-Neonctl {
    # 'neonctl' 실행 파일의 전체 경로를 반환 (없으면 $null)
    Update-SessionPath
    $cmd = Get-Command neonctl -ErrorAction SilentlyContinue
    if ($cmd -and $cmd.Source) { return $cmd.Source }
    $w = & where.exe neonctl 2>$null | Select-Object -First 1
    if ($w) { return $w }
    # 이 키트가 바이너리로 설치한 경우 직접 확인
    $binExe = Join-Path (Get-KitBinDir) 'neonctl.exe'
    if (Test-Path $binExe) { return $binExe }
    return $null
}

function Get-NodeInfo {
    # Node.js / npm 설치 여부와 버전을 확인합니다.
    # 반환: @{ HasNode; HasNpm; Major; Ok }  (Ok = Node 18 이상 + npm 있음)
    $info = [ordered]@{ HasNode = $false; HasNpm = $false; Major = 0; Ok = $false }
    Update-SessionPath
    if (Test-CommandExists 'node') {
        $info.HasNode = $true
        try {
            $v = (& node --version) 2>$null   # 예: v20.11.0
            if ($v -match 'v?(\d+)\.') { $info.Major = [int]$Matches[1] }
        } catch { }
    }
    if (Test-CommandExists 'npm') { $info.HasNpm = $true }
    $info.Ok = ($info.HasNode -and $info.HasNpm -and ($info.Major -ge 18))
    return $info
}

function Get-NeonctlVersion {
    # 설치된 neonctl 의 버전 문자열 반환 (없거나 실패/지연되면 $null)
    # 중요: neonctl 실행은 부르는 창의 stdin(콘솔/파이프) 상태에 따라 멈출 수 있습니다.
    #       그래서 stdin 과 분리된 백그라운드 작업 + 하드 타임아웃(8초)으로 실행해
    #       설치/메뉴/자가진단 어디서도 '절대 멈추지 않게' 합니다.
    $exe = Find-Neonctl
    if (-not $exe) { return $null }
    $j = $null
    try {
        $j = Start-Job -ScriptBlock { param($e) (& $e --version) 2>$null } -ArgumentList $exe
        if (Wait-Job $j -Timeout 8) {
            $out = Receive-Job $j 2>$null
            if ($out) { return ($out | Select-Object -First 1).ToString().Trim() }
        } else {
            try { Stop-Job $j } catch { }
        }
    } catch {
    } finally {
        if ($j) { try { Remove-Job $j -Force } catch { } }
    }
    return $null
}

function Test-NeonLoggedIn {
    # 로그인(OAuth) 정보가 이 컴퓨터에 저장돼 있는지 간단 확인
    $cred = Join-Path (Get-NeonConfigDir) 'credentials.json'
    return (Test-Path $cred)
}

function Write-MarkerMethod {
    # 어떤 방법(npm/binary)으로 설치했는지 기록 -> 제거/업데이트 시 사용
    param([string]$Method)
    $f = Join-Path (Get-KitDataDir) 'install-method.txt'
    Set-Content -Path $f -Value $Method -Encoding ASCII
}

function Read-MarkerMethod {
    $f = Join-Path (Get-KitDataDir) 'install-method.txt'
    if (Test-Path $f) { return (Get-Content -Path $f -Raw).Trim() }
    return $null
}

function Write-MarkerPath {
    # 바이너리 설치 시 '정확한 폴더 경로'를 기록 -> 제거 시 이 폴더만 안전 삭제
    param([string]$Path)
    $f = Join-Path (Get-KitDataDir) 'install-path.txt'
    Set-Content -Path $f -Value $Path -Encoding UTF8
}

function Read-MarkerPath {
    $f = Join-Path (Get-KitDataDir) 'install-path.txt'
    if (Test-Path $f) { return (Get-Content -Path $f -Raw).Trim() }
    return $null
}

function Add-ToUserPath {
    # 사용자 PATH 에 폴더를 추가 (이미 있으면 그대로). 추가 전 원본 백업.
    param([string]$DirToAdd)
    $u = [System.Environment]::GetEnvironmentVariable('Path','User')
    if ($null -eq $u) { $u = '' }
    $backup = Join-Path (Get-KitDataDir) 'path-backup.txt'
    Set-Content -Path $backup -Value $u -Encoding UTF8
    $target = $DirToAdd.TrimEnd('\')
    $already = $false
    foreach ($p in ($u -split ';')) {
        if ($p -and ($p.TrimEnd('\') -ieq $target)) { $already = $true; break }
    }
    if (-not $already) {
        $new = if ($u) { $u.TrimEnd(';') + ';' + $DirToAdd } else { $DirToAdd }
        [System.Environment]::SetEnvironmentVariable('Path', $new, 'User')
    }
    Update-SessionPath
}

function Remove-FromUserPath {
    # 사용자 PATH 에서 특정 폴더 항목만 제거 (삭제 전 백업 저장)
    param([string]$DirToRemove)
    $u = [System.Environment]::GetEnvironmentVariable('Path','User')
    if (-not $u) { return }
    $backup = Join-Path (Get-KitDataDir) 'path-backup.txt'
    Set-Content -Path $backup -Value $u -Encoding UTF8
    $target = $DirToRemove.TrimEnd('\')
    $parts = $u -split ';' | Where-Object { $_ -and ($_.TrimEnd('\') -ine $target) }
    $new = ($parts -join ';')
    [System.Environment]::SetEnvironmentVariable('Path', $new, 'User')
}

function Pause-Enter {
    Read-Host "`n계속하려면 Enter 키를 누르세요"
}

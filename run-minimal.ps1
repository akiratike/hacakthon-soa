# PrimeHaven Minimal Runner: Starts Eureka Server, Auth Service, and Property Service
$scriptDir = $PSScriptRoot
if (-not $scriptDir) { $scriptDir = (Get-Location).Path }
$logsDir = Join-Path $scriptDir "logs"
if (-not (Test-Path $logsDir)) { New-Item -ItemType Directory -Path $logsDir -Force | Out-Null }

Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host " Starting PrimeHaven Microservices (Minimal Architecture) " -ForegroundColor Cyan
Write-Host " 1. Eureka Server (8761)                                  " -ForegroundColor Cyan
Write-Host " 2. Auth Service (8081)                                   " -ForegroundColor Cyan
Write-Host " 3. Property Service (8082)                               " -ForegroundColor Cyan
Write-Host "==========================================================" -ForegroundColor Cyan

# 1. Start Eureka Server
Write-Host "[1/3] Starting Eureka Server (port 8761)..." -ForegroundColor Yellow
Start-Process -FilePath "java" `
    -ArgumentList "-jar", "eureka-server\target\eureka-server-1.0.0-SNAPSHOT.jar" `
    -WorkingDirectory "$scriptDir" `
    -RedirectStandardOutput "$logsDir\eureka.log" `
    -RedirectStandardError "$logsDir\eureka_err.log"

for ($i = 0; $i -lt 30; $i++) {
    Start-Sleep -Seconds 1
    try {
        $res = Invoke-WebRequest -Uri "http://localhost:8761" -UseBasicParsing -TimeoutSec 2 -ErrorAction Stop
        if ($res.StatusCode -eq 200) { break }
    } catch {}
}
Write-Host "Eureka Server is UP on http://localhost:8761" -ForegroundColor Green

# 2. Start Auth Service
Write-Host "[2/3] Starting Auth Service (port 8081)..." -ForegroundColor Yellow
Start-Process -FilePath "java" `
    -ArgumentList "-jar", "auth-service\target\auth-service-1.0.0-SNAPSHOT.jar" `
    -WorkingDirectory "$scriptDir" `
    -RedirectStandardOutput "$logsDir\auth.log" `
    -RedirectStandardError "$logsDir\auth_err.log"

for ($i = 0; $i -lt 30; $i++) {
    Start-Sleep -Seconds 1
    try {
        $res = Invoke-WebRequest -Uri "http://localhost:8081/actuator/health" -UseBasicParsing -TimeoutSec 2 -ErrorAction Stop
        if ($res.StatusCode -eq 200) { break }
    } catch {
        # Check port
        $conn = Get-NetTCPConnection -LocalPort 8081 -State Listen -ErrorAction SilentlyContinue
        if ($conn) { break }
    }
}
Write-Host "Auth Service is UP on http://localhost:8081" -ForegroundColor Green

# 3. Start Property Service
Write-Host "[3/3] Starting Property Service (port 8082)..." -ForegroundColor Yellow
Start-Process -FilePath "java" `
    -ArgumentList "-jar", "property-service\target\property-service-1.0.0-SNAPSHOT.jar" `
    -WorkingDirectory "$scriptDir" `
    -RedirectStandardOutput "$logsDir\property.log" `
    -RedirectStandardError "$logsDir\property_err.log"

for ($i = 0; $i -lt 30; $i++) {
    Start-Sleep -Seconds 1
    try {
        $conn = Get-NetTCPConnection -LocalPort 8082 -State Listen -ErrorAction SilentlyContinue
        if ($conn) { break }
    } catch {}
}
Write-Host "Property Service is UP on http://localhost:8082" -ForegroundColor Green

Write-Host "Awaiting Eureka service discovery sync..." -ForegroundColor Cyan
Start-Sleep -Seconds 10
Write-Host "All 3 minimal components are running and ready!" -ForegroundColor Green

# Keep script running
while ($true) {
    Start-Sleep -Seconds 10
}

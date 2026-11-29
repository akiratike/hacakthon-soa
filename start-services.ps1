# PrimeHaven Microservices Startup Script
$scriptDir = $PSScriptRoot
if (-not $scriptDir) { $scriptDir = (Get-Location).Path }
$logsDir = Join-Path $scriptDir "logs"
if (-not (Test-Path $logsDir)) { New-Item -ItemType Directory -Path $logsDir -Force | Out-Null }

Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host " Starting PrimeHaven Real Estate Network Microservices... " -ForegroundColor Cyan
Write-Host " Logs directory: $logsDir" -ForegroundColor Cyan
Write-Host "==========================================================" -ForegroundColor Cyan

# 1. Start Eureka Server
Write-Host "[1/6] Starting Eureka Server (port 8761)..." -ForegroundColor Yellow
$pEureka = Start-Process -FilePath "java" `
    -ArgumentList "-jar", "eureka-server\target\eureka-server-1.0.0-SNAPSHOT.jar" `
    -WorkingDirectory "$scriptDir" `
    -RedirectStandardOutput "$logsDir\eureka.log" `
    -RedirectStandardError "$logsDir\eureka_err.log" `
    -PassThru

# Wait for Eureka to be healthy
$eurekaReady = $false
for ($i = 0; $i -lt 30; $i++) {
    Start-Sleep -Seconds 1
    try {
        $res = Invoke-WebRequest -Uri "http://localhost:8761" -UseBasicParsing -TimeoutSec 2 -ErrorAction Stop
        if ($res.StatusCode -eq 200) {
            $eurekaReady = $true
            break
        }
    } catch {}
}

if (-not $eurekaReady) {
    Write-Host "ERROR: Eureka Server failed to start. Check logs/eureka_err.log" -ForegroundColor Red
    exit 1
}
Write-Host "Eureka Server is UP on port 8761!" -ForegroundColor Green

# 2. Start Auth Service
Write-Host "[2/6] Starting Auth Service (port 8081)..." -ForegroundColor Yellow
$pAuth = Start-Process -FilePath "java" `
    -ArgumentList "-jar", "auth-service\target\auth-service-1.0.0-SNAPSHOT.jar" `
    -WorkingDirectory "$scriptDir" `
    -RedirectStandardOutput "$logsDir\auth.log" `
    -RedirectStandardError "$logsDir\auth_err.log" `
    -PassThru

# 3. Start Property Service
Write-Host "[3/6] Starting Property Service (port 8082)..." -ForegroundColor Yellow
$pProperty = Start-Process -FilePath "java" `
    -ArgumentList "-jar", "property-service\target\property-service-1.0.0-SNAPSHOT.jar" `
    -WorkingDirectory "$scriptDir" `
    -RedirectStandardOutput "$logsDir\property.log" `
    -RedirectStandardError "$logsDir\property_err.log" `
    -PassThru

# 4. Start Visit Service
Write-Host "[4/6] Starting Visit Service (port 8083)..." -ForegroundColor Yellow
$pVisit = Start-Process -FilePath "java" `
    -ArgumentList "-jar", "visit-service\target\visit-service-1.0.0-SNAPSHOT.jar" `
    -WorkingDirectory "$scriptDir" `
    -RedirectStandardOutput "$logsDir\visit.log" `
    -RedirectStandardError "$logsDir\visit_err.log" `
    -PassThru

# 5. Start Inquiry Service
Write-Host "[5/6] Starting Inquiry Service (port 8084)..." -ForegroundColor Yellow
$pInquiry = Start-Process -FilePath "java" `
    -ArgumentList "-jar", "inquiry-service\target\inquiry-service-1.0.0-SNAPSHOT.jar" `
    -WorkingDirectory "$scriptDir" `
    -RedirectStandardOutput "$logsDir\inquiry.log" `
    -RedirectStandardError "$logsDir\inquiry_err.log" `
    -PassThru

# 6. Start API Gateway
Write-Host "[6/6] Starting API Gateway (port 8080)..." -ForegroundColor Yellow
$pGateway = Start-Process -FilePath "java" `
    -ArgumentList "-jar", "api-gateway\target\api-gateway-1.0.0-SNAPSHOT.jar" `
    -WorkingDirectory "$scriptDir" `
    -RedirectStandardOutput "$logsDir\gateway.log" `
    -RedirectStandardError "$logsDir\gateway_err.log" `
    -PassThru

# Save PIDs
@($pEureka.Id, $pAuth.Id, $pProperty.Id, $pVisit.Id, $pInquiry.Id, $pGateway.Id) | Out-File -FilePath "$scriptDir\.pids" -Force

Write-Host "Waiting 20 seconds for all services to complete Eureka registration..." -ForegroundColor Cyan
Start-Sleep -Seconds 20

Write-Host "`nAll PrimeHaven Microservices started successfully!" -ForegroundColor Green
Write-Host "PID list stored in .pids" -ForegroundColor Cyan

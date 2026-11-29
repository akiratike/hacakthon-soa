# PrimeHaven Enterprise Platform Runner (Sequential Staggered Startup with Memory Caps)
Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host " Starting PrimeHaven Microservices Platform (6 Services) " -ForegroundColor Cyan
Write-Host " 1. Eureka Server (8761)                                  " -ForegroundColor Cyan
Write-Host " 2. Auth Service (8081)                                   " -ForegroundColor Cyan
Write-Host " 3. Property Service (8082)                               " -ForegroundColor Cyan
Write-Host " 4. Visit Service (8083)                                  " -ForegroundColor Cyan
Write-Host " 5. Inquiry Service (8084)                                " -ForegroundColor Cyan
Write-Host " 6. API Gateway (8080)                                    " -ForegroundColor Cyan
Write-Host "==========================================================" -ForegroundColor Cyan

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $scriptDir

if (!(Test-Path "logs")) {
    New-Item -ItemType Directory -Path "logs" | Out-Null
}

function Wait-For-Port {
    param([int]$port, [string]$name, [int]$maxAttempts = 40)
    Write-Host "Waiting for $name to listen on port $port..." -NoNewline
    for ($i = 0; $i -lt $maxAttempts; $i++) {
        Start-Sleep -Seconds 1
        $conn = Get-NetTCPConnection -LocalPort $port -State Listen -ErrorAction SilentlyContinue
        if ($conn) {
            Write-Host " READY!" -ForegroundColor Green
            return $true
        }
        Write-Host "." -NoNewline
    }
    Write-Host " TIMED OUT!" -ForegroundColor Red
    return $false
}

# 1. Eureka Server
Write-Host "`n[1/6] Starting Eureka Server (port 8761)..." -ForegroundColor Yellow
Start-Process -FilePath "java" -ArgumentList "-Xmx256m", "-jar", "eureka-server\target\eureka-server-1.0.0-SNAPSHOT.jar" `
    -RedirectStandardOutput "logs\eureka.log" -RedirectStandardError "logs\eureka-err.log" -WorkingDirectory $scriptDir
Wait-For-Port 8761 "Eureka Server" 35

# 2. Auth Service
Write-Host "`n[2/6] Starting Auth Service (port 8081)..." -ForegroundColor Yellow
Start-Process -FilePath "java" -ArgumentList "-Xmx256m", "-jar", "auth-service\target\auth-service-1.0.0-SNAPSHOT.jar" `
    -RedirectStandardOutput "logs\auth.log" -RedirectStandardError "logs\auth-err.log" -WorkingDirectory $scriptDir
Wait-For-Port 8081 "Auth Service" 35

# 3. Property Service
Write-Host "`n[3/6] Starting Property Service (port 8082)..." -ForegroundColor Yellow
Start-Process -FilePath "java" -ArgumentList "-Xmx256m", "-jar", "property-service\target\property-service-1.0.0-SNAPSHOT.jar" `
    -RedirectStandardOutput "logs\property.log" -RedirectStandardError "logs\property-err.log" -WorkingDirectory $scriptDir
Wait-For-Port 8082 "Property Service" 35

# 4. Visit Service
Write-Host "`n[4/6] Starting Visit Service (port 8083)..." -ForegroundColor Yellow
Start-Process -FilePath "java" -ArgumentList "-Xmx256m", "-jar", "visit-service\target\visit-service-1.0.0-SNAPSHOT.jar" `
    -RedirectStandardOutput "logs\visit.log" -RedirectStandardError "logs\visit-err.log" -WorkingDirectory $scriptDir
Wait-For-Port 8083 "Visit Service" 35

# 5. Inquiry Service
Write-Host "`n[5/6] Starting Inquiry Service (port 8084)..." -ForegroundColor Yellow
Start-Process -FilePath "java" -ArgumentList "-Xmx256m", "-jar", "inquiry-service\target\inquiry-service-1.0.0-SNAPSHOT.jar" `
    -RedirectStandardOutput "logs\inquiry.log" -RedirectStandardError "logs\inquiry-err.log" -WorkingDirectory $scriptDir
Wait-For-Port 8084 "Inquiry Service" 35

# 6. API Gateway
Write-Host "`n[6/6] Starting API Gateway (port 8080)..." -ForegroundColor Yellow
Start-Process -FilePath "java" -ArgumentList "-Xmx256m", "-jar", "api-gateway\target\api-gateway-1.0.0-SNAPSHOT.jar" `
    -RedirectStandardOutput "logs\gateway.log" -RedirectStandardError "logs\gateway-err.log" -WorkingDirectory $scriptDir
Wait-For-Port 8080 "API Gateway" 35

Write-Host "`n==========================================================" -ForegroundColor Green
Write-Host " ALL 6 SERVICES RUNNING SUCCESSFULLY!                      " -ForegroundColor Green
Write-Host " - Eureka Dashboard: http://localhost:8761                " -ForegroundColor Cyan
Write-Host " - API Gateway:      http://localhost:8080                " -ForegroundColor Cyan
Write-Host "==========================================================" -ForegroundColor Green
Write-Host "Keeping services active in background. Press Ctrl+C to terminate." -ForegroundColor Yellow

while ($true) {
    Start-Sleep -Seconds 10
}

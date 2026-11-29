# Start Second Property Service Instance for Load Balancing Demo
Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host " Starting Property Service Instance #2 (Port 8085)       " -ForegroundColor Cyan
Write-Host "==========================================================" -ForegroundColor Cyan

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $scriptDir

if (!(Test-Path "logs")) {
    New-Item -ItemType Directory -Path "logs" | Out-Null
}

Start-Process -FilePath "java" -ArgumentList "-Xmx256m", "-jar", "property-service\target\property-service-1.0.0-SNAPSHOT.jar", `
    "--server.port=8085", "--eureka.instance.instance-id=PROPERTY-SERVICE:8085" `
    -RedirectStandardOutput "logs\property-8085.log" -RedirectStandardError "logs\property-8085-err.log" -WorkingDirectory $scriptDir

Write-Host "Waiting for Property Service Instance 2 on port 8085..." -NoNewline
for ($i = 0; $i -lt 30; $i++) {
    Start-Sleep -Seconds 1
    $conn = Get-NetTCPConnection -LocalPort 8085 -State Listen -ErrorAction SilentlyContinue
    if ($conn) {
        Write-Host " READY!" -ForegroundColor Green
        Write-Host "Property Service Instance 2 is now running on port 8085." -ForegroundColor Green
        Write-Host "Gateway will now distribute requests between port 8082 and port 8085." -ForegroundColor Cyan
        exit 0
    }
    Write-Host "." -NoNewline
}

Write-Host " FAILED TO START!" -ForegroundColor Red
exit 1

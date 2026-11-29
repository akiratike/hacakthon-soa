# Stop All PrimeHaven Microservices
Write-Host "Stopping all running PrimeHaven microservices..." -ForegroundColor Yellow
Get-Process -Name javaw, java -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
Start-Sleep -Seconds 1
Write-Host "All microservices stopped cleanly." -ForegroundColor Green

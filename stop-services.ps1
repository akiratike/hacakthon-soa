# Stop PrimeHaven Microservices
Write-Host "Stopping all PrimeHaven microservices..." -ForegroundColor Yellow
Get-Process -Name javaw, java -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
Write-Host "All microservices stopped." -ForegroundColor Green

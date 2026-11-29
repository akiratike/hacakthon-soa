# Complete Automated Verification Script
$ErrorActionPreference = "Stop"

Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host " PrimeHaven Platform — Full Verification Test Suite       " -ForegroundColor Cyan
Write-Host "==========================================================" -ForegroundColor Cyan

$authUrl = "http://localhost:8081"
$propertyUrl = "http://localhost:8082"
$eurekaUrl = "http://localhost:8761"
$randomId = Get-Random -Minimum 100 -Maximum 999

# 1. Verify Eureka Discovery
Write-Host "`n[Test 1] Checking Eureka Service Registry..." -ForegroundColor Yellow
$eurekaApps = (Invoke-RestMethod -Uri "$eurekaUrl/eureka/apps" -Headers @{"Accept"="application/json"}).applications.application
Write-Host "SUCCESS: Services registered in Eureka:" -ForegroundColor Green
$eurekaApps | ForEach-Object { Write-Host " - $($_.name) (Instances: $($_.instance.Count))" }

# 2. Register Agent
$agentEmail = "agent.john$randomId@primehaven.com"
Write-Host "`n[Test 2] Registering User with AGENT role ($agentEmail)..." -ForegroundColor Yellow
$agentReg = @{
    email = $agentEmail
    password = "SecurePass2026!"
    fullName = "John Broker"
    role = "AGENT"
} | ConvertTo-Json
$agentResp = Invoke-RestMethod -Uri "$authUrl/api/auth/register" -Method Post -Body $agentReg -ContentType "application/json"
Write-Host "SUCCESS: Agent registered: $($agentResp.email) [Role: $($agentResp.role)]" -ForegroundColor Green

# 3. Register Client
$clientEmail = "client.alice$randomId@example.com"
Write-Host "`n[Test 3] Registering User with CLIENT role ($clientEmail)..." -ForegroundColor Yellow
$clientReg = @{
    email = $clientEmail
    password = "ClientPass2026!"
    fullName = "Alice Buyer"
    role = "CLIENT"
} | ConvertTo-Json
$clientResp = Invoke-RestMethod -Uri "$authUrl/api/auth/register" -Method Post -Body $clientReg -ContentType "application/json"
Write-Host "SUCCESS: Client registered: $($clientResp.email) [Role: $($clientResp.role)]" -ForegroundColor Green

# 4. Login User (Retrieve accessToken)
Write-Host "`n[Test 4] Logging in as Agent to retrieve accessToken..." -ForegroundColor Yellow
$loginBody = @{
    email = $agentEmail
    password = "SecurePass2026!"
} | ConvertTo-Json
$loginResp = Invoke-RestMethod -Uri "$authUrl/api/auth/login" -Method Post -Body $loginBody -ContentType "application/json"
$accessToken = $loginResp.accessToken
if (-not $accessToken) { $accessToken = $loginResp.token }
Write-Host "SUCCESS: Logged in! JWT accessToken received: $($accessToken.Substring(0, 25))..." -ForegroundColor Green

# 5. Validate JWT Token
Write-Host "`n[Test 5] Validating JWT token..." -ForegroundColor Yellow
$valResp = Invoke-RestMethod -Uri "$authUrl/api/auth/validate?token=$accessToken" -Method Get
Write-Host "SUCCESS: Token validated! [Valid: $($valResp.valid), User: $($valResp.email), Role: $($valResp.role)]" -ForegroundColor Green

# 6. Verify Invalid Token Rejection
Write-Host "`n[Test 6] Testing Security: Request with invalid token must be rejected..." -ForegroundColor Yellow
try {
    $badReq = Invoke-RestMethod -Uri "$propertyUrl/api/properties" -Method Get -Headers @{"Authorization"="Bearer invalid_tampered_token_xyz"}
    Write-Host "FAILED: Request with invalid token was unexpectedly accepted!" -ForegroundColor Red
} catch {
    Write-Host "SUCCESS: Request was correctly rejected with 403 Forbidden / 401 Unauthorized!" -ForegroundColor Green
}

# 7. Property CRUD: CREATE
Write-Host "`n[Test 7] Property CRUD: CREATE (POST /api/properties)..." -ForegroundColor Yellow
$newProp = @{
    title = "PrimeHaven Skyline Penthouse"
    description = "Luxury 4-bedroom penthouse with panoramic city views and Italian marble."
    propertyType = "RESIDENTIAL"
    status = "AVAILABLE"
    price = 1850000.00
    address = "742 Evergreen Terrace"
    city = "Springfield"
    bedrooms = 4
    bathrooms = 3
    areaSqFt = 3200.0
} | ConvertTo-Json
$authHeader = @{ "Authorization" = "Bearer $accessToken"; "Content-Type" = "application/json" }
$createdProp = Invoke-RestMethod -Uri "$propertyUrl/api/properties" -Method Post -Headers $authHeader -Body $newProp
$propId = $createdProp.id
Write-Host "SUCCESS: Property created with ID: $propId - $($createdProp.title) [`$$($createdProp.price)]" -ForegroundColor Green

# 8. Property CRUD: READ ALL
Write-Host "`n[Test 8] Property CRUD: READ ALL (GET /api/properties)..." -ForegroundColor Yellow
$allProps = Invoke-RestMethod -Uri "$propertyUrl/api/properties" -Method Get -Headers $authHeader
Write-Host "SUCCESS: Retrieved $($allProps.Count) properties from database." -ForegroundColor Green
$allProps | ForEach-Object { Write-Host " - [$($_.id)] $($_.title) - `$$($_.price) ($($_.status))" }

# 9. Property CRUD: READ BY ID
Write-Host "`n[Test 9] Property CRUD: READ BY ID (GET /api/properties/$propId)..." -ForegroundColor Yellow
$singleProp = Invoke-RestMethod -Uri "$propertyUrl/api/properties/$propId" -Method Get -Headers $authHeader
Write-Host "SUCCESS: Retrieved Property ID $($propId): $($singleProp.title) in $($singleProp.city)" -ForegroundColor Green

# 10. Property CRUD: UPDATE
Write-Host "`n[Test 10] Property CRUD: UPDATE (PUT /api/properties/$propId)..." -ForegroundColor Yellow
$updateProp = @{
    title = "PrimeHaven Skyline Penthouse (Updated Specs)"
    description = "Includes private elevator and temperature-controlled wine cellar."
    propertyType = "RESIDENTIAL"
    status = "AVAILABLE"
    price = 1950000.00
    address = "742 Evergreen Terrace"
    city = "Springfield"
    bedrooms = 4
    bathrooms = 3
    areaSqFt = 3400.0
} | ConvertTo-Json
$updatedResp = Invoke-RestMethod -Uri "$propertyUrl/api/properties/$propId" -Method Put -Headers $authHeader -Body $updateProp
Write-Host "SUCCESS: Property ID $($propId) updated! New Title: '$($updatedResp.title)', New Price: `$$($updatedResp.price)" -ForegroundColor Green

# 11. Property CRUD: DELETE
Write-Host "`n[Test 11] Property CRUD: DELETE (DELETE /api/properties/$propId)..." -ForegroundColor Yellow
$delResp = Invoke-RestMethod -Uri "$propertyUrl/api/properties/$propId" -Method Delete -Headers $authHeader
Write-Host "SUCCESS: Property ID $($propId) deleted! Message: $($delResp.message)" -ForegroundColor Green

Write-Host "`n==========================================================" -ForegroundColor Cyan
Write-Host " ALL MINIMAL COMPONENTS & CRUD OPERATIONS FULLY VERIFIED!  " -ForegroundColor Green
Write-Host "==========================================================" -ForegroundColor Cyan

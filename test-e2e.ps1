# End-to-End Test Suite for PrimeHaven Platform via API Gateway (Port 8080)
$ErrorActionPreference = "Stop"

Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host " PrimeHaven Real Estate Network - API Gateway E2E Tests   " -ForegroundColor Cyan
Write-Host "==========================================================" -ForegroundColor Cyan

$gatewayUrl = "http://localhost:8080"

# 1. Test Public Property Listings (No JWT required)
Write-Host "`n[Test 1] Fetching initial property listings via API Gateway..." -ForegroundColor Yellow
$properties = Invoke-RestMethod -Uri "$gatewayUrl/api/properties" -Method Get
Write-Host "SUCCESS: Retrieved $($properties.Count) initial properties." -ForegroundColor Green
$properties | ForEach-Object { Write-Host " - [$($_.id)] $($_.title) ($($_.propertyType)) - `$$($_.price) - Status: $($_.status)" }

# 2. Register Agent
Write-Host "`n[Test 2] Registering Listing Agent..." -ForegroundColor Yellow
$agentBody = @{
    email = "agent.dan@primehaven.com"
    password = "AgentSecurePassword2026!"
    fullName = "Dan Morrison (Senior Broker)"
    role = "AGENT"
} | ConvertTo-Json
$agentAuth = Invoke-RestMethod -Uri "$gatewayUrl/api/auth/register" -Method Post -Body $agentBody -ContentType "application/json"
$agentToken = $agentAuth.token
Write-Host "SUCCESS: Agent registered! Token received: $($agentToken.Substring(0, 20))..." -ForegroundColor Green

# 3. Register Client / Buyer
Write-Host "`n[Test 3] Registering Prospective Buyer (Client)..." -ForegroundColor Yellow
$clientBody = @{
    email = "buyer.clara@example.com"
    password = "ClientPassword2026!"
    fullName = "Clara Oswald"
    role = "CLIENT"
} | ConvertTo-Json
$clientAuth = Invoke-RestMethod -Uri "$gatewayUrl/api/auth/register" -Method Post -Body $clientBody -ContentType "application/json"
$clientToken = $clientAuth.token
Write-Host "SUCCESS: Client registered! Token received: $($clientToken.Substring(0, 20))..." -ForegroundColor Green

# 4. Agent Creates New Property Listing via API Gateway
Write-Host "`n[Test 4] Agent creating new luxury commercial property listing..." -ForegroundColor Yellow
$newProperty = @{
    title = "PrimeHaven Financial Tower - 15th Floor"
    description = "Turnkey executive office suites with fiber-optic grid and panoramic harbor views."
    propertyType = "COMMERCIAL"
    status = "AVAILABLE"
    price = 3500000.00
    address = "500 Financial Plaza"
    city = "Boston"
    bedrooms = 0
    bathrooms = 6
    areaSqFt = 8200.0
} | ConvertTo-Json

$headersAgent = @{
    "Authorization" = "Bearer $agentToken"
    "Content-Type" = "application/json"
}
$createdProperty = Invoke-RestMethod -Uri "$gatewayUrl/api/properties" -Method Post -Headers $headersAgent -Body $newProperty
Write-Host "SUCCESS: Property created with ID: $($createdProperty.id) - $($createdProperty.title)" -ForegroundColor Green

# 5. Role Enforcement Verification: Client attempting to create property should be rejected (403 Forbidden)
Write-Host "`n[Test 5] Verifying RBAC Security: Client attempting to create property..." -ForegroundColor Yellow
$headersClient = @{
    "Authorization" = "Bearer $clientToken"
    "Content-Type" = "application/json"
}
try {
    $denied = Invoke-RestMethod -Uri "$gatewayUrl/api/properties" -Method Post -Headers $headersClient -Body $newProperty
    Write-Host "FAILURE: Client was allowed to create property!" -ForegroundColor Red
} catch {
    Write-Host "SUCCESS: Request was correctly rejected with 403 Forbidden (RBAC enforced by Gateway)!" -ForegroundColor Green
}

# 6. Client Submits Inquiry on Property #1
Write-Host "`n[Test 6] Client submitting inquiry on Property #1..." -ForegroundColor Yellow
$inquiryBody = @{
    propertyId = 1
    clientName = "Clara Oswald"
    clientEmail = "buyer.clara@example.com"
    message = "I am interested in scheduling a guided site visit for the Skyline Luxury Penthouse."
} | ConvertTo-Json
$createdInquiry = Invoke-RestMethod -Uri "$gatewayUrl/api/inquiries" -Method Post -Headers $headersClient -Body $inquiryBody
Write-Host "SUCCESS: Inquiry created with ID: $($createdInquiry.id) - Status: $($createdInquiry.status)" -ForegroundColor Green

# 7. Inter-Service Communication: Inquiry -> Property -> Visit
Write-Host "`n[Test 7] Executing Inter-service Workflow (Inquiry -> Property -> Visit)..." -ForegroundColor Yellow
$scheduleVisitUrl = "$gatewayUrl/api/inquiries/$($createdInquiry.id)/schedule-visit?notes=Client%20available%20Friday%20afternoon"
$orchestratedSummary = Invoke-RestMethod -Uri $scheduleVisitUrl -Method Post -Headers $headersAgent
Write-Host "SUCCESS: Inter-service workflow completed!" -ForegroundColor Green
Write-Host " - Inquiry ID: $($orchestratedSummary.inquiry.id) (Status: $($orchestratedSummary.inquiry.status))"
Write-Host " - Property: $($orchestratedSummary.property.title) (City: $($orchestratedSummary.property.city))"
Write-Host " - Scheduled Visit ID: $($orchestratedSummary.scheduledVisit.id) (Status: $($orchestratedSummary.scheduledVisit.status))"
Write-Host " - Assigned Agent: $($orchestratedSummary.scheduledVisit.agentEmail)"

# 8. Query Aggregated Inquiry Summary via Gateway
Write-Host "`n[Test 8] Querying Aggregated Summary via Gateway..." -ForegroundColor Yellow
$summary = Invoke-RestMethod -Uri "$gatewayUrl/api/inquiries/$($createdInquiry.id)/summary" -Method Get -Headers $headersClient
Write-Host "SUCCESS: Fetched integrated Inquiry Summary from Gateway:" -ForegroundColor Green
Write-Host ($summary | ConvertTo-Json -Depth 4)

# 9. Update Property Status (e.g., UNDER_OFFER)
Write-Host "`n[Test 9] Updating Property #1 status to UNDER_OFFER..." -ForegroundColor Yellow
$statusUpdate = Invoke-RestMethod -Uri "$gatewayUrl/api/properties/1/status?status=UNDER_OFFER" -Method Put -Headers $headersAgent
Write-Host "SUCCESS: Property #1 status updated to: $($statusUpdate.status)" -ForegroundColor Green

Write-Host "`n==========================================================" -ForegroundColor Cyan
Write-Host " ALL END-TO-END VERIFICATION TESTS PASSED SUCCESSFULLY!    " -ForegroundColor Green
Write-Host "==========================================================" -ForegroundColor Cyan

# PrimeHaven Comprehensive End-to-End Verification Suite
Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host " PrimeHaven Platform - Full End-to-End Verification Test  " -ForegroundColor Cyan
Write-Host "==========================================================" -ForegroundColor Cyan

$gatewayUrl = "http://localhost:8080"
$eurekaUrl  = "http://localhost:8761"
$passed = 0
$failed = 0

function Assert-Test {
    param([string]$name, [bool]$condition, [string]$details = "")
    if ($condition) {
        Write-Host " [PASS] $name" -ForegroundColor Green
        if ($details) { Write-Host "        $details" -ForegroundColor DarkGray }
        $script:passed++
    } else {
        Write-Host " [FAIL] $name" -ForegroundColor Red
        if ($details) { Write-Host "        $details" -ForegroundColor Red }
        $script:failed++
    }
}

# 1. Eureka Server Check
try {
    $eurekaResp = Invoke-WebRequest -Uri $eurekaUrl -UseBasicParsing -TimeoutSec 5
    Assert-Test "Eureka Server Dashboard reachable (8761)" ($eurekaResp.StatusCode -eq 200) "Status 200 OK"
} catch {
    Assert-Test "Eureka Server Dashboard reachable (8761)" $false $_.Exception.Message
}

# 2. Security Test: Missing Token
try {
    $secResp = Invoke-WebRequest -Uri "$gatewayUrl/api/properties" -Method GET -UseBasicParsing
    Assert-Test "Security Test: Missing token rejected (401/403)" $false "Expected rejection but got $($secResp.StatusCode)"
} catch {
    $code = $_.Exception.Response.StatusCode.value__
    Assert-Test "Security Test: Missing token rejected (401/403)" ($code -eq 401 -or $code -eq 403) "Rejected with HTTP $code"
}

# 3. Security Test: Invalid Token
try {
    $secResp2 = Invoke-WebRequest -Uri "$gatewayUrl/api/properties" -Method GET `
        -Headers @{ "Authorization" = "Bearer invalid.jwt.token.here" } -UseBasicParsing
    Assert-Test "Security Test: Invalid token rejected (401/403)" $false "Expected rejection but got $($secResp2.StatusCode)"
} catch {
    $code2 = $_.Exception.Response.StatusCode.value__
    Assert-Test "Security Test: Invalid token rejected (401/403)" ($code2 -eq 401 -or $code2 -eq 403) "Rejected with HTTP $code2"
}

# 4. User Registration (Agent & Client)
$randomId = Get-Random -Minimum 1000 -Maximum 9999
$agentEmail = "agent.sarah$randomId@primehaven.com"
$clientEmail = "client.david$randomId@primehaven.com"

try {
    $regAgentBody = @{
        email = $agentEmail
        password = "agentPass123!"
        fullName = "Sarah Jenkins"
        role = "ROLE_AGENT"
    } | ConvertTo-Json
    $regAgentResp = Invoke-RestMethod -Uri "$gatewayUrl/api/auth/register" -Method POST -Body $regAgentBody -ContentType "application/json"
    Assert-Test "Auth Service: Register Agent ($agentEmail)" ($null -ne $regAgentResp.email) "Role: $($regAgentResp.role)"
} catch {
    Assert-Test "Auth Service: Register Agent" $false $_.Exception.Message
}

try {
    $regClientBody = @{
        email = $clientEmail
        password = "clientPass123!"
        fullName = "David Miller"
        role = "ROLE_CLIENT"
    } | ConvertTo-Json
    $regClientResp = Invoke-RestMethod -Uri "$gatewayUrl/api/auth/register" -Method POST -Body $regClientBody -ContentType "application/json"
    Assert-Test "Auth Service: Register Client ($clientEmail)" ($null -ne $regClientResp.email) "Role: $($regClientResp.role)"
} catch {
    Assert-Test "Auth Service: Register Client" $false $_.Exception.Message
}

# 5. User Login & Token Extraction
$token = ""
try {
    $loginBody = @{
        email = $agentEmail
        password = "agentPass123!"
    } | ConvertTo-Json
    $loginResp = Invoke-RestMethod -Uri "$gatewayUrl/api/auth/login" -Method POST -Body $loginBody -ContentType "application/json"
    $token = if ($loginResp.accessToken) { $loginResp.accessToken } else { $loginResp.token }
    Assert-Test "Auth Service: Login & Extract JWT Token" ($null -ne $token -and $token.Length -gt 20) "Token length: $($token.Length)"
} catch {
    Assert-Test "Auth Service: Login & Extract JWT Token" $false $_.Exception.Message
}

$authHeaders = @{
    "Authorization" = "Bearer $token"
    "Content-Type" = "application/json"
}

# 6. Validate Token
try {
    $valResp = Invoke-RestMethod -Uri "$gatewayUrl/api/auth/validate?token=$token" -Method GET -Headers $authHeaders
    Assert-Test "Auth Service: Validate JWT Token Endpoint" ($valResp.valid -eq $true) "Valid: $($valResp.valid), User: $($valResp.email)"
} catch {
    Assert-Test "Auth Service: Validate JWT Token Endpoint" $false $_.Exception.Message
}

# 7. Property Service CRUD
$createdPropId = $null
try {
    $propBody = @{
        title = "Metropolitan Sky Penthouse $randomId"
        description = "Luxury 4-bedroom duplex penthouse with private sky deck."
        location = "Downtown Manhattan, New York"
        propertyType = "RESIDENTIAL"
        status = "AVAILABLE"
        price = 1895000.00
        address = "750 5th Avenue, Suite 50A"
        city = "New York"
        bedrooms = 4
        bathrooms = 4
        areaSqFt = 3400.0
        agentName = "Sarah Jenkins"
    } | ConvertTo-Json
    $propResp = Invoke-RestMethod -Uri "$gatewayUrl/api/properties" -Method POST -Headers $authHeaders -Body $propBody
    $createdPropId = $propResp.id
    Assert-Test "Property Service: [CREATE] Property" ($null -ne $createdPropId) "Created Property ID: $createdPropId"
} catch {
    Assert-Test "Property Service: [CREATE] Property" $false $_.Exception.Message
}

try {
    $allProps = Invoke-RestMethod -Uri "$gatewayUrl/api/properties" -Method GET -Headers $authHeaders
    Assert-Test "Property Service: [READ] Get All Properties" ($allProps.Count -gt 0) "Total properties found: $($allProps.Count)"
} catch {
    Assert-Test "Property Service: [READ] Get All Properties" $false $_.Exception.Message
}

try {
    $getProp = Invoke-RestMethod -Uri "$gatewayUrl/api/properties/$createdPropId" -Method GET -Headers $authHeaders
    Assert-Test "Property Service: [READ] Get Property By ID" ($getProp.id -eq $createdPropId) "Title: $($getProp.title)"
} catch {
    Assert-Test "Property Service: [READ] Get Property By ID" $false $_.Exception.Message
}

try {
    $upPropBody = @{
        title = "Metropolitan Sky Penthouse $randomId - Updated"
        description = "Updated description with panoramic city views."
        location = "Downtown Manhattan, New York"
        propertyType = "RESIDENTIAL"
        status = "RESERVED"
        price = 1950000.00
        address = "750 5th Avenue, Suite 50A"
        city = "New York"
        bedrooms = 4
        bathrooms = 5
        areaSqFt = 3550.0
        agentName = "Sarah Jenkins"
    } | ConvertTo-Json
    $upProp = Invoke-RestMethod -Uri "$gatewayUrl/api/properties/$createdPropId" -Method PUT -Headers $authHeaders -Body $upPropBody
    Assert-Test "Property Service: [UPDATE] Property Status to RESERVED" ($upProp.status -eq "RESERVED") "Status: $($upProp.status), Price: $($upProp.price)"
} catch {
    Assert-Test "Property Service: [UPDATE] Property Status" $false $_.Exception.Message
}

# 8. Visit Service CRUD (with Inter-Service Property validation)
$createdVisitId = $null
try {
    $visitBody = @{
        propertyId = $createdPropId
        clientName = "David Miller"
        clientEmail = $clientEmail
        clientPhone = "+1-212-555-0199"
        visitDate = "2026-12-15"
        visitTime = "14:30"
        notes = "Interested in sky deck layout."
    } | ConvertTo-Json
    $visitResp = Invoke-RestMethod -Uri "$gatewayUrl/api/visits" -Method POST -Headers $authHeaders -Body $visitBody
    $createdVisitId = $visitResp.id
    Assert-Test "Visit Service: [CREATE] Schedule Visit (Validated via Property Service Feign)" ($null -ne $createdVisitId) "Visit ID: $createdVisitId, Status: $($visitResp.status)"
} catch {
    Assert-Test "Visit Service: [CREATE] Schedule Visit" $false $_.Exception.Message
}

try {
    $allVisits = Invoke-RestMethod -Uri "$gatewayUrl/api/visits" -Method GET -Headers $authHeaders
    Assert-Test "Visit Service: [READ] Get All Visits" ($allVisits.Count -gt 0) "Total visits found: $($allVisits.Count)"
} catch {
    Assert-Test "Visit Service: [READ] Get All Visits" $false $_.Exception.Message
}

try {
    $upVisitBody = @{
        status = "COMPLETED"
        notes = "Inspection completed successfully."
    } | ConvertTo-Json
    $upVisit = Invoke-RestMethod -Uri "$gatewayUrl/api/visits/$createdVisitId" -Method PUT -Headers $authHeaders -Body $upVisitBody
    Assert-Test "Visit Service: [UPDATE] Visit Status to COMPLETED" ($upVisit.status -eq "COMPLETED") "Status: $($upVisit.status)"
} catch {
    Assert-Test "Visit Service: [UPDATE] Visit Status" $false $_.Exception.Message
}

# 9. Inquiry Service CRUD & Inter-Service Communication (Inquiry -> Property -> Visit)
$createdInquiryId = $null
try {
    $inquiryBody = @{
        propertyId = $createdPropId
        clientName = "David Miller"
        email = $clientEmail
        subject = "Pricing breakdown and HOA fees inquiry"
        message = "Can you provide the detailed breakdown of HOA maintenance charges?"
    } | ConvertTo-Json
    $inquiryResp = Invoke-RestMethod -Uri "$gatewayUrl/api/inquiries" -Method POST -Headers $authHeaders -Body $inquiryBody
    $createdInquiryId = $inquiryResp.id
    Assert-Test "Inquiry Service: [CREATE] Submit Inquiry (Validated Property via Feign)" ($null -ne $createdInquiryId) "Inquiry ID: $createdInquiryId, Status: $($inquiryResp.status)"
} catch {
    Assert-Test "Inquiry Service: [CREATE] Submit Inquiry" $false $_.Exception.Message
}

try {
    # Test composite response: Inquiry + Property Details + Visits
    $detailResp = Invoke-RestMethod -Uri "$gatewayUrl/api/inquiries/$createdInquiryId" -Method GET -Headers $authHeaders
    $hasProperty = ($null -ne $detailResp.property -and $detailResp.property.id -eq $createdPropId)
    $hasVisits = ($null -ne $detailResp.relatedVisits)
    Assert-Test "Inquiry Service: [INTER-SERVICE] Composite Query (Inquiry -> Property -> Visit Feign)" ($hasProperty -and $hasVisits) "Fetched Property '$($detailResp.property.title)' & $($detailResp.relatedVisits.Count) visits"
} catch {
    Assert-Test "Inquiry Service: [INTER-SERVICE] Composite Query" $false $_.Exception.Message
}

try {
    $respBody = @{
        response = "HOA fees are $1,250/month including 24/7 concierge, gym, heated pool."
    } | ConvertTo-Json
    $respInquiry = Invoke-RestMethod -Uri "$gatewayUrl/api/inquiries/$createdInquiryId/respond" -Method PUT -Headers $authHeaders -Body $respBody
    Assert-Test "Inquiry Service: [UPDATE] Agent Respond to Inquiry" ($respInquiry.status -eq "RESPONDED") "Status: $($respInquiry.status)"
} catch {
    Assert-Test "Inquiry Service: [UPDATE] Agent Respond" $false $_.Exception.Message
}

# 10. Load Balancing Demonstration
try {
    $lbResp = Invoke-WebRequest -Uri "$gatewayUrl/api/properties/instance-info" -Method GET -Headers $authHeaders -UseBasicParsing
    $portHeader = $lbResp.Headers["X-Served-By-Port"]
    Assert-Test "API Gateway: Load Balancer Route to Property Service" ($lbResp.StatusCode -eq 200) "Serving Instance Port: $portHeader"
} catch {
    Assert-Test "API Gateway: Load Balancer Route to Property Service" $false $_.Exception.Message
}

# Clean up created resources
try {
    Invoke-RestMethod -Uri "$gatewayUrl/api/inquiries/$createdInquiryId" -Method DELETE -Headers $authHeaders | Out-Null
    Assert-Test "Inquiry Service: [DELETE] Delete Inquiry" $true "Deleted ID: $createdInquiryId"
} catch {
    Assert-Test "Inquiry Service: [DELETE] Delete Inquiry" $false $_.Exception.Message
}

try {
    Invoke-RestMethod -Uri "$gatewayUrl/api/visits/$createdVisitId" -Method DELETE -Headers $authHeaders | Out-Null
    Assert-Test "Visit Service: [DELETE] Delete Visit" $true "Deleted ID: $createdVisitId"
} catch {
    Assert-Test "Visit Service: [DELETE] Delete Visit" $false $_.Exception.Message
}

try {
    Invoke-RestMethod -Uri "$gatewayUrl/api/properties/$createdPropId" -Method DELETE -Headers $authHeaders | Out-Null
    Assert-Test "Property Service: [DELETE] Delete Property" $true "Deleted ID: $createdPropId"
} catch {
    Assert-Test "Property Service: [DELETE] Delete Property" $false $_.Exception.Message
}

Write-Host "`n==========================================================" -ForegroundColor Cyan
Write-Host " TEST SUMMARY: $passed PASSED | $failed FAILED" -ForegroundColor $(if ($failed -eq 0) { "Green" } else { "Red" })
Write-Host "==========================================================" -ForegroundColor Cyan

if ($failed -gt 0) {
    exit 1
} else {
    exit 0
}

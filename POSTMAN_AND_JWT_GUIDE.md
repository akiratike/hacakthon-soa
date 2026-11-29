# PrimeHaven Real Estate Network — Complete Postman CRUD & JWT Authentication Guide

---

## Table of Contents
1. [Overview & Architecture Flow](#1-overview--architecture-flow)
2. [How JWT Authentication Works](#2-how-jwt-authentication-works)
3. [Postman Setup & Environment Variables](#3-postman-setup--environment-variables)
4. [Detailed CRUD Operations Reference](#4-detailed-crud-operations-reference)
   - [01. Auth Service (Registration & Login)](#01-auth-service)
   - [02. Property Service (Listings CRUD & RBAC)](#02-property-service)
   - [03. Visit Service (Site Visit Scheduling CRUD)](#03-visit-service)
   - [04. Inquiry Service & Orchestration (Inquiry -> Property -> Visit)](#04-inquiry-service--orchestration)
   - [05. Service Discovery (Eureka Registry)](#05-service-discovery-eureka)
5. [Automated Token Handling in Postman](#5-automated-token-handling-in-postman)
6. [How to Run the Entire Collection with Collection Runner](#6-how-to-run-the-entire-collection-with-collection-runner)

---

## 1. Overview & Architecture Flow

All client requests from Postman point to the **API Gateway** (`http://localhost:8080`).

```mermaid
flowchart TD
    Postman["Postman Client<br/>(Sets Authorization: Bearer JWT)"]
    Gateway["Spring Cloud API Gateway :8080<br/>• Reads Authorization Header<br/>• Cryptographic JWT Signature Check<br/>• Role Verification (ROLE_AGENT vs ROLE_CLIENT)<br/>• Enriches X-Auth-User & X-Auth-Role"]
    Eureka["Eureka Server :8761<br/>(Service Registry)"]

    Gateway -->|Discovery Lookup| Eureka
    Gateway -->|lb://AUTH-SERVICE| Auth["Auth Service :8081"]
    Gateway -->|lb://PROPERTY-SERVICE| Property["Property Service :8082"]
    Gateway -->|lb://VISIT-SERVICE| Visit["Visit Service :8083"]
    Gateway -->|lb://INQUIRY-SERVICE| Inquiry["Inquiry Service :8084"]

    Inquiry -.->|OpenFeign: Verify Property| Property
    Inquiry -.->|OpenFeign: Book Site Visit| Visit
    Visit -.->|OpenFeign: Check Availability| Property
```

---

## 2. How JWT Authentication Works

### A. Token Generation (Auth Service)
When a user registers or logs in via `POST /api/auth/register` or `POST /api/auth/login`:
1. Password is encrypted using `BCryptPasswordEncoder`.
2. A JWT token is constructed using `io.jsonwebtoken` (JJWT 0.12.5) with HMAC-SHA-512.
3. Payload Claims:
   - `sub` (Subject): User's email (e.g., `agent.victor@primehaven.com` or `buyer.elena@example.com`)
   - `role`: User's assigned role (`ROLE_AGENT` or `ROLE_CLIENT`)
   - `iat` (Issued At): Timestamp
   - `exp` (Expiration): 24 hours from issuance
4. Returns an `AuthResponse` containing: `{ "token": "eyJhbGciOi...", "email": "...", "role": "...", "fullName": "..." }`.

### B. Gateway Interception & Security Filter (API Gateway)
When an HTTP request arrives at `http://localhost:8080`:
1. **Public Endpoints**: `/api/auth/**`, `/eureka/**`, and `GET /api/properties/**` (browsing catalog) are allowed without authentication.
2. **Secured Endpoints**: The Gateway's `JwtAuthenticationFilter` reads the header `Authorization: Bearer <token>`.
3. The Gateway validates the HMAC signature against `jwt.secret`.
4. **Role-Based Access Control (RBAC)**:
   - If path is `/api/properties` and method is `POST`, `PUT`, or `DELETE`: The Gateway inspects `claims.get("role")`. If the role is NOT `ROLE_AGENT`, it immediately halts execution and returns:
     ```json
     { "error": "Access denied: Only Agents can manage property inventory", "status": 403 }
     ```
5. **Downstream Header Enrichment**:
   - The Gateway strips any client-spoofed headers and injects validated headers:
     - `X-Auth-User`: user email from token subject
     - `X-Auth-Role`: verified role (`ROLE_CLIENT` or `ROLE_AGENT`)
6. The request is routed via Spring Cloud LoadBalancer to the healthy microservice instance (`lb://...`).

---

## 3. Postman Setup & Environment Variables

Import both files into Postman:
1. Collection: `PrimeHaven_Real_Estate_Network.postman_collection.json`
2. Environment: `PrimeHaven_Environment.postman_environment.json`

### Environment Variables Table

| Variable Name | Default Value | Description |
|---|---|---|
| `gateway_url` | `http://localhost:8080` | Root URL of API Gateway |
| `eureka_url` | `http://localhost:8761` | Service Registry endpoint |
| `agent_token` | *(auto-populated)* | JWT token with `ROLE_AGENT` |
| `client_token` | *(auto-populated)* | JWT token with `ROLE_CLIENT` |
| `property_id` | `1` | ID of active property |
| `visit_id` | `1` | ID of scheduled visit |
| `inquiry_id` | `1` | ID of created inquiry |

---

## 4. Detailed CRUD Operations Reference

---

### 01. Auth Service

#### 1. Register Listing Agent
- **Method**: `POST`
- **URL**: `{{gateway_url}}/api/auth/register`
- **Headers**: `Content-Type: application/json`
- **Body (raw JSON)**:
  ```json
  {
      "email": "agent.victor@primehaven.com",
      "password": "AgentSecret2026!",
      "fullName": "Victor Stone (Senior Broker)",
      "role": "AGENT"
  }
  ```
- **Status Code**: `201 Created`
- **Response**:
  ```json
  {
      "token": "eyJhbGciOiJIUzUxMiJ9.eyJyb2xlIjoiUk9MRV9BR0VOVCIsInN1YiI6ImFnZW50LnZpY3RvckBwcmltZWhhdmVuLmNvbSIsImlhdCI6MTc5NTg4ODAwMCwiZXhwIjoxNzk1OTc0NDAwfQ...",
      "email": "agent.victor@primehaven.com",
      "fullName": "Victor Stone (Senior Broker)",
      "role": "ROLE_AGENT"
  }
  ```
- **Postman Test Script**: Automatically saves `response.token` into `{{agent_token}}`.

---

#### 2. Register Prospective Buyer (Client)
- **Method**: `POST`
- **URL**: `{{gateway_url}}/api/auth/register`
- **Headers**: `Content-Type: application/json`
- **Body (raw JSON)**:
  ```json
  {
      "email": "buyer.elena@example.com",
      "password": "BuyerSecret2026!",
      "fullName": "Elena Gilbert",
      "role": "CLIENT"
  }
  ```
- **Status Code**: `201 Created`
- **Response**:
  ```json
  {
      "token": "eyJhbGciOiJIUzUxMiJ9.eyJyb2xlIjoiUk9MRV9DTElFTlQiLCJzdWIiOiJidXllci5lbGVuYUBleGFtcGxlLmNvbSIsImlhdCI6MTc5NTg4ODAwMCwiZXhwIjoxNzk1OTc0NDAwfQ...",
      "email": "buyer.elena@example.com",
      "fullName": "Elena Gilbert",
      "role": "ROLE_CLIENT"
  }
  ```
- **Postman Test Script**: Automatically saves `response.token` into `{{client_token}}`.

---

#### 3. Login as Agent
- **Method**: `POST`
- **URL**: `{{gateway_url}}/api/auth/login`
- **Headers**: `Content-Type: application/json`
- **Body (raw JSON)**:
  ```json
  {
      "email": "agent.victor@primehaven.com",
      "password": "AgentSecret2026!"
  }
  ```
- **Status Code**: `200 OK`
- **Response**: Refreshes token and validates role `ROLE_AGENT`.

---

#### 4. Login as Client
- **Method**: `POST`
- **URL**: `{{gateway_url}}/api/auth/login`
- **Headers**: `Content-Type: application/json`
- **Body (raw JSON)**:
  ```json
  {
      "email": "buyer.elena@example.com",
      "password": "BuyerSecret2026!"
  }
  ```
- **Status Code**: `200 OK`
- **Response**: Refreshes token and validates role `ROLE_CLIENT`.

---

#### 5. Validate JWT Token
- **Method**: `GET`
- **URL**: `{{gateway_url}}/api/auth/validate?token={{agent_token}}`
- **Status Code**: `200 OK`
- **Response**:
  ```json
  {
      "valid": true,
      "email": "agent.victor@primehaven.com",
      "role": "ROLE_AGENT"
  }
  ```

---

### 02. Property Service

#### 1. [CREATE] Add Residential Property Listing
- **Method**: `POST`
- **URL**: `{{gateway_url}}/api/properties`
- **Headers**:
  - `Content-Type: application/json`
  - `Authorization: Bearer {{agent_token}}`
- **Body (raw JSON)**:
  ```json
  {
      "title": "PrimeHaven Coastal Villa",
      "description": "Mediterranean architectural estate with panoramic ocean views, infinity pool, and smart home automation.",
      "propertyType": "RESIDENTIAL",
      "status": "AVAILABLE",
      "price": 3100000.00,
      "address": "1200 Pacific Coast Highway",
      "city": "Malibu",
      "bedrooms": 5,
      "bathrooms": 6,
      "areaSqFt": 5800.0
  }
  ```
- **Status Code**: `201 Created`
- **Response**:
  ```json
  {
      "id": 4,
      "title": "PrimeHaven Coastal Villa",
      "description": "Mediterranean architectural estate...",
      "propertyType": "RESIDENTIAL",
      "status": "AVAILABLE",
      "price": 3100000.00,
      "address": "1200 Pacific Coast Highway",
      "city": "Malibu",
      "bedrooms": 5,
      "bathrooms": 6,
      "areaSqFt": 5800.0,
      "agentEmail": "agent.victor@primehaven.com"
  }
  ```
- **Postman Test Script**: Saves `response.id` into `{{property_id}}`.

---

#### 2. [CREATE] Add Commercial Property Listing
- **Method**: `POST`
- **URL**: `{{gateway_url}}/api/properties`
- **Headers**:
  - `Content-Type: application/json`
  - `Authorization: Bearer {{agent_token}}`
- **Body (raw JSON)**:
  ```json
  {
      "title": "PrimeHaven Financial Center Tower",
      "description": "LEED Platinum commercial tower offering modern executive suites, enterprise fiber grid, and helipad access.",
      "propertyType": "COMMERCIAL",
      "status": "AVAILABLE",
      "price": 9500000.00,
      "address": "77 Wall Street",
      "city": "New York",
      "bedrooms": 0,
      "bathrooms": 12,
      "areaSqFt": 24000.0
  }
  ```
- **Status Code**: `201 Created`

---

#### 3. [READ] Get All Properties (Public)
- **Method**: `GET`
- **URL**: `{{gateway_url}}/api/properties`
- **Headers**: *(None required - Public Catalog)*
- **Status Code**: `200 OK`
- **Response**: Array of all property listings.

---

#### 4. [READ] Filter Properties by City & Status
- **Method**: `GET`
- **URL**: `{{gateway_url}}/api/properties?city=New York&status=AVAILABLE`
- **Status Code**: `200 OK`
- **Response**: Filtered list matching query parameters.

---

#### 5. [READ] Get Property By ID
- **Method**: `GET`
- **URL**: `{{gateway_url}}/api/properties/{{property_id}}`
- **Status Code**: `200 OK`

---

#### 6. [UPDATE] Full Update of Property Listing
- **Method**: `PUT`
- **URL**: `{{gateway_url}}/api/properties/{{property_id}}`
- **Headers**:
  - `Content-Type: application/json`
  - `Authorization: Bearer {{agent_token}}`
- **Body (raw JSON)**:
  ```json
  {
      "title": "PrimeHaven Coastal Villa (Updated Luxury Specs)",
      "description": "Includes custom wine cellar, private security gate, and heated infinity pool.",
      "propertyType": "RESIDENTIAL",
      "status": "AVAILABLE",
      "price": 3250000.00,
      "address": "1200 Pacific Coast Highway",
      "city": "Malibu",
      "bedrooms": 5,
      "bathrooms": 6,
      "areaSqFt": 6100.0
  }
  ```
- **Status Code**: `200 OK`

---

#### 7. [UPDATE] Update Property Status (Lifecycle Tracking)
- **Method**: `PUT`
- **URL**: `{{gateway_url}}/api/properties/{{property_id}}/status?status=UNDER_OFFER`
- **Headers**: `Authorization: Bearer {{agent_token}}`
- **Status Code**: `200 OK`
- **Response**:
  ```json
  {
      "id": 4,
      "status": "UNDER_OFFER",
      "title": "PrimeHaven Coastal Villa"
  }
  ```

---

#### 8. [SECURITY TEST] Client Attempts to Create Property (RBAC Check)
- **Method**: `POST`
- **URL**: `{{gateway_url}}/api/properties`
- **Headers**:
  - `Content-Type: application/json`
  - `Authorization: Bearer {{client_token}}`
- **Body (raw JSON)**:
  ```json
  {
      "title": "Unauthorized Listing Attempt",
      "propertyType": "RESIDENTIAL",
      "status": "AVAILABLE",
      "price": 1000000.00
  }
  ```
- **Expected Status Code**: `403 Forbidden`
- **Response**:
  ```json
  {
      "error": "Access denied: Only Agents can manage property inventory",
      "status": 403
  }
  ```

---

#### 9. [DELETE] Delete Property Listing
- **Method**: `DELETE`
- **URL**: `{{gateway_url}}/api/properties/{{property_id}}`
- **Headers**: `Authorization: Bearer {{agent_token}}`
- **Status Code**: `200 OK`
- **Response**:
  ```json
  {
      "message": "Property deleted successfully",
      "id": 4
  }
  ```

---

### 03. Visit Service

#### 1. [CREATE] Schedule Guided Site Visit
- **Method**: `POST`
- **URL**: `{{gateway_url}}/api/visits`
- **Headers**:
  - `Content-Type: application/json`
  - `Authorization: Bearer {{client_token}}`
- **Body (raw JSON)**:
  ```json
  {
      "propertyId": 1,
      "clientName": "Elena Gilbert",
      "clientEmail": "buyer.elena@example.com",
      "notes": "Interested in a weekend morning guided inspection."
  }
  ```
- **Status Code**: `201 Created`
- **Response**:
  ```json
  {
      "id": 1,
      "propertyId": 1,
      "clientName": "Elena Gilbert",
      "clientEmail": "buyer.elena@example.com",
      "agentEmail": "agent.sarah@primehaven.com",
      "visitDateTime": "2026-11-30T11:00:00",
      "status": "SCHEDULED",
      "notes": "Interested in a weekend morning guided inspection."
  }
  ```
- **Postman Test Script**: Saves `response.id` into `{{visit_id}}`.

---

#### 2. [READ] Get All Scheduled Visits
- **Method**: `GET`
- **URL**: `{{gateway_url}}/api/visits`
- **Headers**: `Authorization: Bearer {{agent_token}}`
- **Status Code**: `200 OK`

---

#### 3. [READ] Get Visit By ID
- **Method**: `GET`
- **URL**: `{{gateway_url}}/api/visits/{{visit_id}}`
- **Headers**: `Authorization: Bearer {{client_token}}`
- **Status Code**: `200 OK`

---

#### 4. [READ] Get Visits Scheduled for a Property
- **Method**: `GET`
- **URL**: `{{gateway_url}}/api/visits/property/1`
- **Headers**: `Authorization: Bearer {{agent_token}}`
- **Status Code**: `200 OK`

---

#### 5. [UPDATE] Complete Visit Appointment
- **Method**: `PUT`
- **URL**: `{{gateway_url}}/api/visits/{{visit_id}}/status?status=COMPLETED`
- **Headers**: `Authorization: Bearer {{agent_token}}`
- **Status Code**: `200 OK`
- **Response**:
  ```json
  {
      "id": 1,
      "status": "COMPLETED"
  }
  ```

---

#### 6. [DELETE] Cancel Visit Appointment
- **Method**: `DELETE`
- **URL**: `{{gateway_url}}/api/visits/{{visit_id}}`
- **Headers**: `Authorization: Bearer {{client_token}}`
- **Status Code**: `200 OK`
- **Response**:
  ```json
  {
      "message": "Visit cancelled successfully",
      "id": 1
  }
  ```

---

### 04. Inquiry Service & Orchestration

#### 1. [CREATE] Submit Buyer Inquiry
- **Method**: `POST`
- **URL**: `{{gateway_url}}/api/inquiries`
- **Headers**:
  - `Content-Type: application/json`
  - `Authorization: Bearer {{client_token}}`
- **Body (raw JSON)**:
  ```json
  {
      "propertyId": 1,
      "clientName": "Elena Gilbert",
      "clientEmail": "buyer.elena@example.com",
      "message": "I would like to inquire about HOA dues and schedule a viewing for the Skyline Luxury Penthouse."
  }
  ```
- **Status Code**: `201 Created`
- **Response**:
  ```json
  {
      "id": 1,
      "propertyId": 1,
      "clientName": "Elena Gilbert",
      "clientEmail": "buyer.elena@example.com",
      "message": "I would like to inquire about HOA dues...",
      "status": "NEW",
      "inquiryDate": "2026-11-29T00:30:00"
  }
  ```
- **Postman Test Script**: Saves `response.id` into `{{inquiry_id}}`.

---

#### 2. [READ] Get All Inquiries
- **Method**: `GET`
- **URL**: `{{gateway_url}}/api/inquiries`
- **Headers**: `Authorization: Bearer {{agent_token}}`
- **Status Code**: `200 OK`

---

#### 3. [READ] Get Inquiry By ID
- **Method**: `GET`
- **URL**: `{{gateway_url}}/api/inquiries/{{inquiry_id}}`
- **Headers**: `Authorization: Bearer {{client_token}}`
- **Status Code**: `200 OK`

---

#### 4. [INTER-SERVICE ORCHESTRATION] Inquiry -> Property -> Visit
*Inquiry Service queries Property Service to verify availability and obtain listing agent details, then calls Visit Service to book the guided site visit.*
- **Method**: `POST`
- **URL**: `{{gateway_url}}/api/inquiries/{{inquiry_id}}/schedule-visit?notes=Buyer%20available%20Saturday%2010am`
- **Headers**: `Authorization: Bearer {{agent_token}}`
- **Status Code**: `200 OK`
- **Response (Orchestrated Pipeline Result)**:
  ```json
  {
      "inquiry": {
          "id": 1,
          "propertyId": 1,
          "clientName": "Elena Gilbert",
          "clientEmail": "buyer.elena@example.com",
          "status": "IN_PROGRESS",
          "agentNotes": "Visit scheduled for 2026-12-01T10:00:00",
          "scheduledVisitId": 1
      },
      "property": {
          "id": 1,
          "title": "Skyline Luxury Penthouse",
          "propertyType": "RESIDENTIAL",
          "status": "AVAILABLE",
          "price": 1850000.00,
          "address": "450 Grand Avenue, Unit 42A",
          "city": "New York",
          "agentEmail": "agent.sarah@primehaven.com"
      },
      "scheduledVisit": {
          "id": 1,
          "propertyId": 1,
          "clientName": "Elena Gilbert",
          "clientEmail": "buyer.elena@example.com",
          "agentEmail": "agent.sarah@primehaven.com",
          "visitDateTime": "2026-12-01T10:00:00",
          "status": "SCHEDULED",
          "notes": "Buyer available Saturday 10am"
      }
  }
  ```

---

#### 5. [AGGREGATED SUMMARY] 360° View of Inquiry + Property + Visit
- **Method**: `GET`
- **URL**: `{{gateway_url}}/api/inquiries/{{inquiry_id}}/summary`
- **Headers**: `Authorization: Bearer {{client_token}}`
- **Status Code**: `200 OK`
- **Response**: Aggregated JSON containing current status of all 3 entities.

---

#### 6. [UPDATE] Resolve Inquiry
- **Method**: `PUT`
- **URL**: `{{gateway_url}}/api/inquiries/{{inquiry_id}}/status?status=RESOLVED&agentNotes=Client%20completed%20viewing%20and%20placed%20formal%20offer`
- **Headers**: `Authorization: Bearer {{agent_token}}`
- **Status Code**: `200 OK`

---

### 05. Service Discovery (Eureka)

#### 1. Get Eureka Registered Microservices
- **Method**: `GET`
- **URL**: `{{eureka_url}}/eureka/apps`
- **Headers**: `Accept: application/json`
- **Status Code**: `200 OK`
- **Response**: Lists all registered applications (`API-GATEWAY`, `AUTH-SERVICE`, `PROPERTY-SERVICE`, `VISIT-SERVICE`, `INQUIRY-SERVICE`).

---

## 5. Automated Token Handling in Postman

You do **not** need to manually copy-paste JWT tokens between requests. Every login or registration request includes an embedded Postman Test Script:

```javascript
pm.test("Status code is 200 or 201", function () {
    pm.expect(pm.response.code).to.be.oneOf([200, 201]);
});

var jsonData = pm.response.json();
if (jsonData.token) {
    if (jsonData.role === "ROLE_AGENT") {
        pm.environment.set("agent_token", jsonData.token);
        console.log("Agent JWT token saved.");
    } else {
        pm.environment.set("client_token", jsonData.token);
        console.log("Client JWT token saved.");
    }
}
```

All subsequent requests automatically read `{{agent_token}}` or `{{client_token}}` via their `Authorization: Bearer {{...}}` header.

---

## 6. How to Run the Entire Collection with Collection Runner

1. In Postman, click on the collection **`PrimeHaven Real Estate Network - Microservices Platform`**.
2. Click the **Run** button (top-right next to Share).
3. Ensure **`PrimeHaven Real Estate Network Environment`** is selected.
4. Click **`Run PrimeHaven Real Estate Network`**.
5. Postman will execute all 20 requests in sequence, automatically managing tokens, creating properties, validating RBAC 403 Forbidden checks, and completing the inter-service booking pipeline with 100% passing test assertions!

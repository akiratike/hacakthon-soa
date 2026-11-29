# PrimeHaven Enterprise Platform (PS032) — College Demonstration Guide

> **Author**: PrimeHaven Real Estate Network Project Team  
> **Course / Assignment**: PS032 – Enterprise Real Estate Listings & Property Inspection Scheduling Platform  
> **Architecture**: Distributed Spring Boot 3.3.5 Microservices with Eureka, Spring Cloud Gateway, JWT Security, & OpenFeign  

---

## 🎯 Demonstration Quick Reference Table

| Step | Component Shown | Interface | URL / Command | Postman Folder |
| :---: | :--- | :--- | :--- | :--- |
| **1-2** | VS Code & Project Structure | VS Code | Open `D:\HACKO SOA BASIC 1` | Explorer Pane |
| **3-4** | Eureka Service Registry | Browser | `http://localhost:8761` | `1. Eureka Server & Discovery` |
| **5** | Auth Service (Registration & Login) | Postman | `POST /api/auth/register` & `login` | `2. JWT Authentication` |
| **6** | JWT Token Extraction | Postman | Auto-extracted into `{{accessToken}}` | Tests tab & Quick Look Eye Icon |
| **7** | Security Rejection (No Token) | Postman | `GET /api/properties` (No Header) | `3. Security & Gateway Rejection` |
| **8** | Authenticated Requests | Postman | `Authorization: Bearer {{accessToken}}` | Header Inspection |
| **9** | Property Service (Full CRUD) | Postman | `POST, GET, PUT, DELETE /api/properties`| `4. Property Service CRUD` |
| **10** | Visit Service (Guided Visits) | Postman | `POST, GET, PUT, DELETE /api/visits` | `5. Visit Service CRUD` |
| **11** | Inquiry & Inter-Service Feign | Postman | `POST /api/inquiries`, `GET /{id}` | `6. Inquiry Service & Inter-Service` |
| **12-13**| Gateway Routing & Load Balancing| Terminal / Postman| `.\start-second-property-instance.ps1` | `4. Property Service -> 5. Load Balancing` |
| **14** | Automated Test Suite | Terminal / Postman| `.\verify-full-platform.ps1` / Runner | Collection Runner (21/21 PASS) |
| **15** | Architecture & Wrap Up | Slides / README | Mermaid Diagrams | Final Conclusion |

---

## 🎬 STEP-BY-STEP TEACHER PRESENTATION SCRIPT

---

### STEP 1: Open the PrimeHaven Project in VS Code
- **What to do**: Open the project folder `D:\HACKO SOA BASIC 1` in VS Code.
- **What to show**: The VS Code editor with all project folders visible in the left sidebar.
- **What to say to your teacher**:
  > *"Good morning, Sir/Ma'am. Today I am presenting our enterprise microservices platform, PrimeHaven Real Estate Network (Project PS032). We built this distributed platform using Java 17/21, Spring Boot 3.3.5, and Spring Cloud 2023.0.3, designed around cloud-native microservice design patterns."*

---

### STEP 2: Show the Microservice Folder Structure
- **What to do**: Expand each directory in the VS Code explorer:
  - `eureka-server/` (Port 8761 – Service Discovery)
  - `api-gateway/` (Port 8080 – Central Entry Point & Client Load Balancing)
  - `auth-service/` (Port 8081 – Security & JWT Token Authority)
  - `property-service/` (Port 8082 – Inventory Management & Listings CRUD)
  - `visit-service/` (Port 8083 – Property Inspection Scheduling)
  - `inquiry-service/` (Port 8084 – Buyer Inquiries & Feign Inter-Service Orchestration)
  - `postman/` & `docker-compose.yml`
- **What to say to your teacher**:
  > *"Here is our modular architecture. Each business capability is completely isolated into its own independent Maven sub-module with its own configuration, embedded H2 database, and business domain models. They communicate via stateless REST APIs, OpenFeign clients, and an API Gateway."*

---

### STEP 3: Start the Microservices Platform
- **What to do**: Open the VS Code integrated terminal (`Ctrl + ~`) and run:
  ```powershell
  .\run-platform.ps1
  ```
  *(Or in VS Code Run & Debug, select **🚀 Run Full PrimeHaven Platform (All 6 Services)** and press `F5`)*.
- **What to show**: The terminal launching the services sequentially and reporting:
  `ALL 6 SERVICES RUNNING SUCCESSFULLY!`
- **What to say to your teacher**:
  > *"We have created a staggered launcher script that brings up the Eureka Discovery Server first, followed by our Auth authority, business microservices, and reactive API Gateway, ensuring zero startup conflicts."*

---

### STEP 4: Open the Eureka Dashboard in Browser
- **What to click**: Open Google Chrome or Microsoft Edge.
- **What URL to open**:
  👉 **`http://localhost:8761`**
- **Expected Output**: The Netflix Eureka dashboard loads. Under **Instances currently registered with Eureka**, show all 5 microservices registered with status **UP**:
  - `API-GATEWAY` (port 8080)
  - `AUTH-SERVICE` (port 8081)
  - `PROPERTY-SERVICE` (port 8082)
  - `VISIT-SERVICE` (port 8083)
  - `INQUIRY-SERVICE` (port 8084)
- **What to say to your teacher**:
  > *"Sir/Ma'am, this is our Netflix Eureka service registry running on port 8761. In production cloud microservices, services do not hardcode IP addresses. Each service dynamically announces its presence to Eureka upon boot. As you can see, all our applications have successfully registered and are in healthy 'UP' status."*

---

### STEP 5: Register and Login in Postman
- **What to do**: Open Postman, select the **`PrimeHaven Environment`** in the top-right dropdown.
- **Requests to send**:
  1. Open folder **`2. JWT Authentication`** $\rightarrow$ Click **`1. Register Agent User`** $\rightarrow$ Click **Send**.
     - **URL**: `http://localhost:8080/api/auth/register`
     - **Status**: `201 Created`
     - **Body**: `{ "email": "agent.sarah@primehaven.com", "role": "ROLE_AGENT" }`
  2. Click **`2. Register Client User`** $\rightarrow$ Click **Send**.
     - **Status**: `201 Created` (Role: `ROLE_CLIENT`).
  3. Click **`3. Login Agent (Auto-saves accessToken)`** $\rightarrow$ Click **Send**.
     - **Status**: `200 OK`
     - **Body**:
       ```json
       {
         "accessToken": "eyJhbGciOiJIUzUxMiJ9...",
         "email": "agent.sarah@primehaven.com",
         "role": "ROLE_AGENT"
       }
       ```
- **What to say to your teacher**:
  > *"Now we test authentication routed through our API Gateway. The Auth Service uses Spring Security with BCrypt hashing for password storage. When an Agent or Client authenticates, the service cryptographically signs an HMAC-SHA512 JWT token containing user identity and granted authorities."*

---

### STEP 6: Show the Auto-Saved JWT Token
- **What to click**:
  1. In the `Login Agent` request, click the **Tests** tab to show the script:
     ```javascript
     var token = pm.response.json().accessToken || pm.response.json().token;
     pm.environment.set("accessToken", token);
     ```
  2. Click the **Eye icon** (Environment Quick Look) in the top-right of Postman.
- **Expected Output**: The `accessToken` environment variable is automatically populated with the live JWT token.
- **What to say to your teacher**:
  > *"Our Postman collection automatically intercepts the access token from the login response and writes it to our environment variable so subsequent requests are authenticated seamlessly without manual copy-pasting."*

---

### STEP 7: Demonstrate Negative Security Rejection (No Token)
- **What request to send**:
  Open folder **`3. Security & Gateway Rejection Tests`** $\rightarrow$ select **`Reject Missing Token`** $\rightarrow$ Click **Send**.
  - **URL**: `http://localhost:8080/api/properties` (No Authorization header)
- **Expected Output**: `401 Unauthorized` with JSON error payload:
  ```json
  {
    "error": "Unauthorized",
    "message": "Missing Authorization Header"
  }
  ```
- Also send **`Reject Fake / Invalid Token`** with an altered token $\rightarrow$ returns `401 Unauthorized`.
- **What to say to your teacher**:
  > *"Notice that security is strictly enforced at our Gateway and microservice filters. When an unauthenticated caller or attacker submits a request without a valid cryptographic token, our Global JWT Gateway Filter rejects the request immediately."*

---

### STEP 8: Demonstrate Authenticated Requests with Bearer Token
- **What request to send**:
  Open folder **`2. JWT Authentication`** $\rightarrow$ select **`4. Validate JWT Token`** $\rightarrow$ Click **Send**.
- **Expected Output**: `200 OK`:
  ```json
  {
    "valid": true,
    "email": "agent.sarah@primehaven.com",
    "role": "ROLE_AGENT"
  }
  ```
- **What to say to your teacher**:
  > *"Now, when we provide the Bearer token in the Authorization header, the request is validated, decoded, and user claims are verified successfully."*

---

### STEP 9: Demonstrate Property Service CRUD
Open folder **`4. Property Service CRUD & Load Balancing`**:

1. **[CREATE]**: Click **`1. [CREATE] Create Property`** $\rightarrow$ Click **Send**.
   - **Status**: `201 Created`
   - **Output**: Returns new property with generated `id` (e.g. 4), `status: AVAILABLE`, `price: 1895000`. Postman stores `propertyId`.
   - *Speak*: *"Here, an authorized Agent creates a luxury penthouse listing in the database."*

2. **[READ ALL]**: Click **`2. [READ] Get All Properties`** $\rightarrow$ Click **Send**.
   - **Status**: `200 OK`
   - *Speak*: *"This endpoint returns all active properties across the platform."*

3. **[READ BY ID]**: Click **`3. [READ] Get Property By ID`** $\rightarrow$ Click **Send**.
   - **Status**: `200 OK`
   - *Speak*: *"We retrieve the specific property by its unique identifier."*

4. **[UPDATE]**: Click **`4. [UPDATE] Update Property`** $\rightarrow$ Click **Send**.
   - **Status**: `200 OK`
   - **Output**: Shows `status` changed to `RESERVED` and price updated to `$1,950,000`.
   - *Speak*: *"The Agent updates listing specifications and marks the status as RESERVED."*

5. **[DELETE]**: Click **`6. [DELETE] Delete Property`** $\rightarrow$ Click **Send**.
   - **Status**: `200 OK`
   - **Output**: `{"message": "Property deleted successfully", "id": ...}`
   - *Speak*: *"Finally, the DELETE operation completes the full CRUD lifecycle."*

---

### STEP 10: Demonstrate Visit Service CRUD (Inspection Scheduling)
Open folder **`5. Visit Service CRUD & Scheduling`**:

1. **[CREATE]**: Click **`1. [CREATE] Schedule Guided Visit`** $\rightarrow$ Click **Send**.
   - **URL**: `http://localhost:8080/api/visits`
   - **Body**: `{ "propertyId": 1, "clientName": "David Miller", "visitDate": "2026-12-15", "visitTime": "14:30" }`
   - **Status**: `201 Created`
   - **What to say**:
     > *"Before scheduling, the Visit Service calls the Property Service via Spring Cloud OpenFeign to verify that the property exists and is not sold. Once verified, it creates the appointment with status SCHEDULED."*

2. **[READ & UPDATE]**:
   - Send **`2. Get All Visits`** $\rightarrow$ `200 OK`
   - Send **`3. Get Visit By ID`** $\rightarrow$ `200 OK`
   - Send **`4. Update Visit`** $\rightarrow$ Updates status to `COMPLETED` $\rightarrow$ `200 OK`.
   - Send **`5. Cancel / Delete Visit`** $\rightarrow$ `200 OK`.

---

### STEP 11: Demonstrate Inquiry Service & Inter-Service Feign Communication
Open folder **`6. Inquiry Service & Inter-Service Feign`**:

1. **[SUBMIT INQUIRY]**: Click **`1. Submit Inquiry`** $\rightarrow$ Click **Send**.
   - **URL**: `http://localhost:8080/api/inquiries`
   - **Status**: `201 Created` (status: `PENDING`).
   - *Speak*: *"A client submits an inquiry regarding HOA fees. The Inquiry Service validates the property existence via Property Service OpenFeign client."*

2. **[INTER-SERVICE COMPOSITE QUERY]**: Click **`3. [INTER-SERVICE] Get Composite Detail`** $\rightarrow$ Click **Send**.
   - **URL**: `http://localhost:8080/api/inquiries/{{inquiryId}}`
   - **Status**: `200 OK`
   - **Output Payload**: Show the combined JSON:
     ```json
     {
       "inquiry": { "id": 1, "subject": "Pricing breakdown...", "status": "PENDING" },
       "property": { "id": 1, "title": "Skyline Luxury Penthouse", "price": 1850000 },
       "relatedVisits": [ { "id": 1, "visitDate": "2026-12-15", "status": "SCHEDULED" } ]
     }
     ```
   - **What to say to your teacher**:
     > *"Sir/Ma'am, this demonstrates our required inter-service chain: Inquiry Service $\rightarrow$ Property Service $\rightarrow$ Visit Service. When fetching the inquiry, the Inquiry Service uses Declarative OpenFeign clients to fetch property metadata and look up scheduled visits, returning a consolidated view without circular dependencies."*

3. **[AGENT RESPONSE]**: Click **`4. Agent Respond to Inquiry`** $\rightarrow$ Click **Send**.
   - **Status**: `200 OK` (status updated to `RESPONDED` with agent note).

---

### STEP 12: Start a Second Property Service Instance (Port 8085)
- **What command to execute**: In the VS Code terminal, run:
  ```powershell
  .\start-second-property-instance.ps1
  ```
- **Expected Output**:
  `Property Service Instance 2 is now running on port 8085.`
- **Browser Check**: Refresh `http://localhost:8761`. Show your teacher that under `PROPERTY-SERVICE`, there are now **2 instances listed** (`localhost:8082` and `localhost:8085`)!
- **What to say to your teacher**:
  > *"To demonstrate horizontal scalability and load balancing, we spin up a second instance of Property Service on port 8085. Notice both register under the exact same service ID: PROPERTY-SERVICE in Eureka."*

---

### STEP 13: Demonstrate API Gateway Load Balancing
- **What request to send**: In Postman, open folder **`4. Property Service`** $\rightarrow$ select **`5. [LOAD BALANCING] Gateway Round-Robin Check`**.
  - **URL**: `http://localhost:8080/api/properties/instance-info`
- **Click Send multiple times**:
  - Show the response header `X-Served-By-Port` and the JSON response:
    - Request 1 returns: `{ "service": "PROPERTY-SERVICE", "port": "8082" }`
    - Request 2 returns: `{ "service": "PROPERTY-SERVICE", "port": "8085" }`
- **What to say to your teacher**:
  > *"Here you can see Spring Cloud Gateway using client-side Spring Cloud LoadBalancer via `lb://PROPERTY-SERVICE`. Requests sent to the single gateway port 8080 are automatically distributed across instance 8082 and instance 8085 in round-robin fashion."*

---

### STEP 14: Show Automated Test Results
- **Option A (Terminal)**: In VS Code terminal, run:
  ```powershell
  .\verify-full-platform.ps1
  ```
  - **Output**: **`TEST SUMMARY: 21 PASSED | 0 FAILED`**!
- **Option B (Postman Collection Runner)**:
  - In Postman, click the three dots `...` next to `PrimeHaven Enterprise Real Estate Platform (PS032)` $\rightarrow$ click **Run collection**.
  - Click **Run PrimeHaven...**.
  - **Show the screen**: All **21 assertions display in GREEN (PASS)**!
- **What to say to your teacher**:
  > *"We have automated our test suite with 21 unit and integration assertions covering Eureka registry, gateway routing, negative token rejection, JWT issuance, complete CRUD operations for Property, Visit, and Inquiry services, and load balancer distribution."*

---

### STEP 15: Architecture Conclusion & Wrap Up
- **What to say**:
  > *"In summary, the PrimeHaven platform fulfills all requirements of PS032:
  > 1. Independent microservices with single-responsibility design.
  > 2. Stateless JWT authentication and role-based access control (CLIENT vs AGENT).
  > 3. Dynamic service discovery using Netflix Eureka.
  > 4. Unified API routing and round-robin load balancing via Spring Cloud Gateway.
  > 5. Reliable inter-service communication via Spring Cloud OpenFeign.
  > 6. Automated testing and containerized Docker deployment.
  > Thank you, Sir/Ma'am! I am happy to answer any questions."*

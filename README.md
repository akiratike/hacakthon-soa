# PS032 – PrimeHaven Enterprise Real Estate Listings & Property Inspection Scheduling Platform

A complete, enterprise-grade, beginner-friendly Spring Boot Microservices Platform built for college assignments, viva, and production demonstration.

---

## 🏛️ System Architecture

```mermaid
flowchart TD
    Client["Client / Postman / Browser<br/>(Consumers)"]
    
    subgraph Registry ["Service Registry"]
        Eureka["Eureka Discovery Server<br/>Port: 8761<br/>http://localhost:8761"]
    end

    subgraph Edge ["Edge & Security"]
        Gateway["Spring Cloud API Gateway<br/>Port: 8080<br/>• JwtAuthenticationFilter<br/>• LoadBalancer (lb://)<br/>• CORS & Route Routing"]
    end

    subgraph CoreServices ["Core Business Microservices"]
        Auth["Auth Service<br/>Port: 8081<br/>• BCrypt Password Hashing<br/>• JWT Generation & Validation<br/>• ROLE_CLIENT & ROLE_AGENT"]
        
        subgraph PropertyCluster ["Property Cluster (Load Balanced)"]
            Property1["Property Service (Inst 1)<br/>Port: 8082"]
            Property2["Property Service (Inst 2)<br/>Port: 8085"]
        end
        
        Visit["Visit Service<br/>Port: 8083<br/>• Inspection Scheduling<br/>• OpenFeign -> PropertyService"]
        
        Inquiry["Inquiry Service<br/>Port: 8084<br/>• Property Inquiry Management<br/>• OpenFeign -> PropertyService<br/>• OpenFeign -> VisitService"]
    end

    Client -->|All API Requests| Gateway

    Gateway -.->|Discover Services| Eureka
    Auth -.->|Register Instance| Eureka
    Property1 -.->|Register Instance| Eureka
    Property2 -.->|Register Instance| Eureka
    Visit -.->|Register Instance| Eureka
    Inquiry -.->|Register Instance| Eureka

    Gateway -->|/api/auth/**| Auth
    Gateway -->|/api/properties/** (Load Balanced)| PropertyCluster
    Gateway -->|/api/visits/**| Visit
    Gateway -->|/api/inquiries/**| Inquiry

    Visit -->|OpenFeign: Check Property Exists| Property1
    Inquiry -->|OpenFeign: Fetch Property Info| Property1
    Inquiry -->|OpenFeign: Fetch Associated Visits| Visit
```

---

## 📦 Microservices Ecosystem & Port Mapping

| Service Name | Port | Spring Cloud ID | Purpose / Role | Database (Default / Prod) |
|---|---|---|---|---|
| **Eureka Server** | `8761` | `EUREKA-SERVER` | Centralized Service Registry & Dashboard | In-Memory |
| **API Gateway** | `8080` | `API-GATEWAY` | Single entry point, JWT validation filter, client-side load balancer | Stateless |
| **Auth Service** | `8081` | `AUTH-SERVICE` | Registration, login, BCrypt password hashing, JWT token issuance | H2 (`authdb`) / MySQL (`primehaven_auth`) |
| **Property Service** | `8082`, `8085` | `PROPERTY-SERVICE` | Full Property CRUD, multi-instance load balancing, status tracking | H2 (`propertydb`) / MySQL (`primehaven_property`) |
| **Visit Service** | `8083` | `VISIT-SERVICE` | Inspection appointment booking, property existence validation | H2 (`visitdb`) / MySQL (`primehaven_visit`) |
| **Inquiry Service** | `8084` | `INQUIRY-SERVICE` | Property inquiries, composite inter-service communication (Inquiry -> Property -> Visit) | H2 (`inquirydb`) / MySQL (`primehaven_inquiry`) |

---

## 🔑 Security & Authorization Matrix

The platform implements standard stateless **JSON Web Token (JWT)** authentication using HMAC-SHA512.

- **JWT Secret**: Shared 256-bit+ secret across Gateway and services.
- **Header format**: `Authorization: Bearer <accessToken>`

| Endpoint | Method | Permitted Roles | Description |
|---|---|---|---|
| `/api/auth/register` | `POST` | Public | Register new user as `CLIENT` or `AGENT` |
| `/api/auth/login` | `POST` | Public | Authenticate user & return signed JWT token |
| `/api/auth/validate` | `GET` | Public / Gateway | Validate token signature & expiry |
| `/api/properties` | `GET` | `CLIENT`, `AGENT` | Browse all property listings |
| `/api/properties/{id}` | `GET` | `CLIENT`, `AGENT` | View specific property details |
| `/api/properties` | `POST` | `AGENT` only | Create a new property listing |
| `/api/properties/{id}` | `PUT` | `AGENT` only | Update property information / status |
| `/api/properties/{id}` | `DELETE` | `AGENT` only | Remove property listing |
| `/api/properties/instance-info` | `GET` | Public | Check which instance port (`8082` or `8085`) served the request |
| `/api/visits` | `POST` | `CLIENT`, `AGENT` | Book a guided property visit |
| `/api/visits` | `GET` | `CLIENT`, `AGENT` | List scheduled visits |
| `/api/visits/{id}` | `GET` | `CLIENT`, `AGENT` | View visit details |
| `/api/visits/property/{id}` | `GET` | `CLIENT`, `AGENT` | Get visits for a specific property (Feign endpoint) |
| `/api/inquiries` | `POST` | `CLIENT` | Submit an inquiry for a property |
| `/api/inquiries` | `GET` | `CLIENT`, `AGENT` | List inquiries |
| `/api/inquiries/{id}` | `GET` | `CLIENT`, `AGENT` | **Composite Endpoint**: Returns inquiry + property details + associated visits |

---

## ⚡ Quick Start: Running the Platform

### Option A: Using PowerShell (Recommended for Windows)

Run the automated one-click launcher:
```powershell
.\run-platform.ps1
```
This script starts all 6 microservices sequentially with `-Xmx256m` memory capping to ensure smooth operation on 8GB/16GB RAM machines.

To test load balancing, launch the second Property Service instance in a separate terminal:
```powershell
.\start-second-property-instance.ps1
```

To stop all services cleanly at any time:
```powershell
.\stop-all-services.ps1
```

### Option B: Using VS Code
1. Open this project folder in VS Code (`d:\HACKO SOA BASIC 1`).
2. Go to the **Run and Debug** tab (`Ctrl+Shift+D`).
3. Select **"▶️ Launch All Microservices"** from the dropdown and hit `F5`.
4. VS Code starts:
   - `1: Eureka Server (8761)`
   - `2: Auth Service (8081)`
   - `3: Property Service (8082)`
   - `4: Visit Service (8083)`
   - `5: Inquiry Service (8084)`
   - `6: API Gateway (8080)`

### Option C: Using Docker Compose
```bash
docker-compose up --build
```

---

## 🧪 Testing & Verification

### 1. Automated Test Script
Run our comprehensive test suite directly from PowerShell:
```powershell
.\verify-full-platform.ps1
```
**Test Results**: 21/21 assertions covering Eureka registration, user registration, JWT generation, invalid token rejection, CRUD operations on all services, OpenFeign inter-service calls, and Gateway load balancing!

### 2. Postman Testing
We provide ready-to-import Postman collections:
- **Collection**: [PrimeHaven_Postman_Collection.json](file:///d:/HACKO%20SOA%20BASIC%201/PrimeHaven_Postman_Collection.json) (or in `postman/PrimeHaven.postman_collection.json`)
- **Environment**: [PrimeHaven_Environment.postman_environment.json](file:///d:/HACKO%20SOA%20BASIC%201/PrimeHaven_Environment.postman_environment.json) (or in `postman/PrimeHaven.postman_environment.json`)

**Features of the Postman Setup:**
1. Import both files into Postman.
2. Select the **"PrimeHaven Local Environment"**.
3. Run the **Auth / Login as Agent** or **Auth / Login as Client** request:
   - The test script automatically saves the returned JWT into the `{{accessToken}}` environment variable.
4. All subsequent requests automatically send `Authorization: Bearer {{accessToken}}`.

---

## ⚖️ How Load Balancing Works

Spring Cloud Gateway uses Spring Cloud LoadBalancer with Eureka:
1. When a request hits `http://localhost:8080/api/properties/instance-info`, Gateway looks up `lb://PROPERTY-SERVICE` in Eureka.
2. Eureka returns all registered instances of `PROPERTY-SERVICE` (`8082` and `8085`).
3. The Gateway applies a Round-Robin algorithm:
   - Request 1 is dispatched to port `8082`.
   - Request 2 is dispatched to port `8085`.
4. Inspect the `X-Served-By-Port` response header or JSON body to verify the alternating ports!

---

## 🗄️ Database Configuration (H2 vs MySQL)

By default, all services use **H2 In-Memory Database** so the project runs immediately on any computer without requiring MySQL installation or root credentials.

Each service includes pre-configured MySQL settings in its `application.yml` (under the `mysql` profile). To switch any service to MySQL:

1. Create the MySQL databases:
   ```sql
   CREATE DATABASE primehaven_auth;
   CREATE DATABASE primehaven_property;
   CREATE DATABASE primehaven_visit;
   CREATE DATABASE primehaven_inquiry;
   ```
2. Activate the MySQL profile when running:
   ```bash
   java -jar property-service/target/property-service-1.0.0-SNAPSHOT.jar --spring.profiles.active=mysql
   ```

---

## 🎓 College Presentation & Viva Guide

For the exact step-by-step presentation script to demonstrate to your professor or viva examiner, refer to:
👉 **[PRESENTATION_GUIDE.md](file:///d:/HACKO%20SOA%20BASIC%201/PRESENTATION_GUIDE.md)**

It provides:
- Exact URLs to open in Chrome (`http://localhost:8761`).
- Exact Postman sequence to run.
- Exact viva explanation sentences for Microservices, Eureka, Gateway, Feign, and JWT.

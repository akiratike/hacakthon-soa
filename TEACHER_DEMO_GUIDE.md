# PrimeHaven Real Estate Network — Teacher Demonstration Script & Guide

---

## 🎯 Demonstration Agenda (5 Minutes Presentation)

1. **Architecture & Project Overview in VS Code** (1 min)
2. **Eureka Service Registry Dashboard** (1 min)
3. **JWT Authentication & Role Security** (1.5 min)
4. **Property Service CRUD with Bearer Tokens** (1.5 min)

---

## 💻 Part 1: How to Run from VS Code

### Option A: One-Click Run (F5)
1. Open this workspace folder `D:\HACKO SOA BASIC 1` in **VS Code**.
2. Press **`Ctrl + Shift + D`** (or click the **Run and Debug** icon on the left sidebar).
3. From the top dropdown menu, select:
   👉 **`🚀 Run PrimeHaven Project (F5)`**
4. Press **`F5`** (or click the green Play triangle).
   - VS Code will boot all 3 microservices simultaneously:
     - `1. Eureka Server (8761)`
     - `2. Auth Service (8081)`
     - `3. Property Service (8082)`

### Option B: Terminal / PowerShell Task
1. In VS Code, open the integrated terminal (`Ctrl + ~`).
2. Run:
   ```powershell
   .\run-minimal.ps1
   ```
   *(This launches the services in the background and sets up logs).*

---

## 🌐 Part 2: Show the Eureka Dashboard (Browser)

1. Open your web browser (Chrome/Edge).
2. Navigate to:
   👉 **`http://localhost:8761`**
3. **What to tell your teacher**:
   > *"Sir/Ma'am, this is our Netflix Eureka Service Registry running on port 8761. In a microservices architecture, services dynamically register themselves here. As you can see under 'Instances currently registered with Eureka', both our **AUTH-SERVICE** (port 8081) and **PROPERTY-SERVICE** (port 8082) are healthy with status **UP**."*

---

## 📬 Part 3: Setting Up Postman (One-Time Import)

1. Open **Postman**.
2. Click **Import** (top left).
3. Drag & drop or select these two files from the project folder:
   - `PrimeHaven_Postman_Collection.json`
   - `PrimeHaven_Environment.postman_environment.json`
4. **IMPORTANT**: Look at the top-right corner of Postman (environment dropdown). Select:
   👉 **`PrimeHaven Environment`**

---

## 🎬 Part 4: Live Postman Demo (Step-by-Step for Teacher)

Follow this order for the most impressive demonstration:

---

### Step 1: Prove Security is Active (Security Test)
- In Postman, open folder **`3. Property Service CRUD`** $\rightarrow$ Click **`6. [SECURITY TEST] Reject Invalid or Missing Token`**.
- Click **Send**.
- **Result**: `403 Forbidden` / `401 Unauthorized`.
- **What to say**:
  > *"First, notice that our Property Service APIs are completely protected. If a client attempts to access property listings without a valid JWT token, Spring Security rejects the request immediately."*

---

### Step 2: Register Users (`ROLE_AGENT` & `ROLE_CLIENT`)
- Open folder **`2. JWT Authentication`** $\rightarrow$ Click **`1. Register Agent`**.
- Click **Send**.
- **Result**: `201 Created` — User registered with role `ROLE_AGENT`.
- Next, click **`2. Register Client`** $\rightarrow$ Click **Send**.
- **Result**: `201 Created` — User registered with role `ROLE_CLIENT`.
- **What to say**:
  > *"Here, our Auth Service hashes passwords using BCrypt and supports role-based registration for both Agents and Clients."*

---

### Step 3: Login & Automatic JWT Token Extraction
- Click **`3. Login User (Auto-saves accessToken)`**.
- Click **Send**.
- **Result**: `200 OK` — Returns `{ "accessToken": "eyJhbGciOi...", "email": "...", "role": "ROLE_AGENT" }`.
- Click the **Tests** tab in Postman to show your teacher the script:
  ```javascript
  var token = pm.response.json().accessToken || pm.response.json().token;
  pm.environment.set("accessToken", token);
  ```
- Click the eye icon (top-right of Postman) to show that `accessToken` is now automatically filled with the live JWT token!
- **What to say**:
  > *"When the user logs in, the Auth Service issues a signed JWT token containing the user identity and role. Our Postman collection automatically captures this token into the `accessToken` variable so we don't have to copy-paste it."*

---

### Step 4: Validate Token
- Click **`4. Validate JWT Token`**.
- Click **Send**.
- **Result**: `200 OK` — `{ "valid": true, "email": "agent.john@primehaven.com", "role": "ROLE_AGENT" }`.
- **What to say**:
  > *"This endpoint validates the cryptographic signature of the token against our secret key."*

---

### Step 5: Execute Full Property CRUD (Using Bearer Token)

Now open **`3. Property Service CRUD`**:

1. **CREATE**: Click **`1. [CREATE] Create Property`** $\rightarrow$ Click **Send**.
   - Show the header: `Authorization: Bearer {{accessToken}}`.
   - **Result**: `201 Created` with property ID.
   - Postman automatically stores this ID in `{{propertyId}}`.
   - **What to say**: *"Now, using our authenticated Bearer token, we create a new luxury penthouse listing in the H2 database."*

2. **READ ALL**: Click **`2. [READ] Get All Properties`** $\rightarrow$ Click **Send**.
   - **Result**: `200 OK` — Returns an array of all active properties.

3. **READ BY ID**: Click **`3. [READ] Get Property By ID`** $\rightarrow$ Click **Send**.
   - **Result**: `200 OK` — Returns the specific property created in step 1.

4. **UPDATE**: Click **`4. [UPDATE] Update Property`** $\rightarrow$ Click **Send**.
   - Show that the title changed to *"Updated Specs"* and price updated to `$1,950,000`.
   - **Result**: `200 OK`.

5. **DELETE**: Click **`5. [DELETE] Delete Property`** $\rightarrow$ Click **Send**.
   - **Result**: `200 OK` — `{"message": "Property deleted successfully"}`.
   - **What to say**: *"Finally, we perform the DELETE operation, completing full CRUD."*

---

## 🏆 Part 5: Grand Finale — Postman Collection Runner

To finish strong:
1. In the left sidebar of Postman, hover over the collection **`PrimeHaven Microservices - Minimal Postman Collection`** and click the **`...`** (three dots) $\rightarrow$ select **Run collection**.
2. Make sure **`PrimeHaven Environment`** is selected.
3. Click the blue button **`Run PrimeHaven Microservices...`**.
4. Show your teacher the screen:
   - **All 11 test assertions show green (PASS)**!
   - Every status code (`200`, `201`, `401/403`) and response body is validated automatically.

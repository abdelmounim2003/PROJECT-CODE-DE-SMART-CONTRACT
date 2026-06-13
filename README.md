# BADConteneur – Blockchain Prototype for Container Control (Casablanca–Algeciras)

This project contains a **Solidity smart contract prototype** called `BADConteneur` designed for a PFE (final year project) on using blockchain to optimize container control between the ports of **Algeciras** and **Casablanca**.

The goal is to show how a smart contract can:
- record control information at the port of origin (Algeciras),
- update seal status at the port of destination (Casablanca),
- decide whether a **second control (re‑inspection)** is necessary,
- support reduction of double controls and improved traceability.

> ⚠️ This is a **didactic prototype**, not a production‑ready contract.

---

## 1. High‑Level Architecture

The overall architecture of the prototype follows a **three‑layer model**:

1. **Presentation Layer (Front‑end / UI – conceptual)**
   - “Algeciras” screen:
     - form to input control result at origin (container ID, conformity, departure seal state) and send it to the blockchain.
   - “Casablanca” screen:
     - form to query container history, update seal on arrival and request a decision (re‑control or fast release).
   - Simple dashboard for authorities (PortNet, Customs, ANP):
     - high‑level view of containers marked as green / at risk, plus KPIs (double‑control rate, decision delays, etc.).

2. **Application Logic Layer (Off‑chain services)**
   - Orchestrates interactions between the UI, the blockchain and external systems (PortNet, customs system, IoT).
   - Services (conceptual):
     - container lifecycle management service,
     - integration service with existing or simulated data sources (customs declarations, documents, GPS/IoT positions),
     - decision service invoking the smart contract to know whether a container can be released quickly or must be re‑controlled.

3. **Data & Blockchain Layer (On‑chain)**
   - Smart contract **`BADConteneur`**:
     - stores critical events related to the container (origin control, seal state at departure and arrival, IoT alerts),
     - exposes a decision function `decisionRecontrole` to determine if a second control is needed.
   - The blockchain is simulated via **Remix VM (JavaScript VM)**, which mimics a local EVM‑compatible chain.

Only the **on‑chain layer** (the smart contract) is implemented in this repository.  
The UI and off‑chain services are simulated manually through Remix calls.

---

## 2. Contract Design

File: `BADConteneur.sol`

### Data Model

- **Enums**
  - `StatutControle` – `{ Inconnu, Conforme, NonConforme }`
  - `StatutScelle` – `{ NonRenseigne, Intact, Ouvert }`

- **Struct**
  - `Conteneur`:
    - `bool existe` – whether the container has been registered
    - `StatutControle controleOrigine`
    - `StatutScelle scelleDepart`
    - `StatutScelle scelleArrivee`
    - `bool alerteIoT`

- **Storage**
  - `mapping(string => Conteneur) conteneurs` – maps a container ID to its on‑chain state.

### Main Functions

1. `enregistrerControleOrigine(string id, bool conforme, bool scelleIntact)`
   - Called (conceptually) by the Algeciras side.
   - Records:
     - control result: compliant / non‑compliant,
     - seal status at departure: intact / open.

2. `mettreAJourScelleArrivee(string id, bool scelleIntact)`
   - Called (conceptually) by the Casablanca side.
   - Updates seal status on arrival.

3. `enregistrerAlerteIoT(string id, bool alerte)`
   - Records an integrity alert, e.g. from sensors (GPS, door opening, etc.).

4. `decisionRecontrole(string id) public view returns (bool)`
   - Decision logic:
     - if no origin data exists → `true` (re‑control required),
     - if origin control is non‑compliant → `true`,
     - if seal on arrival is not intact → `true`,
     - if IoT alert is true → `true`,
     - otherwise (conform, intact seals, no alert) → `false` (no second control needed).

5. `consulterConteneur(string id)`
   - Returns all stored data for a given container to display on the UI.

---

## 3. Environment and Tools

The prototype is meant to run in:

- **Remix IDE** – https://remix.ethereum.org  
  Web‑based IDE for Solidity (no local installation).

- **Solidity compiler** – version `^0.8.0` (for example 0.8.19).

- **JavaScript VM (Remix VM)**  
  - Simulates a local blockchain.
  - No real gas cost, no MetaMask required.

Optional future deployment targets (not required for the PFE prototype):

- EVM testnet with MetaMask (Goerli, Sepolia, etc.).
- A permissioned blockchain (e.g. Hyperledger Fabric) for a real port‑community network.

---

## 4. How to Run the Prototype in Remix IDE

### Step 1 – Open Remix and add the file

1. Open your browser and go to **https://remix.ethereum.org**.
2. In the file explorer (left side), create a new file called `BADConteneur.sol`.
3. Copy‑paste the contract code from `BADConteneur.sol` into that file.

### Step 2 – Compile the contract

1. Go to the **“Solidity Compiler”** tab.
2. Select a compiler version **0.8.x** (e.g. `0.8.19`).
3. Click **“Compile BADConteneur.sol”**.
4. Check that there are no compilation errors.

### Step 3 – Deploy with Remix VM

1. Open the **“Deploy & Run Transactions”** tab.
2. In the **Environment** dropdown, select **“Remix VM (London)”** or similar.
3. Ensure the contract `BADConteneur` is selected.
4. Click **“Deploy”**.
5. A `BADConteneur` instance appears under **“Deployed Contracts”**.

---

## 5. Example Test Scenarios (Functional Tests)

These scenarios correspond to the cases described in the thesis.

### Scenario 1 – Controlled at origin, intact seal at arrival (no re‑control)

1. Call `enregistrerControleOrigine`:
   - `idConteneur = "CONT001"`
   - `conforme = true`
   - `scelleIntact = true`
2. Call `mettreAJourScelleArrivee`:
   - `idConteneur = "CONT001"`
   - `scelleIntact = true`
3. Call `decisionRecontrole("CONT001")`  
   → Expected: **false** (no second control necessary).

### Scenario 2 – Controlled at origin, open seal at arrival (re‑control required)

1. `enregistrerControleOrigine("CONT002", true, true)`
2. `mettreAJourScelleArrivee("CONT002", false)`
3. `decisionRecontrole("CONT002")`  
   → Expected: **true**.

### Scenario 3 – No control recorded at origin

1. Directly call `decisionRecontrole("UNKNOWN")` for an ID never registered.
2. Because `c.existe` is false, the function returns **true** (prudence: full control required).

### Scenario 4 – IoT alert detected

1. `enregistrerControleOrigine("CONT004", true, true)`
2. `mettreAJourScelleArrivee("CONT004", true)`
3. `enregistrerAlerteIoT("CONT004", true)`
4. `decisionRecontrole("CONT004")`  
   → Expected: **true**.

---

## 6. Limitations and Future Improvements

This prototype deliberately omits several production features:

1. **No access control / digital identity**
   - Any address can write data.
   - Future work:
     - Integrate role‑based access control (e.g. `onlyOwner`, `AccessControl`),
     - Connect with a digital identity system for Customs, ANP, PortNet, etc.

2. **No timestamps or events**
   - No use of `block.timestamp` and no `event` declarations.
   - Future work:
     - Add timestamps for each important action,
     - Emit events such as `ControlRecorded`, `SealUpdated`, `IoTAlertRecorded`, `DecisionTaken`,
     - Use them for off‑chain monitoring, audit and dashboards.

3. **Simple decision logic**
   - Binary yes/no decision based on a few conditions.
   - Future work:
     - Introduce a risk score,
     - Include more parameters (type of goods, operator risk profile, historical incidents).

4. **No real integration with PortNet / customs IT systems**
   - All interactions are simulated via Remix.
   - Future work:
     - Develop off‑chain services (APIs, middleware) that connect real systems to this contract.

---

## 7. How to Reference This Work in Your Thesis

You can describe the implementation as:

> “Un prototype de smart contract, dénommé BADConteneur, a été développé en Solidity et déployé dans la machine virtuelle de Remix. Il permet d’enregistrer les contrôles effectués à l’origine, de mettre à jour l’état des scellés à l’arrivée et de décider de la nécessité d’un re‑contrôle, afin de réduire les doubles contrôles sur le corridor Casablanca–Algésiras.”

You can include `BADConteneur.sol` in the annexes of your PFE.

---

## 8. Project Structure

- `BADConteneur.sol` – Solidity smart contract with comments on limitations and perspectives.
- `README_BADConteneur.md` – this documentation explaining the architecture and how to run/tests the contract with Remix IDE.

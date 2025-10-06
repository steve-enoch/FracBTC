# 🏗️ FracBTC — Decentralized Real Estate Investment Protocol

**Bitcoin-native fractional property ownership with automated yield distribution.**
FracBTC enables **trustless real estate tokenization** on Bitcoin’s Layer 2 (Stacks), allowing global investors to own fractional shares in verified properties and receive **rental income directly on-chain**.

Built to democratize institutional-grade real estate access, FracBTC fuses **Bitcoin’s immutability** with **Clarity smart contract logic**, delivering transparent yield flows, secondary trading, and automated compliance for property-backed assets.

---

## 🚀 System Overview

FracBTC establishes a decentralized framework where:

* **Property owners** tokenize verified assets into fractional units represented by digital tokens.
* **Investors** acquire tokens representing partial ownership in income-generating real estate.
* **Rental income** and **appreciation data** are distributed transparently via on-chain logic.
* **Peer-to-peer secondary markets** allow tokenized real estate shares to be freely traded.

The protocol eliminates intermediaries and operational opacity in traditional real estate investment structures, ensuring transparent property management, verifiable yields, and immutable transaction history.

---

## ⚙️ Core Features

| Category                          | Capability                                                                                  |
| --------------------------------- | ------------------------------------------------------------------------------------------- |
| **Property Tokenization**         | Create and verify real-world properties as tokenized assets on Bitcoin L2 (Stacks).         |
| **Fractional Ownership**          | Divide asset ownership into fixed supply tokens, tradable and yield-bearing.                |
| **Automated Rental Distribution** | Trustless income payouts to token holders based on real-time property performance.          |
| **Secondary Market**              | Peer-to-peer exchange for fractional property tokens with platform-fee-based revenue.       |
| **Verifier Framework**            | Controlled registry for trusted property verifiers ensuring integrity of listings.          |
| **Appreciation Tracking**         | On-chain metrics for valuation growth and distribution analytics.                           |
| **Administrative Controls**       | Safe contract-level management including pause/resume, fee tuning, and emergency delisting. |

---

## 🧩 Contract Architecture

### **1. Core Modules**

| Module                         | Purpose                                                                                  |
| ------------------------------ | ---------------------------------------------------------------------------------------- |
| **Property Registry**          | Defines and manages verified property metadata — ownership, valuation, rent, and status. |
| **Verifier Registry**          | Controls authorized entities that can verify and activate property listings.             |
| **Token Ledger**               | Tracks fractional ownership balances and purchase histories per property.                |
| **Rental Distribution Engine** | Automates income allocations and claim tracking for holders.                             |
| **Marketplace Module**         | Manages listings, price offers, trades, and trade history.                               |
| **Governance/Admin Controls**  | Platform-level configuration and safety functions.                                       |

---

### **2. Contract Variables and Maps**

#### **Global Variables**

| Variable                  | Description                                       |
| ------------------------- | ------------------------------------------------- |
| `total-properties`        | Tracks total registered properties.               |
| `platform-fee-percentage` | Global fee (default: 2%).                         |
| `total-platform-fees`     | Aggregated accrued fees available for withdrawal. |
| `contract-paused`         | Global circuit breaker for protocol operations.   |

#### **Core Maps**

| Map                    | Function                                                           |
| ---------------------- | ------------------------------------------------------------------ |
| `properties`           | Stores property metadata and lifecycle state.                      |
| `property-stats`       | Tracks distribution totals, holder counts, and appreciation rates. |
| `token-holdings`       | Ledger of fractional ownership per user per property.              |
| `rental-distributions` | Records rental payout sessions and per-token distribution amounts. |
| `distribution-claims`  | Tracks income claims per holder to prevent double claims.          |
| `token-listings`       | Holds current listings for secondary market sales.                 |
| `trade-history`        | Immutable trade execution record for auditability.                 |
| `authorized-verifiers` | Access control registry for property verification rights.          |

---

## 🔁 Core Data Flow

### **1. Property Lifecycle**

1. **Creation:** Owner calls `create-property` → generates a property record with tokens.
2. **Verification:** Authorized verifier approves via `verify-property` → activates property for investment.
3. **Valuation Update:** Verified property’s value adjusted by verifier using `update-property-value`.

### **2. Investment Process**

1. **Investor Purchase:** Investor calls `purchase-tokens`, transferring STX to property owner and platform fee to contract owner.
2. **Token Allocation:** Tokens are credited to investor’s holdings map entry.

### **3. Income Distribution**

1. **Owner Deposit:** Property owner initiates `distribute-rental-income` with total monthly rent amount.
2. **Holder Claims:** Token holders individually claim yield via `claim-rental-income`.

### **4. Secondary Trading**

1. **Listing:** Holder lists tokens with `list-tokens-for-sale`.
2. **Purchase:** Buyer executes `buy-listed-tokens` → transfers STX, updates token ownership, and records trade.
3. **Delisting:** Listing auto-closes on full sale or can be canceled manually or by admin (`emergency-delist`).

---

## 🔒 Governance and Security

* **Contract Owner Controls:**

  * Add/remove property verifiers.
  * Adjust platform fees (capped at 10%).
  * Pause/unpause contract in emergencies.
  * Withdraw accumulated platform fees.
  * Emergency delist fraudulent or inactive listings.

* **Safety Features:**

  * Reentrancy-resistant distribution and trading logic.
  * Immutable audit trail for all trades and distributions.
  * Parameter validation for every transaction.
  * Controlled verification layer to ensure authenticity of tokenized assets.

---

## 📈 Example Lifecycle

1. **Register Property**

   ```clarity
   (create-property "Sunset Villas" "Lagos, Nigeria" u1000000 u10000 u5000)
   ```

2. **Verify Property (by authorized verifier)**

   ```clarity
   (verify-property u1)
   ```

3. **Investor Purchases Tokens**

   ```clarity
   (purchase-tokens u1 u500)
   ```

4. **Owner Distributes Rent**

   ```clarity
   (distribute-rental-income u1 u20000)
   ```

5. **Holder Claims Yield**

   ```clarity
   (claim-rental-income u1 u1)
   ```

6. **Holder Lists Tokens for Sale**

   ```clarity
   (list-tokens-for-sale u1 u100 u250)
   ```

---

## 🪙 Economic Model

| Flow                              | Description                                                                    |
| --------------------------------- | ------------------------------------------------------------------------------ |
| **Platform Fee**                  | 2% per transaction (configurable up to 10%).                                   |
| **Property Owner Income**         | Receives net proceeds from initial token sales and ongoing rent distributions. |
| **Investor Returns**              | Earn rental yield proportional to token holdings.                              |
| **Verifier Incentive (optional)** | Can be implemented as external reward contracts or off-chain compensation.     |

---

## 🧱 Tech Stack

* **Blockchain:** [Stacks](https://stacks.co) (Bitcoin Layer 2)
* **Language:** [Clarity Smart Contracts](https://docs.stacks.co/write-smart-contracts/clarity)
* **Ledger:** Bitcoin-secured state layer with on-chain STX transactions.
* **Architecture:** Modular Clarity-based contract, auditable and composable for DAO extensions.

---

## 🧪 Future Extensions

* Oracle integration for real-time property valuation.
* DAO governance for verifier onboarding and fee adjustment.
* NFT-based proof-of-ownership badges for verified property investors.
* Multi-asset yield aggregation (cross-property diversification).

---

## 📜 License

This project is licensed under the **MIT License** — feel free to fork, extend, or integrate within open DeFi ecosystems.

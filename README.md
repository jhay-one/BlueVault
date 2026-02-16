# BlueVault

A decentralized derivatives platform for blue economy assets built on Stacks blockchain. BlueVault enables trading of derivatives based on maritime trade indices, aquaculture production, and ocean resource commodities.

## Overview

BlueVault provides a decentralized infrastructure for creating and trading financial derivatives tied to the blue economy sector. The platform supports three primary derivative types covering different aspects of ocean-based economic activities, allowing participants to gain exposure to or hedge against price movements in maritime and ocean resource markets.

## Features

- **Multi-Asset Derivative Support**: Create derivatives for maritime trade, aquaculture, and ocean resources
- **Collateralized Trading**: Secure collateral management system using STX tokens
- **Position Management**: Open and close long or short positions on blue economy derivatives
- **Settlement Mechanism**: Automated derivative settlement at maturity with oracle-based pricing
- **Fee Structure**: Configurable platform fees (default 2.5%)
- **Price Oracle Integration**: Built-in price feed management for underlying assets
- **Security-First Design**: Owner-controlled critical functions with comprehensive error handling

## Technical Specifications

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity 3.0
- **Token Standard**: STX (native Stacks token for collateral)
- **Contract Version**: 1.0.0

### Derivative Types

1. **Maritime Trade (Type 1)**: Derivatives based on maritime shipping indices and trade volumes
2. **Aquaculture (Type 2)**: Derivatives tracking aquaculture production and seafood commodity prices
3. **Ocean Resources (Type 3)**: Derivatives for ocean-based resources including minerals and energy

### Key Parameters

- **Platform Fee**: 2.5% (250 basis points) - configurable up to 10%
- **Collateral Requirement**: 1% of notional value (position-size × strike-price)
- **Settlement**: Block-height based maturity with manual settlement by contract owner

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity smart contract development tool
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Stacks Wallet](https://www.hiro.so/wallet) for deployment and interaction

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd BlueVault
```

2. Navigate to the contract directory:
```bash
cd BlueVault_contract
```

3. Install dependencies:
```bash
npm install
```

4. Run Clarinet console to interact with the contract:
```bash
clarinet console
```

5. Run tests:
```bash
clarinet test
```

## Usage Examples

### Depositing Collateral

Users must deposit STX collateral before opening positions:

```clarity
(contract-call? .BlueVault deposit-collateral u1000000)
;; Deposits 1 STX (1,000,000 micro-STX)
```

### Creating a Derivative

Create a new derivative contract for a blue economy asset:

```clarity
(contract-call? .BlueVault create-derivative
    u1                          ;; derivative-type (MARITIME)
    "BALTIC-DRY-INDEX"         ;; underlying-asset
    u5000                       ;; strike-price
    u100                        ;; notional-amount
    u144)                       ;; maturity-blocks (~1 day)
;; Returns: (ok u0) - derivative ID
```

### Opening a Position

Open a long or short position on a derivative:

```clarity
(contract-call? .BlueVault open-position
    u0          ;; derivative-id
    u50         ;; position-size
    true)       ;; is-long (true for long, false for short)
```

### Checking Collateral Balance

```clarity
(contract-call? .BlueVault get-collateral-balance tx-sender)
;; Returns current collateral balance
```

### Viewing Derivative Details

```clarity
(contract-call? .BlueVault get-derivative u0)
;; Returns derivative information for ID 0
```

### Calculating Position P&L

```clarity
(contract-call? .BlueVault calculate-position-pnl
    u0              ;; derivative-id
    tx-sender       ;; user principal
    u5500)          ;; current-price
;; Returns profit/loss based on position and current price
```

### Closing a Position

```clarity
(contract-call? .BlueVault close-position u0)
;; Closes position for derivative ID 0
```

### Withdrawing Collateral

```clarity
(contract-call? .BlueVault withdraw-collateral u500000)
;; Withdraws 0.5 STX from collateral balance
```

## Contract Functions Documentation

### Public Functions

#### `deposit-collateral`
```clarity
(deposit-collateral (amount uint))
```
Deposits STX tokens as collateral to the vault.

**Parameters:**
- `amount`: Amount of STX in micro-STX (1 STX = 1,000,000 micro-STX)

**Returns:** `(ok amount)` on success

**Errors:**
- `err-invalid-amount (u103)`: Amount must be greater than 0

---

#### `withdraw-collateral`
```clarity
(withdraw-collateral (amount uint))
```
Withdraws STX collateral from the vault.

**Parameters:**
- `amount`: Amount to withdraw in micro-STX

**Returns:** `(ok amount)` on success

**Errors:**
- `err-invalid-amount (u103)`: Amount must be greater than 0
- `err-insufficient-balance (u104)`: Insufficient collateral balance

---

#### `create-derivative`
```clarity
(create-derivative (derivative-type uint) (underlying-asset (string-ascii 50))
                   (strike-price uint) (notional-amount uint) (maturity-blocks uint))
```
Creates a new derivative contract.

**Parameters:**
- `derivative-type`: Type constant (1=Maritime, 2=Aquaculture, 3=Ocean Resource)
- `underlying-asset`: Asset identifier (max 50 characters)
- `strike-price`: Strike price in base units
- `notional-amount`: Notional size of the derivative
- `maturity-blocks`: Number of blocks until maturity

**Returns:** `(ok derivative-id)` - Unique ID of created derivative

**Errors:**
- `err-invalid-parameters (u108)`: Invalid type, price, amount, or maturity

---

#### `open-position`
```clarity
(open-position (derivative-id uint) (position-size uint) (is-long bool))
```
Opens a trading position on a derivative.

**Parameters:**
- `derivative-id`: ID of the derivative contract
- `position-size`: Size of the position
- `is-long`: true for long position, false for short

**Returns:** `(ok true)` on success

**Errors:**
- `err-not-found (u101)`: Derivative doesn't exist
- `err-invalid-amount (u103)`: Position size must be greater than 0
- `err-insufficient-balance (u104)`: Insufficient collateral
- `err-derivative-expired (u105)`: Derivative is expired or settled

---

#### `close-position`
```clarity
(close-position (derivative-id uint))
```
Closes an existing position.

**Parameters:**
- `derivative-id`: ID of the derivative

**Returns:** `(ok true)` on success

**Errors:**
- `err-not-found (u101)`: Position doesn't exist
- `err-derivative-expired (u105)`: Derivative already settled

---

#### `settle-derivative`
```clarity
(settle-derivative (derivative-id uint) (settlement-price uint))
```
Settles a derivative at maturity (owner only).

**Parameters:**
- `derivative-id`: ID of the derivative to settle
- `settlement-price`: Final settlement price

**Returns:** `(ok true)` on success

**Errors:**
- `err-owner-only (u100)`: Only contract owner can settle
- `err-not-found (u101)`: Derivative doesn't exist
- `err-derivative-not-mature (u106)`: Maturity not yet reached
- `err-already-exists (u107)`: Already settled
- `err-invalid-parameters (u108)`: Invalid settlement price

---

#### `update-asset-price`
```clarity
(update-asset-price (asset-name (string-ascii 50)) (price uint))
```
Updates the price feed for an asset (owner only).

**Parameters:**
- `asset-name`: Asset identifier
- `price`: Current price

**Returns:** `(ok true)` on success

**Errors:**
- `err-owner-only (u100)`: Only contract owner can update
- `err-invalid-amount (u103)`: Price must be greater than 0

---

#### `set-platform-fee`
```clarity
(set-platform-fee (new-fee uint))
```
Updates platform fee percentage (owner only).

**Parameters:**
- `new-fee`: New fee in basis points (max 1000 = 10%)

**Returns:** `(ok true)` on success

**Errors:**
- `err-owner-only (u100)`: Only contract owner can update
- `err-invalid-parameters (u108)`: Fee exceeds maximum (10%)

---

### Read-Only Functions

#### `get-derivative`
```clarity
(get-derivative (derivative-id uint))
```
Returns derivative contract details.

**Returns:** Derivative data or none

---

#### `get-position`
```clarity
(get-position (derivative-id uint) (user principal))
```
Returns user's position in a derivative.

**Returns:** Position data or none

---

#### `get-collateral-balance`
```clarity
(get-collateral-balance (user principal))
```
Returns user's collateral balance.

**Returns:** Balance in micro-STX

---

#### `get-asset-price`
```clarity
(get-asset-price (asset-name (string-ascii 50)))
```
Returns current price for an asset.

**Returns:** Price data with last update block or none

---

#### `get-derivative-nonce`
```clarity
(get-derivative-nonce)
```
Returns the current derivative ID counter.

**Returns:** `(ok nonce)`

---

#### `get-platform-fee`
```clarity
(get-platform-fee)
```
Returns current platform fee percentage.

**Returns:** `(ok fee-percentage)` in basis points

---

#### `calculate-position-pnl`
```clarity
(calculate-position-pnl (derivative-id uint) (user principal) (current-price uint))
```
Calculates profit/loss for a position.

**Parameters:**
- `derivative-id`: Derivative ID
- `user`: User's principal address
- `current-price`: Current market price

**Returns:** `(ok pnl)` - Profit or loss amount

**Errors:**
- `err-not-found (u101)`: Position doesn't exist

---

#### `get-contract-owner`
```clarity
(get-contract-owner)
```
Returns contract owner's principal.

**Returns:** `(ok principal)`

---

## Deployment Guide

### Testnet Deployment

1. Configure your testnet settings in `BlueVault_contract/settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

3. Verify deployment on [Stacks Explorer (Testnet)](https://explorer.stacks.co/?chain=testnet)

### Mainnet Deployment

1. Update mainnet configuration in `BlueVault_contract/settings/Mainnet.toml`

2. Ensure you have sufficient STX for deployment fees

3. Generate deployment plan:
```bash
clarinet deployments generate --mainnet
```

4. Review the deployment plan carefully

5. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

6. Verify on [Stacks Explorer (Mainnet)](https://explorer.stacks.co/?chain=mainnet)

### Post-Deployment Steps

1. **Initialize Price Feeds**: Use `update-asset-price` to set initial prices for supported assets
2. **Configure Platform Fee**: Adjust fee percentage if different from default 2.5%
3. **Document Contract Address**: Record the deployed contract address for frontend integration
4. **Set Up Oracle**: Implement automated price feed updates for underlying assets
5. **Test Critical Functions**: Perform test transactions to verify correct operation

## Security Notes

### Access Control

- **Owner-Only Functions**: Settlement, price updates, and fee configuration are restricted to contract owner
- **Immutable Owner**: Contract owner is set at deployment and cannot be changed
- **No Emergency Stop**: Contract does not include pause functionality - ensure thorough testing before deployment

### Collateral Management

- **Collateral Requirements**: Users must maintain 1% collateral of notional position value
- **No Automatic Liquidation**: System does not automatically liquidate undercollateralized positions
- **Manual Settlement**: Derivatives require manual settlement by contract owner at maturity

### Oracle Dependency

- **Centralized Price Feed**: Current implementation uses owner-controlled price updates
- **Production Recommendation**: Integrate with decentralized oracle networks (e.g., Redstone, Pyth) for production use
- **Price Manipulation Risk**: Manual price updates could be manipulated - consider multi-signature or DAO governance

### Known Limitations

1. **No Partial Closures**: Positions can only be closed entirely, not partially
2. **Single Position Per Derivative**: Users can only hold one position per derivative
3. **No Position Transfers**: Positions cannot be transferred between users
4. **Simplified P&L**: P&L calculation is basic and doesn't account for fees or funding rates
5. **No Margin Calls**: System lacks automated margin call and liquidation mechanisms

### Best Practices

- **Audit Before Mainnet**: Conduct professional security audit before mainnet deployment
- **Start Small**: Begin with low notional values and gradually scale
- **Monitor Collateral**: Regularly check collateral adequacy across all positions
- **Backup Oracle**: Implement redundant price feed sources
- **Governance**: Consider implementing DAO governance for critical parameter updates
- **Insurance Fund**: Establish insurance fund to cover edge cases and system risks

### Error Codes Reference

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Function restricted to contract owner |
| u101 | err-not-found | Requested resource not found |
| u102 | err-unauthorized | Caller not authorized for action |
| u103 | err-invalid-amount | Amount parameter invalid or zero |
| u104 | err-insufficient-balance | Insufficient collateral balance |
| u105 | err-derivative-expired | Derivative expired or already settled |
| u106 | err-derivative-not-mature | Derivative not yet reached maturity |
| u107 | err-already-exists | Resource already exists |
| u108 | err-invalid-parameters | Invalid function parameters |

## Contributing

Contributions are welcome! Please ensure:

- All code follows Clarity best practices
- New features include comprehensive tests
- Documentation is updated accordingly
- Security implications are thoroughly considered

## License

This project is provided as-is for educational and development purposes. Ensure compliance with local regulations before deploying derivatives trading platforms.

## Disclaimer

This smart contract is provided for educational purposes. Trading derivatives involves significant risk. Users should conduct thorough due diligence and consult legal and financial advisors before deploying or using this platform. The developers assume no liability for financial losses or regulatory issues arising from use of this software.

## Support

For questions, issues, or feature requests, please open an issue in the project repository.

---

**Version**: 1.0.0
**Last Updated**: 2026-02-16
**Blockchain**: Stacks
**Language**: Clarity 3.0

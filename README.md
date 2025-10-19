# ArtConsignment

A multi-signature wallet smart contract for art sales requiring artist, gallery, and buyer approval on the Stacks blockchain.

## Description

ArtConsignment is a secure smart contract system designed to facilitate art sales through a three-party approval process. The contract manages consignments between artists, galleries, and buyers, holding funds in escrow until all parties have approved the transaction. This ensures fair and transparent art sales with automated commission distribution.

## Features

- **Three-Party Approval System**: Requires approval from artist, gallery, and buyer before finalizing transactions
- **Secure Escrow**: Holds buyer funds in smart contract escrow until sale confirmation
- **Automated Commission Distribution**: Automatically calculates and distributes gallery commissions and artist payments
- **Consignment Management**: Track multiple artworks per artist and gallery
- **Flexible Pricing**: Artists can update prices before a sale is initiated
- **Buyer Protection**: Buyers can cancel purchases and receive refunds before artist confirms the sale
- **Transparent Payment Breakdown**: View projected payments for all parties before committing
- **Comprehensive Tracking**: Query consignments by artist or gallery

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Clarity Version**: 3
- **Contract Version**: 1.0.0
- **Maximum Consignments per Artist/Gallery**: 100

### Data Structures

The contract maintains the following core data structures:

- **Consignments Map**: Stores all consignment details including parties, artwork info, approvals, and sale status
- **Artist Consignments Map**: Tracks up to 100 consignment IDs per artist
- **Gallery Consignments Map**: Tracks up to 100 consignment IDs per gallery

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Operation restricted to contract owner |
| u101 | err-not-found | Consignment not found |
| u102 | err-already-exists | Resource already exists |
| u103 | err-unauthorized | Caller not authorized for this operation |
| u104 | err-already-approved | Party has already approved |
| u105 | err-not-approved | Required approval missing |
| u106 | err-invalid-price | Price must be greater than zero |
| u107 | err-insufficient-funds | Insufficient funds for operation |
| u108 | err-already-sold | Consignment already sold |
| u109 | err-not-sold | Consignment not yet sold |
| u110 | err-invalid-commission | Commission percent must be 0-100 |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js (v14 or higher)
- Stacks wallet for deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd ArtConsignment
```

2. Navigate to the contract directory:
```bash
cd ArtConsignment_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify the contract:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Creating a Consignment

An artist creates a new consignment with a gallery:

```clarity
(contract-call? .ArtConsignment create-consignment
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM  ;; gallery address
  "Starry Night Reimagined"                      ;; artwork title
  u10000000000                                    ;; price in microSTX (10,000 STX)
  u30                                             ;; 30% gallery commission
)
;; Returns: (ok u0) - consignment ID 0
```

### Gallery Approval

The gallery approves the consignment:

```clarity
(contract-call? .ArtConsignment gallery-approve u0)
;; Returns: (ok true)
```

### Buyer Purchase

A buyer initiates purchase by sending funds to escrow:

```clarity
(contract-call? .ArtConsignment purchase-artwork u0)
;; Transfers 10,000 STX to contract escrow
;; Returns: (ok true)
```

### Artist Confirms Sale

The artist confirms the sale, triggering automatic fund distribution:

```clarity
(contract-call? .ArtConsignment artist-confirm-sale u0)
;; Distributes 7,000 STX to artist and 3,000 STX to gallery
;; Returns: (ok true)
```

### Querying Consignment Details

```clarity
(contract-call? .ArtConsignment get-consignment u0)
;; Returns consignment details including all parties and status
```

### Viewing Payment Breakdown

```clarity
(contract-call? .ArtConsignment get-payment-breakdown u0)
;; Returns:
;; (ok {
;;   total-price: u10000000000,
;;   gallery-commission: u3000000000,
;;   artist-payment: u7000000000
;; })
```

### Canceling a Purchase

A buyer can cancel before artist confirmation:

```clarity
(contract-call? .ArtConsignment cancel-purchase u0)
;; Refunds buyer and resets consignment to available
;; Returns: (ok true)
```

## Contract Functions Documentation

### Public Functions

#### create-consignment
```clarity
(define-public (create-consignment
  (gallery principal)
  (artwork-title (string-ascii 100))
  (price uint)
  (gallery-commission-percent uint))
```
Creates a new art consignment. Artist is automatically set to tx-sender and auto-approved.

**Parameters:**
- `gallery`: Principal address of the gallery
- `artwork-title`: ASCII string up to 100 characters
- `price`: Price in microSTX (must be > 0)
- `gallery-commission-percent`: Gallery commission 0-100%

**Returns:** `(ok consignment-id)` or error

**Authorization:** Anyone (artist)

---

#### gallery-approve
```clarity
(define-public (gallery-approve (consignment-id uint))
```
Gallery approves a consignment, making it available for purchase.

**Parameters:**
- `consignment-id`: ID of the consignment

**Returns:** `(ok true)` or error

**Authorization:** Must be called by the gallery specified in consignment

---

#### purchase-artwork
```clarity
(define-public (purchase-artwork (consignment-id uint))
```
Buyer purchases artwork by sending funds to contract escrow.

**Parameters:**
- `consignment-id`: ID of the consignment

**Returns:** `(ok true)` or error

**Authorization:** Anyone (becomes the buyer)

**Requirements:**
- Gallery must have approved
- Consignment must not already be sold
- Caller must send exact price amount

---

#### artist-confirm-sale
```clarity
(define-public (artist-confirm-sale (consignment-id uint))
```
Artist confirms the sale, triggering automatic distribution of funds from escrow.

**Parameters:**
- `consignment-id`: ID of the consignment

**Returns:** `(ok true)` or error

**Authorization:** Must be called by the artist

**Requirements:**
- All three parties must have approved
- Consignment must be sold but not completed

**Effects:**
- Transfers artist payment to artist
- Transfers gallery commission to gallery
- Marks consignment as completed

---

#### cancel-purchase
```clarity
(define-public (cancel-purchase (consignment-id uint))
```
Buyer cancels purchase and receives a full refund.

**Parameters:**
- `consignment-id`: ID of the consignment

**Returns:** `(ok true)` or error

**Authorization:** Must be called by the buyer

**Requirements:**
- Must be called before artist confirms sale
- Consignment must be in sold state

**Effects:**
- Refunds full amount to buyer
- Resets consignment to available state

---

#### update-price
```clarity
(define-public (update-price (consignment-id uint) (new-price uint))
```
Updates the price of a consignment before it is sold.

**Parameters:**
- `consignment-id`: ID of the consignment
- `new-price`: New price in microSTX (must be > 0)

**Returns:** `(ok true)` or error

**Authorization:** Must be called by the artist

**Requirements:**
- Consignment must not be sold

---

### Read-Only Functions

#### get-consignment
```clarity
(define-read-only (get-consignment (consignment-id uint))
```
Retrieves complete details of a consignment.

**Returns:** Optional consignment object or none

---

#### get-artist-consignments
```clarity
(define-read-only (get-artist-consignments (artist principal))
```
Gets list of all consignment IDs for an artist.

**Returns:** List of consignment IDs (up to 100)

---

#### get-gallery-consignments
```clarity
(define-read-only (get-gallery-consignments (gallery principal))
```
Gets list of all consignment IDs for a gallery.

**Returns:** List of consignment IDs (up to 100)

---

#### get-consignment-count
```clarity
(define-read-only (get-consignment-count)
```
Returns the total number of consignments created.

**Returns:** uint

---

#### is-fully-approved
```clarity
(define-read-only (is-fully-approved (consignment-id uint))
```
Checks if all three parties have approved a consignment.

**Returns:** bool

---

#### get-payment-breakdown
```clarity
(define-read-only (get-payment-breakdown (consignment-id uint))
```
Calculates and returns the payment breakdown for a consignment.

**Returns:** Object with total-price, gallery-commission, and artist-payment

---

## Deployment Guide

### Local Development (Devnet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy and interact with the contract:
```clarity
(contract-call? .ArtConsignment create-consignment ...)
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

3. Verify deployment on [Stacks Explorer](https://explorer.stacks.co/?chain=testnet)

### Mainnet Deployment

1. Review and configure `settings/Mainnet.toml`

2. Ensure thorough testing on testnet first

3. Deploy to mainnet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

4. Verify deployment on [Stacks Explorer](https://explorer.stacks.co/)

**Important:** Mainnet deployments are immutable. Ensure comprehensive testing before deployment.

## Security Notes

### Best Practices

1. **Escrow Security**: Funds are held in the contract itself using `(as-contract tx-sender)` pattern, ensuring secure escrow
2. **Authorization Checks**: All state-changing functions verify caller identity
3. **State Validations**: Functions validate current state before executing (e.g., checking if already sold)
4. **Arithmetic Safety**: Commission calculations use Clarity's safe arithmetic operators
5. **Approval Requirements**: Three-party approval system prevents unauthorized fund distribution

### Known Limitations

1. **Maximum Consignments**: Each artist/gallery can track up to 100 consignments due to list size limits
2. **No Partial Refunds**: Buyers receive full refunds or no refund (no partial refund mechanism)
3. **Fixed Commission**: Gallery commission percentage cannot be changed after consignment creation
4. **Single Buyer**: Only one buyer can attempt purchase at a time
5. **No Dispute Resolution**: Contract does not include arbitration mechanisms for disputes

### Recommendations

- **Test Thoroughly**: Use devnet and testnet extensively before mainnet deployment
- **Start Small**: Begin with smaller transaction values to verify functionality
- **Monitor Gas Costs**: Be aware of transaction costs on mainnet
- **Document Terms**: Maintain off-chain documentation of consignment terms and conditions
- **Legal Compliance**: Ensure compliance with local laws regarding art sales and digital contracts
- **Wallet Security**: Use hardware wallets for high-value transactions
- **Verify Addresses**: Always double-check principal addresses before creating consignments

### Audit Status

This contract has not undergone a formal security audit. Users should conduct their own security review and use at their own risk.

## License

Please refer to the LICENSE file in the repository for licensing information.

## Support

For issues, questions, or contributions, please open an issue in the repository or contact the development team.

---

**Disclaimer**: This smart contract is provided as-is without warranties. Users are responsible for understanding the code and potential risks before use.

# ArtConsignment Smart Contract

## Overview
A multi-signature wallet smart contract for art sales requiring approval from three parties: artist, gallery, and buyer.

## Contract Features

### Core Functionality
1. **Art Consignment Creation** - Artists can create consignments with artwork details and pricing
2. **Multi-Party Approval System** - Requires approval from artist, gallery, and buyer
3. **Escrow System** - Buyer funds are held in contract until all parties approve
4. **Automatic Fund Distribution** - Smart distribution of funds based on commission structure
5. **Cancellation & Refunds** - Buyers can cancel and receive refunds before artist confirmation

### Public Functions

#### `create-consignment`
- **Caller**: Artist
- **Parameters**: gallery, artwork-title, price, gallery-commission-percent
- **Returns**: Consignment ID
- **Description**: Creates a new art consignment (artist auto-approves)

#### `gallery-approve`
- **Caller**: Gallery
- **Parameters**: consignment-id
- **Description**: Gallery approves the consignment terms

#### `purchase-artwork`
- **Caller**: Buyer
- **Parameters**: consignment-id
- **Description**: Buyer purchases artwork and sends funds to escrow

#### `artist-confirm-sale`
- **Caller**: Artist
- **Parameters**: consignment-id
- **Description**: Artist confirms sale and triggers fund distribution

#### `cancel-purchase`
- **Caller**: Buyer
- **Parameters**: consignment-id
- **Description**: Buyer cancels purchase and receives refund

#### `update-price`
- **Caller**: Artist
- **Parameters**: consignment-id, new-price
- **Description**: Artist updates price before sale

### Read-Only Functions

- `get-consignment` - Retrieve consignment details
- `get-artist-consignments` - List all consignments by artist
- `get-gallery-consignments` - List all consignments by gallery
- `get-consignment-count` - Total number of consignments
- `is-fully-approved` - Check if all parties approved
- `get-payment-breakdown` - Calculate commission and artist payment

## Workflow

1. **Artist** creates consignment → auto-approved
2. **Gallery** reviews and approves consignment
3. **Buyer** purchases artwork → funds held in escrow
4. **Artist** confirms sale → funds distributed automatically
   - Artist receives: (price - commission)
   - Gallery receives: (price × commission%)

## Security Features

- Multi-signature approval required
- Funds held in escrow until all approvals
- Buyer refund protection
- Artist cannot confirm sale unless all approvals are in place
- Commission percentage validation (0-100%)
- Price validation (must be > 0)

## Error Codes

- `u100` - Owner only
- `u101` - Not found
- `u102` - Already exists
- `u103` - Unauthorized
- `u104` - Already approved
- `u105` - Not approved
- `u106` - Invalid price
- `u107` - Insufficient funds
- `u108` - Already sold
- `u109` - Not sold
- `u110` - Invalid commission

## Compilation Status
✅ Contract compiles successfully with Clarinet

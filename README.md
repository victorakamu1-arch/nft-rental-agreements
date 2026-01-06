
A blockchain-based system for managing property lease contracts using non-fungible tokens, providing transparent and verifiable rental records on the Stacks blockchain.

## Overview

This smart contract transforms traditional rental agreements into digital assets, where each lease becomes a unique NFT that contains all agreement terms, payment history, and property details. Landlords can mint rental agreements, tenants receive NFTs representing their lease rights, and both parties benefit from an immutable record of their contract.

## Core Features

### Property Management
- Register rental properties with detailed specifications
- Track property availability and lease status
- Store property metadata including address, type, and amenities
- Link properties to their current lease agreements

### Lease Agreement NFTs
- Mint unique NFTs for each rental agreement
- Embed lease terms including duration, rent amount, and deposit
- Transfer lease rights between tenants securely
- Maintain complete history of all lease modifications

### Payment Tracking
- Record monthly rental payments on-chain
- Track payment history and outstanding balances
- Calculate late fees and penalties automatically
- Provide transparent payment verification

### Agreement Lifecycle
- Create new lease agreements with customizable terms
- Activate leases upon tenant acceptance
- Renew existing agreements with updated terms
- Terminate leases at completion or early exit
- Handle security deposit management

### Access Control
- Role-based permissions for landlords and tenants
- Property ownership verification
- Lease holder authentication
- Administrative functions for contract owner

## Technical Specifications

**Blockchain:** Stacks  
**Language:** Clarity  
**Token Standard:** SIP-009 NFT  
**Architecture:** Single contract design  

## Contract Functions

### Administrative
- `initialize-property`: Register new rental property
- `update-property-status`: Modify property availability
- `set-property-metadata`: Update property details

### Lease Operations
- `create-rental-agreement`: Mint new lease NFT
- `accept-agreement`: Tenant confirms lease terms
- `renew-agreement`: Extend lease duration
- `terminate-agreement`: End lease contract
- `transfer-lease`: Move lease to new tenant

### Financial
- `record-payment`: Log rent payment
- `calculate-outstanding`: Check balance due
- `process-late-fee`: Apply penalty charges
- `release-deposit`: Return security deposit
- `claim-deposit`: Landlord claims deposit for damages

### Query Functions
- `get-property-info`: Retrieve property details
- `get-agreement-details`: View lease terms
- `get-payment-history`: Access payment records
- `get-lease-status`: Check agreement state
- `verify-tenant`: Confirm tenant identity

## Data Structures

**Property Records:** Store property ID, owner, address, rent amount, deposit requirement, and current status

**Lease Agreements:** Contain property reference, landlord, tenant, start date, end date, monthly rent, deposit paid, and agreement state

**Payment Logs:** Track payment ID, agreement reference, amount, payment date, and transaction type

**Agreement Status:** Active, pending, expired, terminated, or renewed

## Security Features

- Ownership verification before property operations
- Tenant authentication for payment submissions
- Time-based validation for lease expiration
- Deposit escrow management
- Immutable agreement terms once activated
- Protected transfer functions

## Use Cases

1. **Residential Leasing:** Long-term apartment and house rentals
2. **Commercial Property:** Office and retail space agreements
3. **Vacation Rentals:** Short-term property leases
4. **Subletting:** Secondary tenant arrangements with primary lease holder
5. **Property Management:** Portfolio tracking for multiple properties

## Advantages

- **Transparency:** All parties view the same agreement terms
- **Verification:** Instant proof of lease status and payment history
- **Automation:** Reduced manual processing and paperwork
- **Security:** Tamper-proof records prevent disputes
- **Portability:** Easy transfer of lease rights
- **Accessibility:** 24/7 access to agreement information

## Getting Started

```bash
# Check contract syntax
clarinet check

# Run test suite
npm install
npm test

# Deploy to testnet
clarinet deploy --testnet
```

## Project Structure

```
nft-rental-agreements/
├── contracts/
│   └── rental-agreements.clar
├── tests/
│   └── rental-agreements.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── docs/
│   ├── pr-description.md
│   ├── pr-title.txt
│   └── commit-message.txt
├── Clarinet.toml
├── package.json
└── README.md
```

## Future Enhancements

- Multi-signature requirements for high-value leases
- Dispute resolution mechanisms
- Automated rent collection
- Integration with property inspection records
- Maintenance request tracking
- Insurance policy linking

## License

MIT

## Contributing

Contributions welcome. Please submit pull requests with comprehensive test coverage.

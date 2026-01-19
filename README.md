# SteakChain

A blockchain-based meat product provenance and quality tracking system built on the Stacks blockchain using Clarity smart contracts. SteakChain creates verifiable digital twins for meat products, enabling complete supply chain transparency and food safety assurance.

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Technical Specifications](#technical-specifications)
- [Installation](#installation)
- [Usage Examples](#usage-examples)
- [Contract Functions](#contract-functions)
- [Data Structures](#data-structures)
- [Deployment Guide](#deployment-guide)
- [Security Considerations](#security-considerations)
- [Error Codes](#error-codes)
- [License](#license)

## Overview

SteakChain addresses the critical need for transparency in the meat supply chain by providing:

- **Digital Twin Creation**: Each meat product receives a unique on-chain identity tracking its entire lifecycle
- **Cold Chain Monitoring**: Temperature logging throughout the supply chain ensures proper storage conditions
- **Custody Tracking**: Complete chain of custody from farm to consumer
- **Quality Assurance**: Authorized inspector records with pass/fail status and quality scores
- **Recall Management**: Rapid product recall capabilities for food safety incidents

## Features

### Producer Management
- Register and manage authorized meat producers and processors
- License verification and producer type classification
- Activation/deactivation controls for producer accounts

### Product Lifecycle Tracking
- Create digital twins for meat products with comprehensive metadata
- Track products through six distinct status stages:
  - Created
  - Processed
  - In Transit
  - At Retailer
  - Sold
  - Recalled

### Quality Grading System
- Four-tier USDA-style grading: Prime, Choice, Select, Standard
- Organic certification tracking
- Quality inspection records with scoring (0-100)

### Cold Chain Monitoring
- Temperature logging with valid range validation (-50C to 50C)
- Location-stamped temperature records
- Complete temperature history for each product

### Custody Chain
- Transfer records with timestamps and locations
- Notes field for transfer context
- Complete audit trail of product handlers

### Safety Verification
- Real-time product safety status checks
- Recall status verification
- Inspection history access

## Technical Specifications

| Specification | Value |
|---------------|-------|
| Blockchain | Stacks |
| Smart Contract Language | Clarity |
| Contract Version | 1.0.0 |
| Temperature Range | -50C to 50C |
| Quality Grades | 4 (Prime, Choice, Select, Standard) |
| Product Status States | 6 |

### String Field Limits

| Field | Max Length |
|-------|------------|
| Product Type | 50 characters |
| Origin Farm | 100 characters |
| Animal ID | 50 characters |
| Location | 100 characters |
| Notes | 200 characters |
| Producer Name | 100 characters |
| License Number | 50 characters |
| Certification ID | 50 characters |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Stacks Wallet](https://www.hiro.so/wallet) for deployment

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-username/SteakChain.git
cd SteakChain
```

2. Install dependencies:
```bash
cd SteakChain_contract
npm install
```

3. Run tests:
```bash
clarinet test
```

4. Start the local development console:
```bash
clarinet console
```

## Usage Examples

### Register a Producer

Only the contract owner can register producers:

```clarity
(contract-call? .SteakChain register-producer
    'ST1PRODUCER123...
    "Premium Farms Inc"
    "LIC-2024-001"
    "cattle-ranch"
)
```

### Create a Product

Registered producers can create new product records:

```clarity
(contract-call? .SteakChain create-product
    "ribeye-steak"           ;; product-type
    "Green Valley Farm"       ;; origin-farm
    "CATTLE-2024-0001"       ;; animal-id
    u150000                  ;; slaughter-date (block height)
    u450                     ;; weight-grams
    u1                       ;; quality-grade (PRIME)
    true                     ;; is-organic
    "USDA-ORG-12345"         ;; certification-id
)
```

### Record Temperature

Current holders can log temperature readings:

```clarity
(contract-call? .SteakChain record-temperature
    u1                       ;; product-id
    4                        ;; temperature-celsius
    "Distribution Center A"  ;; location
)
```

### Transfer Custody

Transfer product to a new holder:

```clarity
(contract-call? .SteakChain transfer-custody
    u1                           ;; product-id
    'ST1RETAILER456...           ;; new-holder
    "Main Street Market"         ;; location
    "Refrigerated truck #42"     ;; notes
)
```

### Record Quality Inspection

Authorized inspectors can record inspections:

```clarity
(contract-call? .SteakChain record-inspection
    u1                           ;; product-id
    true                         ;; passed
    "Color and marbling excellent" ;; notes
    u95                          ;; quality-score
)
```

### Query Product Provenance

Get complete provenance summary:

```clarity
(contract-call? .SteakChain get-provenance-summary u1)
```

### Verify Product Safety

Check if a product is safe for consumption:

```clarity
(contract-call? .SteakChain verify-product-safety u1)
```

## Contract Functions

### Administrative Functions

| Function | Access | Description |
|----------|--------|-------------|
| `register-producer` | Owner | Register a new producer/processor |
| `deactivate-producer` | Owner | Deactivate a producer account |
| `authorize-inspector` | Owner | Grant inspector privileges |
| `revoke-inspector` | Owner | Remove inspector privileges |

### Product Management Functions

| Function | Access | Description |
|----------|--------|-------------|
| `create-product` | Registered Producer | Create a new product digital twin |
| `update-product-status` | Current Holder | Update product lifecycle status |
| `recall-product` | Owner/Producer | Mark product as recalled |

### Tracking Functions

| Function | Access | Description |
|----------|--------|-------------|
| `record-temperature` | Current Holder | Log temperature reading |
| `transfer-custody` | Current Holder | Transfer product to new holder |
| `record-inspection` | Authorized Inspector | Record quality inspection |

### Read-Only Functions

| Function | Description |
|----------|-------------|
| `get-product` | Get full product details |
| `get-product-status` | Get current status code |
| `get-temperature-log` | Get specific temperature entry |
| `get-temperature-log-count` | Get total temperature logs for product |
| `get-custody-transfer` | Get specific custody transfer record |
| `get-custody-transfer-count` | Get total transfers for product |
| `get-inspection` | Get specific inspection record |
| `get-inspection-count` | Get total inspections for product |
| `get-producer` | Get producer registration details |
| `is-producer-active` | Check if producer is active |
| `is-inspector-authorized` | Check inspector authorization |
| `get-total-products` | Get total products tracked |
| `get-current-product-id` | Get last assigned product ID |
| `get-provenance-summary` | Get complete product provenance |
| `verify-product-safety` | Verify product safety status |

## Data Structures

### Product Record

```clarity
{
    producer: principal,
    product-type: (string-ascii 50),
    origin-farm: (string-ascii 100),
    animal-id: (string-ascii 50),
    slaughter-date: uint,
    weight-grams: uint,
    quality-grade: uint,
    status: uint,
    current-holder: principal,
    created-at: uint,
    last-updated: uint,
    is-organic: bool,
    certification-id: (string-ascii 50)
}
```

### Temperature Log Entry

```clarity
{
    temperature-celsius: int,
    recorded-at: uint,
    recorded-by: principal,
    location: (string-ascii 100)
}
```

### Custody Transfer Record

```clarity
{
    from-holder: principal,
    to-holder: principal,
    transferred-at: uint,
    location: (string-ascii 100),
    notes: (string-ascii 200)
}
```

### Quality Inspection Record

```clarity
{
    inspector: principal,
    inspection-date: uint,
    passed: bool,
    notes: (string-ascii 200),
    quality-score: uint
}
```

## Deployment Guide

### Local Testing

1. Start Clarinet console:
```bash
cd SteakChain_contract
clarinet console
```

2. Run unit tests:
```bash
clarinet test
```

### Testnet Deployment

1. Configure your deployer wallet in `settings/Devnet.toml` or `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Ensure thorough testing on testnet
2. Update `settings/Mainnet.toml` with production configuration
3. Deploy:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

## Security Considerations

### Access Control

- **Contract Owner**: The deploying address has exclusive rights to manage producers and inspectors. This address cannot be changed after deployment.
- **Registered Producers**: Only active, registered producers can create new product records.
- **Authorized Inspectors**: Quality inspections can only be recorded by explicitly authorized addresses.
- **Current Holders**: Temperature logging, status updates, and custody transfers require current holder authorization.

### Data Integrity

- All timestamps use `stacks-block-height` for tamper-proof chronological ordering
- Product records are immutable once created; only status and holder can be updated
- Recalled products cannot have status updates or new temperature/custody records
- Temperature validation prevents invalid readings outside realistic ranges

### Best Practices

1. **Key Management**: Secure all private keys, especially the contract owner key
2. **Producer Vetting**: Thoroughly verify producer credentials before registration
3. **Inspector Training**: Ensure inspectors understand proper inspection protocols
4. **Regular Audits**: Periodically review authorized producers and inspectors
5. **Recall Procedures**: Establish clear protocols for initiating product recalls

### Limitations

- Once deployed, the contract owner cannot be changed
- Product records cannot be deleted, only recalled
- String field lengths are fixed and cannot be extended
- No built-in mechanism for contract upgrades

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller lacks required permissions |
| u101 | ERR-PRODUCT-NOT-FOUND | Product ID does not exist |
| u102 | ERR-PRODUCT-ALREADY-EXISTS | Product ID already registered |
| u103 | ERR-INVALID-STATUS | Invalid status code provided |
| u104 | ERR-PRODUCER-NOT-REGISTERED | Producer not registered or inactive |
| u105 | ERR-INVALID-TEMPERATURE | Temperature outside valid range |
| u106 | ERR-PRODUCT-RECALLED | Operation not allowed on recalled product |
| u107 | ERR-INVALID-INPUT | Invalid input parameter |

## Status Codes

| Code | Constant | Description |
|------|----------|-------------|
| u1 | STATUS-CREATED | Product initially created |
| u2 | STATUS-PROCESSED | Processing complete |
| u3 | STATUS-IN-TRANSIT | Product in transportation |
| u4 | STATUS-AT-RETAILER | Arrived at retail location |
| u5 | STATUS-SOLD | Product sold to consumer |
| u6 | STATUS-RECALLED | Product recalled for safety |

## Quality Grades

| Code | Constant | Description |
|------|----------|-------------|
| u1 | GRADE-PRIME | Highest quality grade |
| u2 | GRADE-CHOICE | High quality grade |
| u3 | GRADE-SELECT | Standard quality grade |
| u4 | GRADE-STANDARD | Basic quality grade |

## License

This project is licensed under the MIT License - see the LICENSE file for details.

---

For questions or support, please open an issue in the repository.

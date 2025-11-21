# CarbonCredit - Carbon Offset Marketplace

A transparent blockchain-based carbon credit marketplace for tracking, trading, and retiring carbon offsets with verified environmental impact.

## Overview

CarbonCredit enables project developers to tokenize carbon offset projects, companies to purchase and retire carbon credits, and all participants to transparently track environmental impact on-chain.

## Features

### Core Functionality
- **Project Registration**: Register carbon offset projects with verification standards
- **Credit Minting**: Issue tokenized carbon credits from verified projects
- **Credit Trading**: Transfer credits between participants
- **Credit Retirement**: Permanently retire credits with certificates
- **Emissions Tracking**: Record and monitor company carbon footprints
- **Verification System**: Project verification by contract owner
- **Impact Measurement**: Track total CO2 offset in kilograms

### Key Features
- ✅ Transparent on-chain verification and provenance
- ✅ Multiple verification standards support
- ✅ Vintage year tracking for carbon credits
- ✅ Retirement certificates for proof of offset
- ✅ Company carbon footprint dashboard
- ✅ Real-time marketplace statistics
- ✅ Immutable retirement records

## Contract Architecture

### Data Structures

#### Carbon Projects
Core information about offset projects:
- Project developer principal
- Name, location, and project type
- Verification standard (e.g., VCS, Gold Standard)
- Total credits issued
- Verification and active status
- Creation timestamp

#### Credit Batches
Tokenized carbon credit batches:
- Associated project ID
- Current owner
- Total and available credit counts
- Vintage year (year credits were generated)
- Price per credit
- CO2 offset per credit (in kg)
- Verification hash for authenticity
- Retirement status

#### Credit Holdings
Tracks individual holdings:
- Maps holder principal + batch ID to credit amount
- Supports fractional ownership
- Updated on transfers and retirements

#### Retirement Certificates
Permanent records of retired credits:
- Associated batch ID
- Principal who retired credits
- Number of credits retired
- Total CO2 offset achieved
- Retirement reason/beneficiary
- Retirement timestamp

#### Company Footprints
Carbon accounting for organizations:
- Total emissions reported
- Total CO2 offset through retirements
- List of retirement certificates (up to 20)
- Last update timestamp

## Public Functions

### Project Management

#### `register-project`
```clarity
(register-project
  (name (string-ascii 128))
  (location (string-ascii 128))
  (project-type (string-ascii 64))
  (verification-standard (string-ascii 64)))
```
Register a new carbon offset project. Anyone can register, but projects must be verified before credits can be minted.

**Project Types**: Forestry, Renewable Energy, Methane Capture, etc.  
**Verification Standards**: VCS, Gold Standard, CAR, ACR, etc.

**Returns**: `(ok project-id)`

#### `verify-project`
```clarity
(verify-project (project-id uint))
```
Verify a registered project. **Owner-only function.** Once verified, the project developer can mint credits.

**Returns**: `(ok true)`

### Credit Operations

#### `mint-credits`
```clarity
(mint-credits
  (project-id uint)
  (total-credits uint)
  (vintage-year uint)
  (price-per-credit uint)
  (co2-per-credit uint)
  (verification-hash (string-ascii 64)))
```
Mint a new batch of carbon credits from a verified project. Only the project developer can mint credits.

**Parameters**:
- `co2-per-credit`: Kilograms of CO2 offset per credit (e.g., 1000 = 1 metric ton)
- `vintage-year`: Year the carbon reduction occurred
- `verification-hash`: IPFS or external verification document hash

**Returns**: `(ok batch-id)`

#### `transfer-credits`
```clarity
(transfer-credits
  (batch-id uint)
  (recipient principal)
  (amount uint))
```
Transfer credits to another principal. Credits must not be retired.

**Returns**: `(ok true)`

#### `retire-credits`
```clarity
(retire-credits
  (batch-id uint)
  (amount uint)
  (reason (string-ascii 256)))
```
Permanently retire credits to offset carbon emissions. Issues a retirement certificate and updates company footprint.

**Reason Examples**: "2024 Company Operations", "Event Carbon Neutrality", "Product Lifecycle Offset"

**Returns**: `(ok certificate-id)`

#### `update-credit-price`
```clarity
(update-credit-price
  (batch-id uint)
  (new-price uint))
```
Update the price per credit for a batch. Only the batch owner can update pricing.

**Returns**: `(ok true)`

### Emissions Tracking

#### `report-emissions`
```clarity
(report-emissions (emissions-amount uint))
```
Report company emissions in kilograms of CO2. Updates company footprint for carbon accounting.

**Returns**: `(ok true)`

## Read-Only Functions

### `get-project`
Retrieve complete project information by project ID.

### `get-credit-batch`
Retrieve batch details including available credits and pricing.

### `get-credit-balance`
```clarity
(get-credit-balance (holder principal) (batch-id uint))
```
Check credit balance for a specific holder and batch.

### `get-certificate`
Retrieve retirement certificate details by certificate ID.

### `get-company-footprint`
```clarity
(get-company-footprint (company principal))
```
Get complete carbon accounting data for a company including emissions, offsets, and certificates.

### `get-marketplace-stats`
Retrieve global marketplace statistics:
- Total credits minted
- Total credits retired
- Total CO2 offset (in kg)

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | `err-owner-only` | Action restricted to contract owner |
| u101 | `err-not-found` | Resource not found |
| u102 | `err-unauthorized` | Caller not authorized for action |
| u103 | `err-insufficient-credits` | Not enough credits in balance |
| u104 | `err-already-retired` | Credits already retired |
| u105 | `err-not-verified` | Project not yet verified |
| u106 | `err-invalid-amount` | Amount must be greater than zero |

## Events

The contract emits events for all major actions:
- `project-registered`: New project registered
- `project-verified`: Project verified by owner
- `credits-minted`: New credit batch created
- `credits-transferred`: Credits moved between holders
- `credits-retired`: Credits permanently retired
- `emissions-reported`: Company reported emissions
- `price-updated`: Batch price changed

## Usage Examples

### Register and Verify a Project
```clarity
;; Developer registers project
(contract-call? .carbon-credit register-project
  "Amazon Rainforest Conservation"
  "Brazil"
  "Forestry"
  "VCS")

;; Contract owner verifies project
(contract-call? .carbon-credit verify-project u1)
```

### Mint Carbon Credits
```clarity
;; Mint 1000 credits, each offsetting 1 metric ton (1000 kg) CO2
(contract-call? .carbon-credit mint-credits
  u1              ;; project-id
  u1000           ;; total-credits
  u2024           ;; vintage-year
  u50000000       ;; price-per-credit (50 STX in micro-STX)
  u1000           ;; co2-per-credit (1000 kg = 1 metric ton)
  "QmXy...abc")   ;; verification-hash
```

### Trade and Retire Credits
```clarity
;; Transfer 100 credits to a company
(contract-call? .carbon-credit transfer-credits
  u1                        ;; batch-id
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
  u100)                     ;; amount

;; Company retires credits for carbon neutrality
(contract-call? .carbon-credit retire-credits
  u1              ;; batch-id
  u100            ;; amount
  "2024 Annual Operations Offset")
```

### Track Company Footprint
```clarity
;; Report emissions (500 metric tons = 500,000 kg)
(contract-call? .carbon-credit report-emissions u500000)

;; Check footprint
(contract-call? .carbon-credit get-company-footprint tx-sender)
;; Returns: {total-emissions: u500000, total-offset: u100000, certificates: [...], last-updated: ...}
```

## Carbon Accounting

### Credit Standardization
- **1 Credit = Variable CO2**: Each project defines CO2 per credit
- **Common Standard**: 1 credit = 1 metric ton (1000 kg) CO2
- **Flexible Design**: Supports different project methodologies

### Footprint Calculation
```
Net Emissions = Total Emissions - Total Offset
Carbon Neutral = (Total Offset >= Total Emissions)
```

### Verification Flow
1. Developer registers project → Pending state
2. Owner verifies project → Verified state
3. Developer mints credits → Credits available
4. Credits traded/transferred → Market activity
5. Credits retired → Permanent offset recorded

## Security Considerations

- ✅ Only verified projects can mint credits
- ✅ Only project developers can mint from their projects
- ✅ Only batch owners can update pricing
- ✅ Credits cannot be transferred after retirement
- ✅ Retirement is permanent and irreversible
- ✅ All verification hashes are immutable
- ✅ Certificate limit prevents unbounded list growth

## Marketplace Dynamics

### Price Discovery
- Project developers set initial pricing
- Owners can adjust prices based on market demand
- Vintage years may command different prices
- Verification standards affect market value

### Quality Indicators
- Verification standard (VCS, Gold Standard, etc.)
- Vintage year (more recent = potentially more valuable)
- Project type (nature-based vs. technology-based)
- Verification hash for third-party validation

## Integration Examples

### Corporate Carbon Neutrality Program
```clarity
;; 1. Report annual emissions
(contract-call? .carbon-credit report-emissions u1000000) ;; 1000 tons

;; 2. Purchase credits (separate payment logic)
;; ... transfer STX to credit owner ...

;; 3. Receive credits
(contract-call? .carbon-credit transfer-credits batch-id tx-sender u1000)

;; 4. Retire for carbon neutrality
(contract-call? .carbon-credit retire-credits batch-id u1000 "2024 Carbon Neutral Certification")
```

### Voluntary Carbon Market
```clarity
;; List available credits
(contract-call? .carbon-credit get-credit-batch u1)
;; Shows: price-per-credit, available-credits, vintage-year, etc.

;; Purchase and immediately retire
(contract-call? .carbon-credit retire-credits u1 u50 "Personal Carbon Footprint Offset")
```

## Limitations & Constraints

- **Certificate List**: Maximum 20 certificates per company footprint
- **Retirement**: Once retired, credits cannot be unretired
- **Verification**: Only contract owner can verify projects
- **String Lengths**: Fixed maximum lengths for all text fields

## Future Enhancements

- [ ] Multi-signature verification process
- [ ] Automated price discovery mechanisms
- [ ] Batch credit retirement for efficiency
- [ ] Project deactivation/suspension
- [ ] Enhanced reporting and analytics
- [ ] Integration with external registries
- [ ] Fractionalization of high-value credits
- [ ] Escrow for credit purchases
- [ ] Oracle integration for real-time pricing

## Environmental Impact

This contract enables:
- **Transparency**: All retirements permanently recorded
- **Accountability**: Companies can prove carbon neutrality
- **Traceability**: Complete provenance from project to retirement
- **Efficiency**: Reduced administrative overhead in carbon markets
- **Accessibility**: Lower barriers to carbon offset participation

## Standards Compliance

Designed to work with established carbon standards:
- **VCS** (Verified Carbon Standard)
- **Gold Standard**
- **CAR** (Climate Action Reserve)
- **ACR** (American Carbon Registry)
- **CDM** (Clean Development Mechanism)

## Development

### Prerequisites
- Clarinet CLI
- Stacks blockchain node
- Understanding of carbon markets

### Testing
```bash
clarinet test
```

### Deployment
```bash
clarinet deploy
```

## Contributing

Contributions welcome! Areas of interest:
- Enhanced verification mechanisms
- Integration with carbon registries
- Advanced analytics and reporting
- Market-making functionality

## Resources

- [Carbon Markets 101](https://example.com/carbon-markets)
- [Verification Standards](https://example.com/standards)
- [Stacks Documentation](https://docs.stacks.co)

## License

MIT License

---

**Contract Version**: 1.0.0  
**Network**: Stacks Blockchain  
**Language**: Clarity  
**Purpose**: Environmental Impact & Carbon Markets

# BiosphereDAO

Ecological governance contract for preservation funding determinations and natural initiative selection using oracle-fed impact metrics and participatory voting allocation.

## Overview

BiosphereDAO is a decentralized autonomous organization built on the Stacks blockchain that enables transparent, community-driven funding for ecological preservation initiatives. The contract leverages oracle-fed impact metrics to track real-world environmental outcomes and uses participatory voting to allocate preservation funds to impactful projects.

## Features

- **Decentralized Proposal System**: Create and manage ecological initiative proposals with detailed descriptions and funding requirements
- **Weighted Voting Mechanism**: Participatory voting with customizable voting power allocation
- **Oracle Integration**: Authorized oracles provide verified impact metrics for ecological initiatives
- **Impact Metrics Tracking**: Comprehensive tracking of carbon offsets, biodiversity indices, protected areas, and species preservation
- **Treasury Management**: Secure fund management with transparent allocation and disbursement
- **Governance Controls**: Quorum requirements and approval thresholds ensure democratic decision-making
- **Initiative Classification**: Support for multiple initiative types including reforestation, ocean cleanup, and wildlife protection

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Clarity Version**: 3
- **Contract Version**: 1.0.0

### Governance Parameters

- **Minimum Voting Period**: 1,440 blocks (~10 days)
- **Quorum Requirement**: 20% of total voting power
- **Approval Threshold**: 50% of votes cast
- **Impact Score Range**: 0-100

### Contract Components

#### Data Structures

1. **Proposals**: Ecological initiative proposals with funding details, voting period, and impact scores
2. **Votes**: Individual vote records with weight and position
3. **Voting Power**: Registered voting power per participant
4. **Authorized Oracles**: Whitelist of oracles authorized to submit impact metrics
5. **Initiative Impact**: Detailed environmental impact metrics per initiative
6. **Funding Allocations**: Fund allocation and disbursement tracking

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Stacks Wallet](https://www.hiro.so/wallet) for testnet/mainnet deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd BiosphereDAO
```

2. Navigate to the contract directory:
```bash
cd BiosphereDAO_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify contract integrity:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Funding the Treasury

Any participant can contribute STX to the DAO treasury:

```clarity
(contract-call? .BiosphereDAO fund-treasury u1000000) ;; Fund with 1 STX (in microSTX)
```

### Creating a Proposal

Submit a new ecological initiative proposal:

```clarity
(contract-call? .BiosphereDAO create-proposal
    "Amazon Rainforest Reforestation"
    "Plant 10,000 native trees in deforested regions of the Amazon basin to restore biodiversity and carbon sequestration capacity."
    u5000000 ;; Funding amount in microSTX
    "reforestation"
)
```

### Registering Voting Power

The contract owner registers voting power for participants:

```clarity
(contract-call? .BiosphereDAO register-voting-power
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
    u100
)
```

### Voting on a Proposal

Cast a vote on an active proposal:

```clarity
(contract-call? .BiosphereDAO vote u1 true) ;; Vote YES on proposal #1
(contract-call? .BiosphereDAO vote u1 false) ;; Vote NO on proposal #1
```

### Executing an Approved Proposal

After the voting period ends and quorum is met:

```clarity
(contract-call? .BiosphereDAO execute-proposal u1)
```

### Disbursing Funds

Transfer allocated funds to the proposal recipient:

```clarity
(contract-call? .BiosphereDAO disburse-funds u1)
```

### Submitting Impact Metrics (Oracle Only)

Authorized oracles submit verified environmental impact data:

```clarity
(contract-call? .BiosphereDAO submit-impact-metrics
    u1              ;; Proposal ID
    u50000          ;; Carbon offset in kg CO2
    u75             ;; Biodiversity index (0-100)
    u100000         ;; Area protected in square meters
    u15             ;; Number of species protected
)
```

### Updating Impact Score (Oracle Only)

```clarity
(contract-call? .BiosphereDAO update-impact-score u1 u85) ;; Set impact score to 85/100
```

## Contract Functions Documentation

### Public Functions

#### Treasury Management

**`fund-treasury`**
- **Parameters**: `(amount uint)`
- **Description**: Deposit STX into the DAO treasury
- **Returns**: `(ok true)` on success
- **Access**: Public

#### Proposal Management

**`create-proposal`**
- **Parameters**:
  - `title (string-ascii 100)`: Proposal title
  - `description (string-ascii 500)`: Detailed description
  - `funding-amount uint`: Requested funding in microSTX
  - `initiative-type (string-ascii 50)`: Type of initiative
- **Description**: Create a new ecological initiative proposal
- **Returns**: `(ok proposal-id)` on success
- **Access**: Public
- **Validation**: Funding amount must not exceed treasury balance

**`execute-proposal`**
- **Parameters**: `(proposal-id uint)`
- **Description**: Execute a proposal that passed voting
- **Returns**: `(ok true)` on success
- **Access**: Public
- **Requirements**: Voting period ended, quorum met, approval threshold met

**`disburse-funds`**
- **Parameters**: `(proposal-id uint)`
- **Description**: Disburse allocated funds to proposal recipient
- **Returns**: `(ok true)` on success
- **Access**: Public
- **Requirements**: Proposal must be executed, funds not previously disbursed

#### Voting

**`register-voting-power`**
- **Parameters**:
  - `participant principal`: Address to register
  - `power uint`: Voting power amount
- **Description**: Register or update voting power for a participant
- **Returns**: `(ok true)` on success
- **Access**: Owner only

**`vote`**
- **Parameters**:
  - `proposal-id uint`: Proposal to vote on
  - `support bool`: true for YES, false for NO
- **Description**: Cast a vote on an active proposal
- **Returns**: `(ok true)` on success
- **Requirements**: Active voting period, voter has voting power, no duplicate votes

#### Oracle Management

**`authorize-oracle`**
- **Parameters**: `(oracle principal)`
- **Description**: Authorize an oracle to submit impact metrics
- **Returns**: `(ok true)` on success
- **Access**: Owner only

**`revoke-oracle`**
- **Parameters**: `(oracle principal)`
- **Description**: Revoke oracle authorization
- **Returns**: `(ok true)` on success
- **Access**: Owner only

**`update-impact-score`**
- **Parameters**:
  - `proposal-id uint`: Target proposal
  - `score uint`: Impact score (0-100)
- **Description**: Update the impact score for a proposal
- **Returns**: `(ok true)` on success
- **Access**: Authorized oracles only

**`submit-impact-metrics`**
- **Parameters**:
  - `proposal-id uint`: Target proposal
  - `carbon-offset uint`: CO2 offset in kg
  - `biodiversity-index uint`: Index value (0-100)
  - `area-protected uint`: Protected area in square meters
  - `species-protected uint`: Number of species protected
- **Description**: Submit comprehensive impact metrics for an initiative
- **Returns**: `(ok true)` on success
- **Access**: Authorized oracles only

### Read-Only Functions

**`get-proposal`**
- **Parameters**: `(proposal-id uint)`
- **Returns**: Proposal details or none

**`get-voting-power`**
- **Parameters**: `(participant principal)`
- **Returns**: Voting power details or none

**`get-vote`**
- **Parameters**: `(proposal-id uint)`, `(voter principal)`
- **Returns**: Vote record or none

**`get-impact-metrics`**
- **Parameters**: `(proposal-id uint)`
- **Returns**: Impact metrics or none

**`get-funding-allocation`**
- **Parameters**: `(proposal-id uint)`
- **Returns**: Funding allocation details or none

**`is-oracle-authorized`**
- **Parameters**: `(oracle principal)`
- **Returns**: `true` if oracle is authorized, `false` otherwise

**`get-treasury-balance`**
- **Returns**: Current treasury balance in microSTX

**`get-total-proposals`**
- **Returns**: Total number of proposals created

**`get-total-voting-power`**
- **Returns**: Total registered voting power

**`proposal-passed`**
- **Parameters**: `(proposal-id uint)`
- **Returns**: `true` if proposal passed, `false` otherwise

## Deployment Guide

### Local Development (Devnet)

1. Start the local development environment:
```bash
clarinet integrate
```

2. Deploy the contract in the console:
```clarity
::deploy_contract BiosphereDAO
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deploy --testnet
```

3. Verify deployment on the [Stacks Explorer](https://explorer.hiro.so/?chain=testnet)

### Mainnet Deployment

1. Review and configure mainnet settings in `settings/Mainnet.toml`

2. Ensure thorough testing and security audits are complete

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

4. Initialize the contract:
   - Authorize initial oracles
   - Register initial voting power allocations
   - Fund the treasury

## Security Notes

### Access Control

- **Owner-only functions**: `register-voting-power`, `authorize-oracle`, `revoke-oracle`
- **Oracle-only functions**: `update-impact-score`, `submit-impact-metrics`
- **Contract owner** is set to `tx-sender` at deployment and cannot be changed

### Best Practices

1. **Oracle Security**: Only authorize trusted, verified oracle providers
2. **Voting Power**: Carefully manage voting power distribution to prevent governance attacks
3. **Treasury Management**: Monitor treasury balance before creating high-value proposals
4. **Proposal Validation**: Verify proposal details before voting
5. **Impact Verification**: Cross-reference oracle-submitted metrics with external sources

### Known Limitations

- Contract owner is immutable after deployment
- Voting power cannot be decreased, only increased or replaced
- No built-in mechanism for proposal cancellation
- Oracle authorization is binary (active/inactive) with no reputation system
- No slashing mechanism for dishonest oracles

### Error Codes

- `u100`: Owner-only function
- `u101`: Resource not found
- `u102`: Resource already exists
- `u103`: Unauthorized access
- `u104`: Invalid amount
- `u105`: Proposal voting period closed
- `u106`: User already voted
- `u107`: Insufficient funds
- `u108`: Oracle not authorized
- `u109`: Invalid impact score

## Initiative Types

The contract supports various ecological initiative types:

- **Reforestation**: Tree planting and forest restoration projects
- **Ocean Cleanup**: Marine debris removal and ocean health initiatives
- **Wildlife Protection**: Species conservation and habitat protection
- **Carbon Sequestration**: Projects focused on CO2 capture and storage
- **Biodiversity Preservation**: Ecosystem restoration and protection
- **Sustainable Agriculture**: Regenerative farming practices
- **Wetland Restoration**: Marsh and swamp ecosystem recovery

## Contributing

Contributions to improve BiosphereDAO are welcome. Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write comprehensive tests for new functionality
4. Ensure all tests pass with `clarinet test`
5. Submit a pull request with detailed description

## License

This project is licensed under the terms specified in the repository license file.

## Contact and Support

For questions, issues, or collaboration opportunities:

- Open an issue in the repository
- Review existing proposals and documentation
- Join the BiosphereDAO community discussions

## Acknowledgments

BiosphereDAO is built on the Stacks blockchain using Clarity smart contracts. Special thanks to the Stacks and Clarity development communities for their tools and resources.

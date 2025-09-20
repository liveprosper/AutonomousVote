# AutonomousVote

A transparent decision-making system for decentralized organization governance on the Stacks blockchain.

## Overview

AutonomousVote enables decentralized organizations to create proposals, vote on them, and execute decisions transparently using smart contracts. The system implements weighted voting, customizable thresholds, and automated proposal execution based on predefined criteria.

## Features

- **Weighted Voting System**: Members can have different voting weights based on their role or stake
- **Proposal Management**: Create, vote on, and execute proposals with customizable parameters
- **Configurable Thresholds**: Adjustable voting thresholds for proposal passage
- **Time-bound Voting**: Proposals have defined voting periods with minimum duration requirements
- **Transparent Execution**: All voting activities are recorded on-chain for full transparency
- **Access Control**: Owner-controlled member management and system parameters
- **Duplicate Vote Prevention**: Ensures each member can only vote once per proposal

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity v2
- **Epoch**: 2.5
- **Contract Version**: 1.0.0

### Contract Structure

- **Data Variables**: Configurable voting parameters and proposal tracking
- **Maps**: Proposals, votes, and member weights storage
- **Constants**: Error codes and contract owner definition

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) for Clarity development
- Node.js (v16 or higher) for testing
- Stacks wallet for deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd AutonomousVote
```

2. Install dependencies:
```bash
cd AutonomousVote_contract
npm install
```

3. Initialize Clarinet (if not already done):
```bash
clarinet integrate
```

## Usage Examples

### Adding Members

Only the contract owner can add members with voting weights:

```clarity
;; Add a member with voting weight of 10
(contract-call? .AutonomousVote add-member 'SP1234567890ABCDEF principal u10)
```

### Creating Proposals

Members with voting weight > 0 can create proposals:

```clarity
;; Create a proposal with 1440 blocks (~24 hours) voting period
(contract-call? .AutonomousVote create-proposal
    "Treasury Allocation"
    "Allocate 1000 STX for development fund"
    u1440)
```

### Voting on Proposals

```clarity
;; Vote in favor of proposal ID 1
(contract-call? .AutonomousVote vote u1 true)

;; Vote against proposal ID 1
(contract-call? .AutonomousVote vote u1 false)
```

### Executing Proposals

After the voting period ends, anyone can execute the proposal:

```clarity
;; Execute proposal ID 1
(contract-call? .AutonomousVote execute-proposal u1)
```

## Contract Functions

### Public Functions

#### `add-member (member principal) (weight uint)`
- **Access**: Owner only
- **Purpose**: Add or update a member's voting weight
- **Returns**: `(response bool uint)`

#### `create-proposal (title string-ascii-100) (description string-ascii-500) (voting-duration uint)`
- **Access**: Members with weight > 0
- **Purpose**: Create a new proposal for voting
- **Returns**: `(response uint uint)` - proposal ID on success

#### `vote (proposal-id uint) (vote-for bool)`
- **Access**: Members with weight > 0
- **Purpose**: Cast a vote on an active proposal
- **Returns**: `(response bool uint)`

#### `execute-proposal (proposal-id uint)`
- **Access**: Public (after voting period ends)
- **Purpose**: Execute a proposal if it has passed the threshold
- **Returns**: `(response bool uint)`

#### `set-voting-threshold (new-threshold uint)`
- **Access**: Owner only
- **Purpose**: Update the voting threshold (1-100%)
- **Returns**: `(response bool uint)`

#### `set-min-voting-period (new-period uint)`
- **Access**: Owner only
- **Purpose**: Update the minimum voting period in blocks
- **Returns**: `(response bool uint)`

### Read-Only Functions

#### `get-proposal (proposal-id uint)`
- **Returns**: Proposal details including votes, timing, and status

#### `get-vote (proposal-id uint) (voter principal)`
- **Returns**: Vote details for a specific voter and proposal

#### `get-member-weight (member principal)`
- **Returns**: Voting weight of a member (0 if not a member)

#### `get-voting-threshold ()`
- **Returns**: Current voting threshold percentage

#### `get-min-voting-period ()`
- **Returns**: Minimum voting period in blocks

#### `has-proposal-passed (proposal-id uint)`
- **Returns**: Boolean indicating if proposal has reached the threshold

#### `is-voting-active (proposal-id uint)`
- **Returns**: Boolean indicating if voting is still active for a proposal

## Deployment Guide

### Local Development

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy and test the contract:
```clarity
::deploy_contracts
::get_contracts
```

### Testnet Deployment

1. Configure your deployment settings in `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`

2. Deploy to mainnet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

## Testing

Run the test suite:

```bash
npm test
```

Run tests with coverage:

```bash
npm run test:report
```

Watch mode for development:

```bash
npm run test:watch
```

## Security Notes

### Access Controls
- Contract owner has exclusive rights to add members and modify system parameters
- Only members with voting weight > 0 can create proposals and vote
- Duplicate voting is prevented through vote tracking

### Voting Integrity
- All votes are immutable once cast
- Proposal execution is only possible after the voting period ends
- Threshold calculations use weighted votes for fair representation

### Parameter Validation
- Voting thresholds must be between 1-100%
- Voting periods must meet minimum duration requirements
- Member weights must be greater than 0

### Known Limitations
- No mechanism for removing members (weights can only be updated)
- Proposal execution is binary (pass/fail) without partial execution
- No built-in quorum requirements beyond threshold percentage

## Error Codes

- `u100`: Owner-only function called by non-owner
- `u101`: Proposal not found
- `u102`: Unauthorized (non-member or zero weight)
- `u103`: Already voted on this proposal
- `u104`: Voting period has ended
- `u105`: Voting is still active (for execution)
- `u106`: Invalid threshold or parameter value
- `u107`: Proposal already executed

## Contributing

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request

## License

This project is licensed under the ISC License.

## Support

For questions and support, please open an issue in the repository or contact the development team.
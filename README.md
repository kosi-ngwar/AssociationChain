# AssociationChain

A decentralized smart contract framework for managing Homeowners Association (HOA) operations on the Stacks blockchain. AssociationChain provides transparent decision-making through blockchain-based membership management, proposal voting, and fee collection.

## Overview

AssociationChain leverages the Stacks blockchain and Clarity smart contract language to bring transparency, immutability, and trust to HOA management. All operations including member registration, proposal creation, voting, and financial transactions are recorded on-chain, providing an auditable trail for all association activities.

## Features

### Membership Management
- Add and remove HOA members with property ID tracking
- Track member join dates and activity status
- Monitor fee payment history per member
- Query member information and verification

### Proposal System
- Create proposals with customizable voting durations
- Support for detailed proposal titles and descriptions
- Transparent voting with on-chain vote recording
- Automatic proposal status tracking (active, approved, rejected)
- One vote per member per proposal enforcement
- Proposal closure with automatic outcome determination

### Fee Management
- Configurable monthly HOA fees
- On-chain payment tracking with timestamps
- Individual payment history for each member
- Treasury balance management
- Secure withdrawal system for approved expenses

### Governance
- Owner-controlled administrative functions
- Member-only proposal creation
- Democratic voting system with transparent tallying
- Time-bound voting periods with block-based deadlines

## Technical Specifications

### Blockchain Platform
- **Network**: Stacks Blockchain
- **Smart Contract Language**: Clarity v3
- **Development Framework**: Clarinet

### Contract Details
- **Contract Name**: AssociationChain
- **Version**: 1.0.0
- **Clarity Version**: 3
- **Epoch**: Latest

### Key Parameters
- **Default Voting Duration**: 1008 blocks (approximately 7 days with 10-minute block times)
- **Default Monthly Fee**: 1,000,000 microSTX (1 STX)
- **Currency Unit**: microSTX (1 STX = 1,000,000 microSTX)

### Error Codes
| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Operation requires contract owner privileges |
| u101 | err-not-member | Caller is not an active member |
| u102 | err-already-member | Member already exists |
| u103 | err-proposal-not-found | Proposal ID does not exist |
| u104 | err-already-voted | Member has already voted on this proposal |
| u105 | err-voting-closed | Voting period has ended |
| u106 | err-insufficient-funds | Treasury has insufficient balance |
| u107 | err-invalid-amount | Amount is invalid or below minimum |
| u108 | err-proposal-active | Proposal is still in voting period |
| u109 | err-invalid-duration | Voting duration is invalid |

## Installation

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) v1.0.0 or higher
- [Node.js](https://nodejs.org/) v16.0.0 or higher
- [Stacks Wallet](https://www.hiro.so/wallet) for testnet/mainnet deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd AssociationChain
```

2. Navigate to the contract directory:
```bash
cd AssociationChain_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify the installation:
```bash
clarinet check
```

5. Run tests:
```bash
clarinet test
```

## Usage Examples

### Starting a Local Development Environment

```bash
clarinet console
```

### Adding a Member

```clarity
(contract-call? .AssociationChain add-member 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM "Unit-101")
```

### Creating a Proposal

```clarity
(contract-call? .AssociationChain create-proposal
  u"Install Solar Panels"
  u"Proposal to install solar panels on the community center roof to reduce electricity costs by an estimated 40% annually. Estimated cost: 50 STX."
  u1008)
```

### Voting on a Proposal

```clarity
;; Vote in favor (true)
(contract-call? .AssociationChain vote-on-proposal u1 true)

;; Vote against (false)
(contract-call? .AssociationChain vote-on-proposal u1 false)
```

### Paying HOA Fees

```clarity
;; Pay 1 STX (1,000,000 microSTX)
(contract-call? .AssociationChain pay-fee u1000000)
```

### Closing a Proposal

```clarity
(contract-call? .AssociationChain close-proposal u1)
```

### Querying Member Information

```clarity
(contract-call? .AssociationChain get-member-info 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Checking Treasury Balance

```clarity
(contract-call? .AssociationChain get-treasury-balance)
```

## Contract Functions Documentation

### Public Functions

#### Administrative Functions (Owner Only)

**add-member**
```clarity
(define-public (add-member (new-member principal) (property-id (string-ascii 50)))
```
Adds a new member to the HOA with their associated property ID.
- Parameters:
  - `new-member`: Principal address of the new member
  - `property-id`: Property identifier (up to 50 ASCII characters)
- Returns: `(ok true)` on success
- Authorization: Contract owner only

**remove-member**
```clarity
(define-public (remove-member (member principal))
```
Deactivates a member from the HOA.
- Parameters:
  - `member`: Principal address of the member to remove
- Returns: `(ok true)` on success
- Authorization: Contract owner only

**set-monthly-fee**
```clarity
(define-public (set-monthly-fee (new-fee uint))
```
Updates the monthly HOA fee amount.
- Parameters:
  - `new-fee`: New fee amount in microSTX
- Returns: `(ok true)` on success
- Authorization: Contract owner only

**withdraw-from-treasury**
```clarity
(define-public (withdraw-from-treasury (amount uint) (recipient principal))
```
Withdraws funds from the HOA treasury for approved expenses.
- Parameters:
  - `amount`: Amount to withdraw in microSTX
  - `recipient`: Principal address to receive the funds
- Returns: `(ok true)` on success
- Authorization: Contract owner only

#### Member Functions

**create-proposal**
```clarity
(define-public (create-proposal
  (title (string-utf8 100))
  (description (string-utf8 500))
  (voting-duration uint))
```
Creates a new proposal for member voting.
- Parameters:
  - `title`: Proposal title (up to 100 UTF-8 characters)
  - `description`: Detailed description (up to 500 UTF-8 characters)
  - `voting-duration`: Voting period in blocks
- Returns: `(ok proposal-id)` with the new proposal ID
- Authorization: Active members only

**vote-on-proposal**
```clarity
(define-public (vote-on-proposal (proposal-id uint) (vote-for bool))
```
Casts a vote on an active proposal.
- Parameters:
  - `proposal-id`: ID of the proposal to vote on
  - `vote-for`: `true` for yes, `false` for no
- Returns: `(ok true)` on success
- Authorization: Active members only, one vote per proposal

**close-proposal**
```clarity
(define-public (close-proposal (proposal-id uint))
```
Closes a proposal after the voting period ends and determines the outcome.
- Parameters:
  - `proposal-id`: ID of the proposal to close
- Returns: `(ok true)` if approved, `(ok false)` if rejected
- Authorization: Any user (after voting period ends)

**pay-fee**
```clarity
(define-public (pay-fee (amount uint))
```
Pays monthly HOA fees to the treasury.
- Parameters:
  - `amount`: Payment amount in microSTX (must be >= monthly fee)
- Returns: `(ok true)` on success
- Authorization: Active members only

### Read-Only Functions

**get-member-info**
```clarity
(define-read-only (get-member-info (member principal))
```
Retrieves member information including join date, fees paid, active status, and property ID.

**get-proposal**
```clarity
(define-read-only (get-proposal (proposal-id uint))
```
Retrieves complete proposal details including vote counts and status.

**get-vote**
```clarity
(define-read-only (get-vote (proposal-id uint) (voter principal))
```
Retrieves vote details for a specific member on a specific proposal.

**get-payment**
```clarity
(define-read-only (get-payment (member principal) (payment-id uint))
```
Retrieves payment details for a specific member payment transaction.

**get-total-members**
```clarity
(define-read-only (get-total-members)
```
Returns the total number of active members.

**get-proposal-count**
```clarity
(define-read-only (get-proposal-count)
```
Returns the total number of proposals created.

**get-treasury-balance**
```clarity
(define-read-only (get-treasury-balance)
```
Returns the current HOA treasury balance in microSTX.

**get-monthly-fee**
```clarity
(define-read-only (get-monthly-fee)
```
Returns the current monthly fee amount in microSTX.

**check-membership**
```clarity
(define-read-only (check-membership (account principal))
```
Checks if an address is an active member.

**check-proposal-active**
```clarity
(define-read-only (check-proposal-active (proposal-id uint))
```
Checks if a proposal is currently in its voting period.

**get-member-payment-count**
```clarity
(define-read-only (get-member-payment-count (member principal))
```
Returns the total number of payments made by a member.

## Deployment Guide

### Testnet Deployment

1. Configure your Stacks wallet for testnet:
```bash
export STACKS_NETWORK=testnet
```

2. Update the testnet configuration in `AssociationChain_contract/settings/Testnet.toml`

3. Deploy the contract:
```bash
clarinet deployments generate --testnet
clarinet deployments apply -p deployments/<deployment-plan>.yaml
```

### Mainnet Deployment

1. Ensure thorough testing on testnet and devnet

2. Review the mainnet configuration in `AssociationChain_contract/settings/Mainnet.toml`

3. Generate deployment plan:
```bash
clarinet deployments generate --mainnet
```

4. Review the deployment plan carefully

5. Deploy to mainnet:
```bash
clarinet deployments apply -p deployments/<deployment-plan>.yaml --mainnet
```

### Post-Deployment Steps

1. Verify contract deployment on Stacks Explorer
2. Initialize the first members using `add-member`
3. Set appropriate monthly fees with `set-monthly-fee`
4. Document the contract address for member access
5. Set up monitoring for contract events and treasury balance

## Security Notes

### Access Control
- **Owner Functions**: Only the contract deployer can add/remove members, set fees, and withdraw from treasury
- **Member Functions**: Only active members can create proposals, vote, and pay fees
- **Voting Integrity**: Each member can vote only once per proposal
- **Time Locks**: Proposals cannot be closed before their voting period ends

### Best Practices

1. **Member Verification**: Always verify member identity and property ownership before adding to the contract
2. **Proposal Review**: Ensure proposals are reviewed for clarity and validity before voting
3. **Treasury Management**: Implement off-chain governance processes for treasury withdrawal approvals
4. **Fee Setting**: Coordinate fee changes with member communication and consider proposal-based fee adjustments
5. **Regular Audits**: Monitor contract activity and treasury balance regularly
6. **Backup Records**: Maintain off-chain records as supplementary documentation

### Known Limitations

1. **Owner Centralization**: The contract owner has significant control over membership and treasury. Consider implementing multi-signature or DAO-based ownership for production use.
2. **Proposal Execution**: Proposals are informational only; execution of approved proposals must be handled off-chain or through separate contracts.
3. **No Refunds**: Fee payments are final and non-refundable by design.
4. **Block Time Variance**: Voting durations are block-based and may vary in actual time due to Bitcoin block time variability.
5. **No Member Self-Registration**: Members must be added by the contract owner.

### Audit Recommendations

Before production deployment:
- Conduct a professional smart contract audit
- Perform comprehensive testing including edge cases
- Implement emergency pause functionality for critical issues
- Consider upgradeability patterns for future improvements
- Establish clear governance processes for owner actions

## Development

### Project Structure

```
AssociationChain/
├── README.md
└── AssociationChain_contract/
    ├── contracts/
    │   └── AssociationChain.clar
    ├── settings/
    │   ├── Devnet.toml
    │   ├── Testnet.toml
    │   └── Mainnet.toml
    ├── Clarinet.toml
    ├── package.json
    └── tsconfig.json
```

### Running Tests

```bash
cd AssociationChain_contract
clarinet test
```

### Local Development Console

```bash
clarinet console
```

### Code Analysis

```bash
clarinet check
```

## Contributing

Contributions are welcome. Please ensure:
- Code follows Clarity best practices
- All tests pass before submitting
- Documentation is updated for new features
- Security implications are considered and documented

## License

Please refer to the project license file for licensing information.

## Support

For questions, issues, or contributions, please open an issue in the project repository.

## Version History

### v1.0.0
- Initial release
- Core membership management
- Proposal and voting system
- Fee payment and treasury management
- Read-only query functions

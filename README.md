# PublicSpending

A transparent voting system for municipal budget allocation and infrastructure investments built on the Stacks blockchain using Clarity smart contracts.

## Description

PublicSpending enables democratic, transparent municipal budget management through blockchain technology. Municipal residents can register as voters, create budget proposals, vote on spending initiatives, and track fund allocation in real-time. The system ensures accountability and community participation in public financial decisions.

## Features

- **Voter Registration**: Self-registration system for municipal residents
- **Proposal Creation**: Submit budget proposals with detailed descriptions and categories
- **Democratic Voting**: Secure voting mechanism with time-limited voting periods
- **Budget Management**: Real-time tracking of total, allocated, and available budget
- **Administrative Controls**: Multi-level access control for administrators and voters
- **Transparent Execution**: Public tracking of proposal status from creation to execution
- **Category-based Organization**: Proposals organized by categories (infrastructure, education, healthcare, etc.)
- **Vote Validation**: Minimum vote thresholds and approval percentages for proposal passage

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Clarity Version**: 2
- **Epoch**: 2.5
- **Voting Period**: 1008 blocks (approximately 1 week)
- **Minimum Votes Required**: 10 votes
- **Minimum Approval Percentage**: 60%

## Project Structure

```
PublicSpending_contract/
├── contracts/
│   └── PublicSpending.clar          # Main smart contract
├── tests/
│   └── PublicSpending.test.ts       # Test suite
├── settings/
│   ├── Devnet.toml                  # Development network settings
│   ├── Testnet.toml                 # Testnet configuration
│   └── Mainnet.toml                 # Mainnet configuration
├── Clarinet.toml                    # Project configuration
└── package.json                     # Dependencies and scripts
```

## Installation

### Prerequisites

- [Clarinet](https://docs.hiro.so/clarinet) - Clarity smart contract development tool
- [Node.js](https://nodejs.org/) (v16 or higher)
- [Stacks CLI](https://docs.stacks.co/docs/cli)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd PublicSpending
```

2. Navigate to the contract directory:
```bash
cd PublicSpending_contract
```

3. Install dependencies:
```bash
npm install
```

4. Run tests:
```bash
clarinet test
```

## Usage Examples

### Contract Deployment and Initialization

```clarity
;; Initialize the contract with a municipal budget (only contract owner)
(contract-call? .PublicSpending initialize-budget u1000000) ;; 1,000,000 STX budget
```

### Voter Registration

```clarity
;; Register as a municipal voter (self-registration)
(contract-call? .PublicSpending register-as-voter)
```

### Creating a Proposal

```clarity
;; Create a new budget proposal
(contract-call? .PublicSpending create-proposal
  "New Community Park"
  "Build a 5-acre community park with playground equipment, walking trails, and picnic areas for families and residents"
  u50000 ;; 50,000 STX
  "infrastructure"
)
```

### Voting on Proposals

```clarity
;; Vote yes on proposal ID 1
(contract-call? .PublicSpending vote-on-proposal u1 true)

;; Vote no on proposal ID 1
(contract-call? .PublicSpending vote-on-proposal u1 false)
```

### Finalizing and Executing Proposals

```clarity
;; Finalize proposal after voting period ends
(contract-call? .PublicSpending finalize-proposal u1)

;; Execute passed proposal (administrators only)
(contract-call? .PublicSpending execute-proposal u1)
```

## Contract Functions

### Public Functions

#### Administrative Functions
- `initialize-budget(initial-budget: uint)` - Set initial municipal budget (owner only)
- `add-administrator(admin: principal)` - Add municipal administrator (owner only)

#### Voter Functions
- `register-as-voter()` - Self-register as a municipal voter
- `create-proposal(title, description, amount, category)` - Create new budget proposal
- `vote-on-proposal(proposal-id: uint, vote-yes: bool)` - Cast vote on active proposal
- `finalize-proposal(proposal-id: uint)` - Finalize proposal after voting period
- `execute-proposal(proposal-id: uint)` - Execute passed proposal (administrators only)

### Read-Only Functions

#### Proposal Information
- `get-proposal(proposal-id: uint)` - Get complete proposal details
- `get-proposal-vote-summary(proposal-id: uint)` - Get voting statistics for proposal
- `get-next-proposal-id()` - Get the next available proposal ID

#### User Information
- `get-user-vote(proposal-id: uint, voter: principal)` - Get user's vote on specific proposal
- `is-registered-voter(voter: principal)` - Check if address is registered voter
- `is-administrator(admin: principal)` - Check if address has administrator privileges

#### Budget Information
- `get-budget-info()` - Get total, allocated, and available budget amounts

## Data Structures

### Proposal Structure
```clarity
{
  title: (string-ascii 100),
  description: (string-ascii 500),
  amount: uint,
  proposer: principal,
  created-at: uint,
  voting-ends-at: uint,
  yes-votes: uint,
  no-votes: uint,
  status: (string-ascii 20), ;; "active", "passed", "rejected", "executed"
  category: (string-ascii 50)
}
```

### Proposal Categories
- `infrastructure` - Roads, bridges, public buildings
- `education` - Schools, libraries, educational programs
- `healthcare` - Medical facilities, public health initiatives
- `environment` - Parks, sustainability projects
- `safety` - Emergency services, public safety equipment

## Deployment Guide

### Local Development (Devnet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy contract:
```clarity
(contract-call? .PublicSpending initialize-budget u1000000)
```

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`
2. Deploy using Clarinet:
```bash
clarinet publish --testnet
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`
2. Ensure thorough testing on testnet
3. Deploy to mainnet:
```bash
clarinet publish --mainnet
```

## Security Considerations

### Access Controls
- **Contract Owner**: Can initialize budget and add administrators
- **Administrators**: Can execute passed proposals
- **Registered Voters**: Can create proposals and vote
- **Non-registered Users**: Cannot participate in voting or proposal creation

### Voting Security
- One vote per registered user per proposal
- Time-limited voting periods prevent indefinite voting
- Minimum vote thresholds prevent low-participation decisions
- Vote immutability ensures election integrity

### Budget Protection
- Budget allocation tracking prevents over-spending
- Proposal execution requires administrator approval
- Failed proposals do not allocate funds
- Real-time budget availability checking

### Potential Risks
- **Sybil Attacks**: Mitigated by registration requirement (consider additional identity verification)
- **Low Participation**: Minimum vote requirements help ensure representative decisions
- **Administrator Centralization**: Multiple administrators recommended for decentralization

## Error Codes

| Code | Error | Description |
|------|-------|-------------|
| u401 | ERR_NOT_AUTHORIZED | Insufficient permissions for action |
| u404 | ERR_PROPOSAL_NOT_FOUND | Proposal does not exist |
| u405 | ERR_PROPOSAL_EXPIRED | Voting period has ended |
| u406 | ERR_PROPOSAL_NOT_ACTIVE | Proposal is not in active state |
| u407 | ERR_ALREADY_VOTED | User has already voted on this proposal |
| u408 | ERR_INSUFFICIENT_FUNDS | Not enough budget available |
| u409 | ERR_PROPOSAL_NOT_PASSED | Proposal did not meet passing criteria |
| u410 | ERR_PROPOSAL_ALREADY_EXECUTED | Proposal has already been executed |
| u411 | ERR_INVALID_AMOUNT | Proposal amount must be greater than zero |

## Testing

Run the test suite:
```bash
cd PublicSpending_contract
clarinet test
```

## Contributing

1. Fork the repository
2. Create a feature branch
3. Add comprehensive tests for new functionality
4. Ensure all tests pass
5. Submit a pull request with detailed description

## License

This project is licensed under the MIT License.

## Support

For questions, issues, or contributions, please open an issue in the project repository.
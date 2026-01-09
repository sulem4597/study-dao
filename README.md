## Overview

StudyDAO is a decentralized application built on the Stacks blockchain that rewards consistent learning participation through tokenized incentives. The platform enables the creation of study groups where members earn tokens for active participation, completing study sessions, and achieving learning milestones.

## Features

- **Study Group Creation**: Create and manage tokenized study groups with customizable parameters
- **Participation Tracking**: Automated tracking of member participation and attendance
- **Token Rewards**: Earn tokens for consistent participation and milestone achievements
- **Governance**: Token-weighted voting for group decisions and resource allocation
- **Milestone System**: Track and reward learning milestones and achievements
- **Member Management**: Join, leave, and manage study group memberships
- **Session Management**: Schedule and complete study sessions with automatic reward distribution

## Smart Contract Functions

### Admin Functions
- `initialize-contract`: Set up the contract with initial parameters
- `create-study-group`: Create a new study group with custom settings
- `update-group-settings`: Modify study group parameters

### Member Functions
- `join-study-group`: Join an existing study group
- `leave-study-group`: Exit a study group
- `record-participation`: Log participation in a study session
- `complete-milestone`: Mark a learning milestone as completed
- `claim-rewards`: Claim earned tokens

### Query Functions
- `get-group-info`: Retrieve study group details
- `get-member-stats`: View member participation statistics
- `get-token-balance`: Check member token balance
- `get-participation-history`: View participation records

## Project Structure

```
study-dao/
├── contracts/
│   └── study-dao.clar          # Main smart contract
├── tests/
│   └── study-dao_test.ts       # Contract tests
├── settings/
│   ├── Devnet.toml             # Development network settings
│   ├── Testnet.toml            # Testnet settings
│   └── Mainnet.toml            # Mainnet settings
├── docs/
│   ├── pr-description.md       # Pull request description
│   ├── pr-title.txt            # Pull request title
│   └── commit-message.txt      # Commit message
├── Clarinet.toml               # Clarinet configuration
├── package.json                # Node dependencies
└── README.md                   # This file
```

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm
- Basic understanding of Clarity smart contracts

### Installation

1. Clone the repository
2. Navigate to the project directory:
   ```bash
   cd study-dao
   ```

3. Check contract syntax:
   ```bash
   clarinet check
   ```

4. Run tests:
   ```bash
   npm test
   ```

### Usage

1. **Create a Study Group**:
   Call `create-study-group` with group name, description, and reward parameters

2. **Join a Group**:
   Call `join-study-group` with the group ID

3. **Record Participation**:
   After each study session, call `record-participation` to log attendance

4. **Claim Rewards**:
   Periodically call `claim-rewards` to receive earned tokens

## Token Economics

- Members earn tokens for each study session attended
- Bonus tokens awarded for milestone completion
- Token balance determines voting weight in group governance
- Minimum participation requirements to maintain membership

## Development

### Testing
```bash
clarinet check
npm test
```

### Deployment
Configure your deployment settings in the appropriate `settings/*.toml` file and deploy using Clarinet.

## License

MIT License

## Contributing

Contributions are welcome! Please submit pull requests with clear descriptions of changes.

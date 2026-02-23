
AidNet is a decentralized mutual aid system built on the Stacks blockchain using Clarity smart contracts. It enables communities to create emergency funds through crowd-based contributions, where members can pool resources and request aid during times of crisis.

## System Features

### Core Functionality
- **Emergency Fund Creation**: Create mutual aid pools with configurable parameters
- **Member Registration**: Community members can join mutual aid networks
- **Contribution System**: Members contribute to shared emergency funds
- **Aid Request Process**: Members can request emergency assistance
- **Democratic Voting**: Community votes on aid requests
- **Fund Distribution**: Automatic distribution of approved aid
- **Transparency**: All transactions and decisions are recorded on-chain

### Key Components
- **Mutual Aid Pools**: Named funds with contribution requirements and voting rules
- **Member Management**: Registration, contribution tracking, and eligibility verification
- **Request Lifecycle**: Submit → Vote → Approve/Reject → Distribute
- **Governance**: Configurable voting thresholds and time limits

## Smart Contract Architecture

The system consists of a single comprehensive smart contract (`aid-net.clar`) that handles:

1. **Pool Management**: Creating and configuring mutual aid pools
2. **Member Operations**: Registration, contributions, and status tracking
3. **Aid Requests**: Submission, voting, and approval processes
4. **Fund Distribution**: Secure transfer of approved aid amounts
5. **Administrative Functions**: Pool settings and emergency controls

## Usage Flow

1. **Create Pool**: Admin creates a mutual aid pool with specific parameters
2. **Join Network**: Community members register and make initial contributions
3. **Build Fund**: Members make regular contributions to grow the emergency fund
4. **Request Aid**: Members in crisis submit detailed aid requests
5. **Community Vote**: Pool members vote on pending aid requests
6. **Receive Support**: Approved requests receive automatic fund distribution

## Security Features

- **Multi-signature Approvals**: Requires community consensus for aid distribution
- **Contribution Verification**: Ensures members have contributed before requesting aid
- **Time-locked Voting**: Prevents rushed decisions with mandatory voting periods
- **Fund Protection**: Built-in safeguards against fund depletion and abuse
- **Transparent Auditing**: All actions are publicly verifiable on the blockchain

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Stacks blockchain and Clarity

### Local Development
```bash
# Clone and setup
cd AidNet
clarinet check

# Run tests
npm test

# Deploy locally
clarinet integrate
```

### Contract Deployment
The main contract file is located at `contracts/aid-net.clar` and contains all the mutual aid functionality.

## Technical Specifications

- **Platform**: Stacks Blockchain
- **Language**: Clarity
- **Token Standard**: STX (native Stacks tokens)
- **Governance Model**: Democratic voting with configurable thresholds
- **Security Model**: Community-driven with built-in protections

## Contributing

This is an open-source mutual aid system designed to help communities support each other during emergencies. Contributions and improvements are welcome.

## License

MIT License - Built for community empowerment and mutual support.
# Gym Membership Justification Engine

## Overview

The Gym Membership Justification Engine is a blockchain-based smart contract system that calculates increasingly creative cost-per-visit metrics as monthly attendance approaches zero. This decentralized application helps gym members track and justify their membership expenses through transparent, immutable records on the Stacks blockchain.

## Description

This project calculates increasingly creative cost-per-visit metrics as monthly attendance approaches zero. It provides a humorous yet functional approach to tracking gym membership value through two specialized smart contracts that monitor fitness commitment patterns and equipment investment ratios.

## Features

### Core Functionality
- **Attendance Tracking**: Monitor gym visit frequency with blockchain-verified timestamps
- **Cost Analysis**: Calculate real-time cost-per-visit metrics with exponential decay modeling
- **Resolution Monitoring**: Track the lifecycle of fitness commitments from inception to abandonment
- **Equipment ROI**: Compute dollar amounts spent on workout gear versus actual exercise performed
- **Creative Justification**: Generate increasingly elaborate justifications as attendance drops

### Smart Contracts

#### 1. New Year Resolution Deprecation Tracker
Monitors the half-life of January fitness commitments with exponential decay modeling.

**Key Features:**
- Records initial fitness resolutions with commitment levels
- Tracks weekly check-ins and attendance patterns
- Calculates exponential decay of motivation over time
- Provides statistical analysis of resolution survival rates
- Generates depreciation reports for fitness commitments

#### 2. Workout Gear to Usage Ratio Calculator
Computes the dollar amount spent on athleisure per actual squat performed.

**Key Features:**
- Tracks purchases of workout equipment and apparel
- Records actual workout activities and repetitions
- Calculates cost-per-rep for various exercises
- Maintains historical purchase and usage data
- Provides ROI analysis for fitness investments

## Architecture

### Technology Stack
- **Blockchain**: Stacks Blockchain (Layer 1 Bitcoin)
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Testing**: Clarinet Test Suite with Vitest

### Contract Design
Both contracts follow clean, modular design principles:
- Separation of concerns between data storage and business logic
- Read-only functions for querying data without gas costs
- Public functions for state-changing operations
- Comprehensive error handling with descriptive error codes
- Event emission for off-chain monitoring and analytics

## Installation

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) v1.0+
- Node.js v16+
- Git

### Setup

```bash
# Clone the repository
git clone https://github.com/egisaba30-spec/Gym-Membership-Justification-Engine.git

# Navigate to project directory
cd Gym-Membership-Justification-Engine

# Install dependencies
npm install

# Run tests
clarinet test

# Check contracts
clarinet check
```

## Usage

### Contract Deployment

```bash
# Deploy to testnet
clarinet integrate

# Deploy to mainnet (ensure proper configuration)
clarinet deploy --mainnet
```

### Interacting with Contracts

#### Recording a Resolution
```clarity
(contract-call? .new-year-resolution-deprecation-tracker 
  create-resolution 
  u100 
  "Get fit in 2025")
```

#### Tracking Equipment Purchase
```clarity
(contract-call? .workout-gear-to-usage-ratio-calculator 
  record-purchase 
  u15000 
  "Running shoes")
```

#### Recording Workout Activity
```clarity
(contract-call? .workout-gear-to-usage-ratio-calculator 
  record-workout 
  "squats" 
  u50)
```

## Testing

Run the complete test suite:

```bash
# Run all tests
clarinet test

# Run specific test file
clarinet test tests/new-year-resolution-deprecation-tracker_test.ts

# Watch mode
npm run test:watch
```

## Project Structure

```
Gym-Membership-Justification-Engine/
├── contracts/
│   ├── new-year-resolution-deprecation-tracker.clar
│   └── workout-gear-to-usage-ratio-calculator.clar
├── tests/
│   ├── new-year-resolution-deprecation-tracker_test.ts
│   └── workout-gear-to-usage-ratio-calculator_test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
├── vitest.config.js
└── README.md
```

## Data Models

### Resolution Record
```clarity
{
  resolution-id: uint,
  user: principal,
  commitment-level: uint,
  start-date: uint,
  description: string-utf8,
  status: string-ascii,
  check-ins: uint,
  decay-factor: uint
}
```

### Equipment Purchase
```clarity
{
  purchase-id: uint,
  user: principal,
  amount: uint,
  item-name: string-utf8,
  purchase-date: uint
}
```

### Workout Session
```clarity
{
  session-id: uint,
  user: principal,
  exercise-type: string-utf8,
  reps: uint,
  session-date: uint
}
```

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | User not authorized for operation |
| u101 | ERR-NOT-FOUND | Record not found |
| u102 | ERR-INVALID-AMOUNT | Invalid amount provided |
| u103 | ERR-ALREADY-EXISTS | Record already exists |
| u104 | ERR-INVALID-STATUS | Invalid status transition |

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## Security

This project is for educational and entertainment purposes. While the contracts follow best practices, they have not undergone formal security audits. Use at your own risk.

## License

MIT License - see LICENSE file for details

## Acknowledgments

- Built with Clarity on Stacks blockchain
- Developed using Clarinet framework
- Inspired by the universal struggle of unused gym memberships

## Contact

- GitHub: [@egisaba30-spec](https://github.com/egisaba30-spec)
- Project Link: [https://github.com/egisaba30-spec/Gym-Membership-Justification-Engine](https://github.com/egisaba30-spec/Gym-Membership-Justification-Engine)

## Roadmap

- [ ] Add mobile app integration
- [ ] Implement NFT badges for fitness milestones
- [ ] Create dashboard for visualization
- [ ] Add social features for accountability
- [ ] Integrate with popular fitness tracking APIs
- [ ] Deploy to Stacks mainnet

---

**Remember**: The best workout is the one you actually do! 🏋️‍♀️

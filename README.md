# Energy-Aware-Scheduler

## Overview

The Energy-Aware-Scheduler is an intelligent task management system built on the Stacks blockchain using Clarity smart contracts. It routes tasks based on real-time cognitive energy levels, helping users optimize their productivity by aligning tasks with their natural energy patterns.

## Description

Routes tasks based on real-time cognitive energy levels

## Core Concepts

### Cognitive Energy Management
This system recognizes that human productivity isn't constant throughout the day. By tracking and analyzing personal energy patterns, the scheduler helps users tackle the right tasks at the right time.

### Smart Task Routing
Tasks are automatically categorized and scheduled based on:
- Personal circadian rhythm patterns
- Historical task completion data
- Energy cost requirements
- Time-of-day optimization

## Smart Contracts

### 1. Circadian Rhythm Learner
**Purpose**: Detects personal peak hours over 30 days

This contract:
- Monitors user activity patterns over a 30-day learning period
- Identifies peak cognitive performance windows
- Builds a personalized energy curve
- Provides real-time energy level predictions
- Stores historical performance data on-chain

**Key Features**:
- Automated pattern detection
- Daily energy level tracking
- Peak hour identification
- Performance trend analysis
- Privacy-preserving data storage

### 2. Task Difficulty Auto-Tagger
**Purpose**: Assigns energy cost to activities via completion patterns

This contract:
- Analyzes task completion patterns
- Automatically assigns energy cost ratings to different task types
- Learns from user behavior over time
- Provides task difficulty recommendations
- Matches tasks to appropriate energy levels

**Key Features**:
- Automated difficulty assessment
- Pattern-based learning
- Task categorization
- Energy cost calculation
- Completion time analysis

## Architecture

The system uses a two-contract architecture:

```
Energy-Aware-Scheduler
├── circadian-rhythm-learner.clar    (Energy pattern detection)
└── task-difficulty-auto-tagger.clar (Task analysis & routing)
```

Both contracts operate independently, storing data on the Stacks blockchain for transparency and immutability.

## Use Cases

1. **Personal Productivity**: Optimize daily schedules based on natural energy cycles
2. **Team Management**: Assign tasks when team members are at peak performance
3. **Project Planning**: Structure work phases around energy availability
4. **Health & Wellness**: Prevent burnout by respecting natural energy limits
5. **Learning & Development**: Schedule training during high-cognition windows

## Technology Stack

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Testing**: Clarinet Testing Framework

## Benefits

- **Increased Productivity**: Work on demanding tasks during peak energy hours
- **Reduced Burnout**: Respect natural energy limitations
- **Data-Driven Decisions**: Base scheduling on actual patterns, not guesswork
- **Personalized Approach**: System learns individual patterns, not generic schedules
- **Transparent & Immutable**: All data stored on-chain for auditability

## Getting Started

### Prerequisites
- Clarinet installed
- Node.js and npm
- Basic understanding of Clarity smart contracts

### Installation

```bash
# Clone the repository
git clone <repository-url>
cd Energy-Aware-Scheduler

# Install dependencies
npm install

# Check contracts
clarinet check

# Run tests
clarinet test
```

### Development

```bash
# Create a new contract
clarinet contract new <contract-name>

# Check contract syntax
clarinet check

# Run tests
clarinet test

# Start local devnet
clarinet integrate
```

## Project Structure

```
Energy-Aware-Scheduler/
├── contracts/              # Clarity smart contracts
├── tests/                  # Contract tests
├── settings/               # Network configurations
├── Clarinet.toml          # Project configuration
├── package.json           # Node dependencies
└── README.md              # This file
```

## Smart Contract Details

### Data Structures

Both contracts utilize efficient data structures for:
- User energy profiles
- Task history
- Pattern recognition data
- Performance metrics

### Security Considerations

- All user data is associated with Stacks addresses
- No personal identifying information stored on-chain
- User-controlled data access
- Immutable audit trail

## Future Enhancements

- Team collaboration features
- Machine learning integration for better predictions
- Mobile application interface
- Calendar integration
- Advanced analytics dashboard
- Cross-platform notifications

## Contributing

We welcome contributions! Please follow these steps:

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Write tests
5. Submit a pull request

## License

MIT License

## Contact

For questions and support, please open an issue in the repository.

## Acknowledgments

Built with Clarity on the Stacks blockchain, leveraging the power of Bitcoin's security for smart contract execution.

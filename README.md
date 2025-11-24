# Music Licensing Exchange

An on-chain music licensing marketplace built on Stacks blockchain, enabling musicians to issue licenses, track usage rights, and receive instant royalty payouts.

## Overview

The Music Licensing Exchange provides a decentralized platform for musicians to monetize their work through micro-licensing. Artists can register their tracks, set licensing terms, and automatically receive royalties when their music is licensed. The system handles royalty splits between multiple rights holders and provides transparent ownership verification.

## Features

- **Track Registration**: Musicians can register tracks on-chain with metadata and ownership verification
- **License Issuance**: Automated license token generation with customizable terms and pricing
- **Royalty Management**: Automatic royalty splits between multiple rights holders
- **Usage Rights Tracking**: Transparent tracking of license terms, duration, and usage types
- **Instant Payouts**: Automated STX payments to rights holders upon license purchase
- **Ownership Verification**: On-chain proof of track ownership and licensing rights

## Smart Contracts

### license-core
The core contract handles all licensing operations including:
- Track registration and metadata management
- License token issuance and transfer
- Royalty split configuration and automatic distribution
- License purchase and payment processing
- Usage rights validation and tracking

## Use Cases

- **Musicians**: Register tracks and earn royalties from licensing
- **Content Creators**: Purchase licenses for video, podcast, or streaming use
- **Producers**: License beats and samples with transparent rights tracking
- **Platforms**: Integrate on-chain licensing for music usage verification

## Technology Stack

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Development Tool**: Clarinet

## Getting Started

### Prerequisites
- Clarinet installed
- Node.js and npm

### Installation

```bash
# Install dependencies
npm install

# Check contracts
clarinet check

# Run tests
npm test
```

## Contract Architecture

The system uses a single streamlined contract that manages the entire licensing workflow:

1. **Track Registration**: Artists register tracks with ownership proof
2. **License Creation**: Define license terms, pricing, and royalty splits
3. **Purchase Flow**: Buyers acquire licenses with automatic payment distribution
4. **Rights Management**: Track active licenses and usage permissions

## License Types

- **Personal Use**: Non-commercial, individual use
- **Commercial Use**: Business and commercial applications
- **Broadcast Rights**: Radio, TV, and streaming platforms
- **Synchronization**: Video and multimedia projects
- **Performance Rights**: Live performance and public venues

## Security

- Owner-only functions for track registration and license configuration
- Secure payment handling with automatic distribution
- License validation checks before usage rights are granted
- Protection against unauthorized modifications

## Contributing

This is an educational project demonstrating blockchain-based music licensing. Contributions and suggestions are welcome.

## License

This project is for educational purposes.

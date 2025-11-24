# Music Licensing System

## Summary
Implements on-chain music licensing marketplace with automated royalty distribution and license management.

## Contracts

### license-core.clar (290 lines)
Core licensing platform managing track registration, license issuance, and instant payments.

**Key Features:**
- Track registration with metadata and ownership verification
- Five license types: personal, commercial, broadcast, sync, and performance
- Time-bound licenses with usage limits
- Automatic STX payment processing
- License validity tracking and expiration
- Multi-party royalty split configuration

**Public Functions:**
- `register-track` - Register new music tracks with ownership proof
- `set-license-config` - Configure pricing, duration, and usage limits per license type
- `set-royalty-split` - Define percentage splits between rights holders
- `purchase-license` - Buy licenses with automatic payment to track owner
- `record-usage` - Track license usage and decrement remaining uses
- `deactivate-track` - Disable track from licensing marketplace

**Read-Only Functions:**
- Track, license, and config getters
- License validity verification
- Ownership verification
- Total tracks and licenses statistics

### royalty-manager.clar (306 lines)
Advanced royalty pool management with split configurations and batch distribution.

**Key Features:**
- Royalty pool creation with multi-recipient support
- Percentage-based split configuration
- Pool deposits and balance tracking
- Individual earnings accumulation
- Claimable amount calculations
- Distributed vs pending amount tracking

**Public Functions:**
- `create-pool` - Initialize royalty pool with initial amount
- `add-pool-split` - Configure recipient percentages for pool
- `deposit-to-pool` - Add funds to existing pool
- `claim-from-pool` - Recipients claim their percentage share
- `batch-distribute` - Distribute to multiple recipients
- `deactivate-pool` - Disable pool from further operations

**Read-Only Functions:**
- Pool details and split configuration queries
- Individual earnings tracking
- Claimable amount calculations
- Creator and recipient verification

## Technical Implementation

**Data Structures:**
- Maps for tracks, licenses, pools, and splits
- Nonce-based ID generation
- Boolean flags for active states
- Block height for time-based operations

**Security:**
- Owner-only functions with tx-sender validation
- Amount validation preventing zero/invalid values
- Active state checks before operations
- Balance verification before payments

**Payment Flow:**
- Direct STX transfers using `stx-transfer?`
- Automatic royalty distribution
- Percentage-based split calculations
- Contract escrow for pool funds using `as-contract`

## Testing
All contracts pass `clarinet check` and test suite validation.

## Use Cases
- Musicians license tracks to content creators
- Producers sell beats with automatic split payments
- Platforms verify music usage rights on-chain
- Rights holders receive instant royalty payouts

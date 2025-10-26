# SpellStack

A magic-themed staking game built on the Stacks blockchain where users lock STX tokens as "spells" and receive rewards based on random oracle multipliers when spells complete.

## Overview

SpellStack is a gamified staking protocol that allows users to stake STX tokens for predetermined durations and earn rewards based on spell types and oracle-driven randomness. Each stake is represented as a "spell" with different magical attributes that influence potential returns.

## Features

- **Multiple Spell Types**: Choose from four distinct spell types, each with unique base reward multipliers
  - Fire Spells: 1.2x base multiplier
  - Ice Spells: 1.1x base multiplier
  - Lightning Spells: 1.15x base multiplier
  - Arcane Spells: 1.25x base multiplier (highest risk/reward)

- **Flexible Staking Durations**: Stake tokens for periods ranging from 1 day (144 blocks) to 30 days (4,320 blocks)

- **Oracle-Based Rewards**: Final rewards combine base multipliers with random bonuses (0-50%) determined by oracle inputs

- **User Balance Management**: Deposit and withdraw STX tokens from the contract independently of active spells

- **Contract Statistics**: Track total spells cast and total value locked in the protocol

- **Emergency Controls**: Contract owner can pause operations and update oracle seeds

## Technical Specifications

### Blockchain
- **Network**: Stacks Blockchain
- **Language**: Clarity (Version 3)
- **Token Standard**: STX (native Stacks token)

### Contract Architecture

#### Data Structures

**Data Variables**
- `total-spells-cast`: Counter for all spells created
- `total-value-locked`: Aggregate amount of STX currently staked
- `oracle-seed`: Randomness seed for reward calculations
- `contract-paused`: Emergency pause flag

**Data Maps**
- `user-balances`: Tracks available STX balance for each user
- `spells`: Stores spell metadata (caster, type, amount, timing, completion status)
- `user-spell-ids`: Maps users to their active spell IDs (max 100 per user)
- `spell-rewards`: Records reward amounts for completed spells

#### Constants

**Error Codes**
- `err-owner-only` (100): Action restricted to contract owner
- `err-not-found` (101): Spell ID does not exist
- `err-already-exists` (102): Resource already exists
- `err-insufficient-balance` (103): Insufficient user balance
- `err-spell-still-active` (104): Spell already completed
- `err-spell-not-ready` (105): Spell duration not yet elapsed
- `err-invalid-amount` (106): Invalid token amount
- `err-invalid-duration` (107): Duration outside valid range
- `err-unauthorized` (108): Unauthorized access or contract paused

**Spell Types**
- `spell-type-fire`: u1
- `spell-type-ice`: u2
- `spell-type-lightning`: u3
- `spell-type-arcane`: u4

**Duration Limits**
- `min-spell-duration`: 144 blocks (~1 day)
- `max-spell-duration`: 4,320 blocks (~30 days)

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- [Stacks CLI](https://docs.stacks.co/docs/stacks-academy/cli) (optional, for deployment)
- Node.js and npm (for testing utilities)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd SpellStack
```

2. Navigate to the contract directory:
```bash
cd SpellStack_contract
```

3. Verify contract syntax:
```bash
clarinet check
```

4. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Deposit STX Tokens

```clarity
;; Deposit 1000 microSTX into the contract
(contract-call? .SpellStack deposit u1000000)
```

### Cast a Spell (Stake Tokens)

```clarity
;; Cast a Fire spell with 500 microSTX for 288 blocks (~2 days)
(contract-call? .SpellStack cast-spell u1 u500000 u288)

;; Cast an Arcane spell with 1000 microSTX for 1440 blocks (~10 days)
(contract-call? .SpellStack cast-spell u4 u1000000 u1440)
```

### Complete a Spell and Claim Rewards

```clarity
;; Complete spell with ID 1 after duration has elapsed
(contract-call? .SpellStack complete-spell u1)
;; Returns: { reward: uint, total-return: uint }
```

### Withdraw Tokens

```clarity
;; Withdraw 500 microSTX from your balance
(contract-call? .SpellStack withdraw u500000)
```

### Query User Balance

```clarity
;; Check your available balance
(contract-call? .SpellStack get-balance tx-sender)
```

### View Spell Details

```clarity
;; Get details for spell ID 1
(contract-call? .SpellStack get-spell u1)
```

### Check Spell Status

```clarity
;; Check if spell ID 1 is ready to complete
(contract-call? .SpellStack is-spell-ready u1)

;; Estimate reward for spell ID 1
(contract-call? .SpellStack estimate-spell-reward u1)
```

### View Contract Statistics

```clarity
;; Get protocol-wide statistics
(contract-call? .SpellStack get-contract-stats)
;; Returns: { total-spells-cast: uint, total-value-locked: uint, contract-paused: bool }
```

## Contract Functions Documentation

### Public Functions

#### `deposit`
Deposits STX tokens into the contract for future spell casting.

**Parameters:**
- `amount` (uint): Amount of microSTX to deposit

**Returns:** `(response uint uint)`

**Requirements:**
- Amount must be greater than 0
- Contract must not be paused

---

#### `withdraw`
Withdraws available STX tokens from the user's balance.

**Parameters:**
- `amount` (uint): Amount of microSTX to withdraw

**Returns:** `(response uint uint)`

**Requirements:**
- Amount must be greater than 0
- User must have sufficient available balance
- Contract must not be paused

---

#### `cast-spell`
Creates a new spell (stakes tokens) with specified type and duration.

**Parameters:**
- `spell-type` (uint): Spell type (1=Fire, 2=Ice, 3=Lightning, 4=Arcane)
- `amount` (uint): Amount of microSTX to stake
- `duration` (uint): Number of blocks to lock tokens (144-4320)

**Returns:** `(response uint uint)` - The spell ID

**Requirements:**
- Amount must be greater than 0
- User must have sufficient balance
- Spell type must be valid (1-4)
- Duration must be between 144 and 4,320 blocks
- Contract must not be paused
- User cannot have more than 100 active spells

---

#### `complete-spell`
Completes a spell after its duration has elapsed and claims rewards.

**Parameters:**
- `spell-id` (uint): The ID of the spell to complete

**Returns:** `(response { reward: uint, total-return: uint } uint)`

**Requirements:**
- Spell must exist
- Caller must be the spell caster
- Spell must not already be completed
- Current block height must be >= (cast-block + duration)

---

#### `update-oracle-seed`
Updates the oracle seed used for randomness in reward calculations.

**Parameters:**
- `new-seed` (uint): New oracle seed value

**Returns:** `(response bool uint)`

**Requirements:**
- Caller must be contract owner

---

#### `set-contract-paused`
Pauses or unpauses all contract operations.

**Parameters:**
- `paused` (bool): True to pause, false to unpause

**Returns:** `(response bool uint)`

**Requirements:**
- Caller must be contract owner

---

### Read-Only Functions

#### `get-balance`
Returns the available balance for a user.

**Parameters:**
- `user` (principal): User's principal address

**Returns:** `uint`

---

#### `get-spell`
Returns detailed information about a specific spell.

**Parameters:**
- `spell-id` (uint): The spell ID

**Returns:** `(optional { caster: principal, spell-type: uint, amount: uint, cast-block: uint, duration: uint, completed: bool })`

---

#### `get-user-spells`
Returns a list of spell IDs for a user.

**Parameters:**
- `user` (principal): User's principal address

**Returns:** `(list 100 uint)`

---

#### `get-spell-reward`
Returns reward information for a completed spell.

**Parameters:**
- `spell-id` (uint): The spell ID

**Returns:** `(optional { reward-amount: uint })`

---

#### `is-spell-ready`
Checks if a spell has completed its duration and is ready to claim.

**Parameters:**
- `spell-id` (uint): The spell ID

**Returns:** `bool`

---

#### `get-contract-stats`
Returns protocol-wide statistics.

**Returns:** `{ total-spells-cast: uint, total-value-locked: uint, contract-paused: bool }`

---

#### `get-oracle-seed`
Returns the current oracle seed value.

**Returns:** `uint`

---

#### `estimate-spell-reward`
Estimates the reward for a spell based on current block height.

**Parameters:**
- `spell-id` (uint): The spell ID

**Returns:** `(optional { estimated-reward: uint, multiplier: uint })`

## Deployment Guide

### Local Deployment (Devnet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
::deploy
```

3. Interact with the contract using the console.

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deploy --testnet
```

3. Note the contract address for frontend integration

### Mainnet Deployment

1. Review and audit the contract thoroughly

2. Configure mainnet settings in `settings/Mainnet.toml`

3. Deploy using Clarinet:
```bash
clarinet deploy --mainnet
```

4. Verify contract deployment on [Stacks Explorer](https://explorer.stacks.co/)

## Reward Calculation Mechanism

Rewards are calculated using a combination of deterministic and pseudo-random factors:

1. **Base Multiplier**: Each spell type has a fixed base multiplier
   - Fire: 120% (1.2x)
   - Ice: 110% (1.1x)
   - Lightning: 115% (1.15x)
   - Arcane: 125% (1.25x)

2. **Random Bonus**: A pseudo-random value between 0-50% is added
   - Generated from: `(oracle-seed + spell-id * current-block-height) mod 1000`
   - Bonus calculation: `random-factor / 20`

3. **Total Multiplier**: `base-multiplier + random-bonus`

4. **Final Reward**: `(staked-amount * total-multiplier) / 100`

**Example:**
- Staked amount: 1,000,000 microSTX
- Spell type: Arcane (125% base)
- Random bonus: 30%
- Total multiplier: 155%
- Reward: (1,000,000 * 155) / 100 = 1,550,000 microSTX
- Total return: 1,000,000 + 1,550,000 = 2,550,000 microSTX

## Security Notes

### Auditing Recommendations

This contract has not been formally audited. Before mainnet deployment:

1. Conduct a professional security audit
2. Perform extensive testing on testnet
3. Review all edge cases and error handling
4. Test oracle seed manipulation scenarios
5. Verify arithmetic overflow/underflow protections

### Known Considerations

1. **Pseudo-Randomness**: The oracle seed mechanism provides pseudo-randomness, not true randomness. The contract owner controls the seed, which could theoretically be manipulated. Consider implementing a decentralized oracle solution for production use.

2. **Oracle Centralization**: The contract owner has exclusive control over the oracle seed. This creates a trust dependency. Consider multi-signature or DAO governance for oracle updates.

3. **Spell Limit**: Users are limited to 100 active spells per address. This is a safety measure to prevent unbounded list growth.

4. **Block Height Timing**: Spell durations are measured in blocks, not absolute time. Stacks block times may vary, affecting actual wall-clock duration.

5. **Pause Functionality**: The contract owner can pause all operations. This is a safety feature but also represents centralized control.

6. **Integer Division**: Reward calculations use integer division, which may result in truncation. Small amounts may have reduced precision.

### Best Practices for Users

1. Start with small amounts to understand the mechanics
2. Verify spell details before casting
3. Monitor block heights to know when spells complete
4. Keep track of your spell IDs
5. Ensure you have available balance before withdrawing
6. Understand that rewards are probabilistic and not guaranteed

### Emergency Procedures

If the contract is paused:
- All deposits, withdrawals, and spell casting will be disabled
- Existing spells can still be completed
- Read-only functions remain accessible

## Project Structure

```
SpellStack/
├── README.md
└── SpellStack_contract/
    ├── Clarinet.toml
    ├── contracts/
    │   └── SpellStack.clar
    └── settings/
        ├── Devnet.toml
        ├── Testnet.toml
        └── Mainnet.toml
```

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Add tests for new functionality
4. Ensure all tests pass with `clarinet test`
5. Submit a pull request with a clear description

## License

This project's license is not specified. Please add a LICENSE file before distribution.

## Support

For questions, issues, or suggestions:
- Open an issue on GitHub
- Review the Clarity documentation: https://docs.stacks.co/clarity
- Join the Stacks community: https://stacks.org/community

## Disclaimer

This smart contract is provided as-is without any warranties. Users interact with this contract at their own risk. Always perform due diligence and never stake more than you can afford to lose. The pseudo-random reward mechanism means actual returns may vary significantly from estimates.

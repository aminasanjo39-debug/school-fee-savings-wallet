
A blockchain-based savings platform designed specifically for education funding. Parents and guardians can securely lock cryptocurrency funds dedicated to their children's school fees while earning interest rewards over time.

## Overview

This smart contract system provides a secure, transparent mechanism for families to save for educational expenses. Funds are time-locked with configurable release dates, ensuring money remains available when tuition payments are due. The platform rewards long-term savers with interest accrual, making education funding more affordable.

## Core Features

### Savings Account Management
- Create dedicated savings accounts linked to specific students
- Lock funds with customizable unlock dates tied to school terms
- Withdraw funds only when the lock period expires
- Track multiple children under a single parent wallet

### Interest Rewards System
- Automatic interest accrual based on lock duration
- Higher returns for longer commitment periods
- Transparent interest calculation visible on-chain
- Claim accumulated interest alongside principal amounts

### Administrative Controls
- Contract owner can set global interest rates
- Pause/unpause functionality for emergency situations
- Fee collection mechanism for platform sustainability
- Configurable minimum lock periods

### Transparency & Security
- All transactions recorded immutably on blockchain
- Parents maintain full custody of their funds
- No third-party can access locked savings
- Clear visibility into total savings and interest earned

## How It Works

1. **Account Creation**: Parents create a savings account specifying the student name, initial deposit, and unlock date
2. **Fund Locking**: Cryptocurrency is transferred into the contract and locked until the specified date
3. **Interest Accrual**: Based on lock duration, interest accumulates daily
4. **Withdrawal**: When the unlock date arrives, parents can withdraw principal plus earned interest
5. **Top-Up**: Additional deposits can be made to existing accounts at any time

## Technical Details

- Built with Clarity smart contract language
- Deployed on Stacks blockchain
- Uses STX as the primary currency
- Time-locked withdrawals with block height verification
- Owner-controlled interest rate parameters

## Use Cases

- **Semester Planning**: Lock funds for each school term (3-6 months)
- **Annual Tuition**: Commit yearly amounts with higher interest returns
- **Multi-Child Families**: Manage separate accounts for each student
- **Education Savings**: Long-term savings for future college expenses

## Security Features

- Time-lock prevents premature withdrawals
- Owner-only administrative functions
- Emergency pause capability
- Input validation on all public functions
- Protection against unauthorized access

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet with STX tokens
- Basic understanding of blockchain transactions

### Installation
```bash
clarinet new school-fee-savings-wallet
cd school-fee-savings-wallet
clarinet contract new school-fee-wallet
clarinet check
```

### Testing
```bash
clarinet test
```

## Contract Functions

### Public Functions
- `create-savings-account`: Initialize a new savings account for a student
- `deposit-funds`: Add more funds to an existing account
- `withdraw-savings`: Retrieve funds after unlock date passes
- `claim-interest`: Withdraw only accumulated interest rewards
- `extend-lock-period`: Voluntarily extend the unlock date for more interest

### Read-Only Functions
- `get-account-balance`: Check total balance for a specific account
- `get-interest-earned`: Calculate current interest accrued
- `get-account-details`: Retrieve all information about a savings account
- `get-total-locked-funds`: View aggregate funds locked in the contract
- `calculate-interest`: Estimate interest for a given lock period

### Admin Functions
- `set-interest-rate`: Adjust the annual interest rate percentage
- `set-minimum-lock-period`: Define minimum time funds must remain locked
- `pause-contract`: Temporarily disable deposits and withdrawals
- `unpause-contract`: Resume normal operations
- `collect-fees`: Withdraw platform fees to owner address

## Interest Calculation

Interest is calculated using the formula:
```
Interest = (Principal × Annual Rate × Lock Duration) / (365 × 100)
```

Lock duration is measured in days, and rates are expressed as percentages (e.g., 5 = 5% annual rate).

## License

MIT License

## Support

For questions or issues, please refer to the Clarity documentation or Stacks community resources.

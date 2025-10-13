# 💰 Universal Basic Income (UBI) Smart Contract

## 🚀 Overview

A decentralized Universal Basic Income system built on Stacks blockchain using Clarity smart contracts. This MVP enables scheduled token distribution to registered recipients, teaching core concepts of scheduled minting and disbursing in blockchain systems.

## ✨ Features

- 📝 **Recipient Registration**: Users can register to receive UBI payments
- ⏰ **Scheduled Payments**: Automatic disbursement based on configurable intervals
- 🏦 **Token Minting**: Dynamic token creation for payments
- 👑 **Admin Controls**: Owner can manage payment parameters and recipients
- 📊 **Payment Tracking**: Complete history of all distributions
- ⚙️ **Configurable Settings**: Adjustable payment amounts, intervals, and limits
- 🔒 **Token Staking**: Stake UBI tokens to earn additional yield rewards
- 💰 **Yield Generation**: Configurable staking rewards with time-locked benefits
- 🚀 **Viral Referral System**: Invite new users and earn bonus rewards for network growth
- 🎯 **Anti-Spam Protection**: Referral limits and validation to prevent abuse
- 🎯 **Personal Savings Goals**: Create lockbox savings for financial objectives with time locks
- 📈 **Goal Tracking**: Monitor progress toward savings milestones with real-time updates
- 🛡️ **Security Features**: Pause functionality and access controls

## 🎯 Core Functions

### 👥 For Recipients

- `register-recipient` - Register to receive UBI payments (standard registration)
- `register-with-referral` - Register with a referrer to earn bonus rewards for both parties
- `claim-payment` - Claim your scheduled payment when due
- `get-recipient-info` - Check your registration status and payment history
- `is-payment-due` - Verify if you're eligible for the next payment
- `stake-tokens` - Lock tokens to earn yield rewards
- `claim-staking-yield` - Claim accumulated staking rewards
- `unstake-tokens` - Withdraw staked tokens (after minimum duration)
- `create-savings-goal` - Set up a savings goal with target amount and time lock
- `deposit-to-goal` - Add funds to an existing savings goal
- `withdraw-from-goal` - Withdraw from goal (after unlock period)
- `delete-goal` - Remove a goal and withdraw remaining funds

### 🔧 For Administrators

- `batch-distribute` - Distribute payments to multiple recipients at once
- `set-payment-amount` - Adjust the UBI payment amount
- `set-payment-interval` - Change the payment frequency (in blocks)
- `set-max-recipients` - Set maximum number of recipients
- `set-stake-yield-rate` - Configure staking reward rates
- `set-min-stake-duration` - Set minimum staking period
- `set-referral-bonus` - Configure referral bonus amounts
- `set-max-referrals` - Set maximum referrals per user
- `pause-contract` / `unpause-contract` - Emergency controls
- `deactivate-recipient` / `reactivate-recipient` - Manage recipient status

### 📊 Query Functions

- `get-contract-info` - View contract configuration and stats
- `get-payment-history` - Access payment records
- `get-stake-info` - View staking details for any account
- `calculate-yield` - Calculate pending staking rewards
- `get-staking-stats` - View global staking statistics
- `get-referral-info` - View referral details for any user
- `get-referral-stats` - View referral statistics for any referrer
- `get-referral-config` - View referral system configuration
- `can-refer` - Check if a user can make more referrals
- `get-savings-goal` - View specific savings goal details
- `get-user-goal-count` - Check how many goals a user has created
- `is-goal-unlocked` - Verify if a goal's time lock has expired
- `get-goal-progress` - Calculate completion percentage for a goal
- `get-savings-stats` - View total locked savings across all users
- `get-balance` - Check token balance for any account
- `calculate-total-supply` - Estimate total tokens needed

## 🛠️ Usage Instructions

### 1️⃣ Deploy the Contract

```bash
clarinet deploy --testnet
```

### 2️⃣ Register as a Recipient

**Standard Registration:**
```clarity
(contract-call? .universal-basic-income register-recipient)
```

**With Referral (both get bonus rewards):**
```clarity
(contract-call? .universal-basic-income register-with-referral 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### 3️⃣ Claim Your Payment

Wait for the payment interval to pass, then:

```clarity
(contract-call? .universal-basic-income claim-payment)
```

### 4️⃣ Check Payment Status

```clarity
(contract-call? .universal-basic-income is-payment-due 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### 5️⃣ Stake Tokens for Yield

```clarity
(contract-call? .universal-basic-income stake-tokens u500000)
```

### 6️⃣ Claim Staking Rewards

```clarity
(contract-call? .universal-basic-income claim-staking-yield)
```

### 7️⃣ Create a Savings Goal

```clarity
(contract-call? .universal-basic-income create-savings-goal u5000000 u1008 "Emergency Fund")
```

### 8️⃣ Deposit to Your Goal

```clarity
(contract-call? .universal-basic-income deposit-to-goal u1 u500000)
```

## ⚙️ Configuration

### Default Settings

- 💰 **Payment Amount**: 1,000,000 micro-tokens per payment
- ⏰ **Payment Interval**: 2,016 blocks (~2 weeks)
- 👥 **Max Recipients**: 10,000
- 📈 **Staking Yield Rate**: 500 basis points (5% annual equivalent)
- ⏳ **Min Stake Duration**: 1,008 blocks (~1 week)
- 🎁 **Referral Bonus**: 100,000 micro-tokens for both referrer and referee
- 👥 **Max Referrals**: 10 referrals per user
- 🎯 **Initial State**: Active and ready for registrations

### Customization

Administrators can modify:
- Payment amounts
- Payment intervals
- Maximum recipient limits
- Staking yield rates and minimum duration
- Referral bonus amounts and limits
- Individual recipient status

## 🧪 Testing

### Run Tests

```bash
clarinet test
```

### Test Scenarios

1. **Registration Flow**: Multiple users registering for UBI
2. **Referral System**: Viral growth through incentivized invitations
3. **Payment Distribution**: Scheduled and batch payments
4. **Staking System**: Token locking and yield generation
5. **Savings Goals**: Personal financial planning and goal tracking
6. **Admin Functions**: Configuration changes and controls
7. **Edge Cases**: Duplicate registrations, invalid payments, referral limits, locked goals
8. **Security**: Access control and pause functionality

## 📋 Contract Architecture

### Data Structures

- **Recipients Map**: Stores registration data and payment history
- **Payment History**: Detailed records of all distributions
- **Stakes Map**: Individual staking positions and yield tracking
- **Referrals Map**: User referral relationships and bonus tracking
- **Referral Stats Map**: Aggregate referral statistics per user
- **Savings Goals Map**: Personal savings goals with time locks and targets
- **User Goal Count Map**: Track number of goals per user
- **Configuration Variables**: Adjustable contract parameters
- **Fungible Token**: UBI-TOKEN for payments, staking, referrals, and savings

### Key Concepts

- **Block-based Scheduling**: Uses Stacks block height for timing
- **On-demand Claims**: Recipients initiate their own payments
- **Viral Referral System**: Growth incentives with anti-spam protection
- **Token Staking**: Lock tokens for yield generation with time constraints
- **Yield Calculation**: Dynamic reward calculation based on time and amount
- **Savings Goals**: Personal financial planning with commitment devices
- **Goal Tracking**: Real-time progress monitoring and completion detection
- **Batch Processing**: Efficient distribution to multiple recipients
- **Access Control**: Owner-only administrative functions

## 🔒 Security Features

- ✅ Owner-only administrative functions
- ✅ Contract pause mechanism
- ✅ Input validation and error handling
- ✅ Recipient verification before payments
- ✅ Maximum recipient limits
- ✅ Emergency withdrawal capability

## 🌟 Learning Objectives

This contract demonstrates:

- **Scheduled Operations**: Time-based logic using block heights
- **Token Economics**: Minting and distribution mechanisms
- **Access Control**: Multi-level permission systems
- **State Management**: Complex data structures and relationships
- **Batch Operations**: Efficient bulk processing
- **Administrative Tools**: Contract governance and configuration

## 🚦 Error Codes

- `u100` - Owner-only function
- `u101` - Not registered
- `u102` - Already registered
- `u103` - Insufficient funds
- `u104` - Invalid amount
- `u105` - Payment not due
- `u106` - Contract paused
- `u107` - Maximum recipients reached
- `u108` - No stake found
- `u109` - Insufficient stake amount
- `u110` - Stake not mature (minimum duration not met)
- `u111` - Invalid referral code
- `u112` - Self-referral attempt
- `u113` - Referral limit reached
- `u114` - Referrer not active
- `u115` - Goal not found
- `u116` - Goal locked (time lock not expired)
- `u117` - Goal already exists
- `u118` - Invalid goal ID

## 🔗 Token Standard

The contract implements a basic fungible token with:
- Minting capabilities
- Balance queries
- Transfer functions
- Supply tracking

## 📈 Future Enhancements

- 🌐 Cross-chain compatibility
- 🎲 Randomized payment amounts
- 📱 Mobile-friendly interfaces
- 🤖 Automated batch distributions
- 📊 Advanced analytics dashboard
- 🔐 Multi-signature admin controls

---

*Built with ❤️ using Clarity and Stacks blockchain*

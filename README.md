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
- 🛡️ **Security Features**: Pause functionality and access controls

## 🎯 Core Functions

### 👥 For Recipients

- `register-recipient` - Register to receive UBI payments
- `claim-payment` - Claim your scheduled payment when due
- `get-recipient-info` - Check your registration status and payment history
- `is-payment-due` - Verify if you're eligible for the next payment

### 🔧 For Administrators

- `batch-distribute` - Distribute payments to multiple recipients at once
- `set-payment-amount` - Adjust the UBI payment amount
- `set-payment-interval` - Change the payment frequency (in blocks)
- `set-max-recipients` - Set maximum number of recipients
- `pause-contract` / `unpause-contract` - Emergency controls
- `deactivate-recipient` / `reactivate-recipient` - Manage recipient status

### 📊 Query Functions

- `get-contract-info` - View contract configuration and stats
- `get-payment-history` - Access payment records
- `get-balance` - Check token balance for any account
- `calculate-total-supply` - Estimate total tokens needed

## 🛠️ Usage Instructions

### 1️⃣ Deploy the Contract

```bash
clarinet deploy --testnet
```

### 2️⃣ Register as a Recipient

```clarity
(contract-call? .universal-basic-income register-recipient)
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

## ⚙️ Configuration

### Default Settings

- 💰 **Payment Amount**: 1,000,000 micro-tokens per payment
- ⏰ **Payment Interval**: 2,016 blocks (~2 weeks)
- 👥 **Max Recipients**: 10,000
- 🎯 **Initial State**: Active and ready for registrations

### Customization

Administrators can modify:
- Payment amounts
- Payment intervals
- Maximum recipient limits
- Individual recipient status

## 🧪 Testing

### Run Tests

```bash
clarinet test
```

### Test Scenarios

1. **Registration Flow**: Multiple users registering for UBI
2. **Payment Distribution**: Scheduled and batch payments
3. **Admin Functions**: Configuration changes and controls
4. **Edge Cases**: Duplicate registrations, invalid payments
5. **Security**: Access control and pause functionality

## 📋 Contract Architecture

### Data Structures

- **Recipients Map**: Stores registration data and payment history
- **Payment History**: Detailed records of all distributions
- **Configuration Variables**: Adjustable contract parameters
- **Fungible Token**: UBI-TOKEN for payments

### Key Concepts

- **Block-based Scheduling**: Uses Stacks block height for timing
- **On-demand Claims**: Recipients initiate their own payments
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

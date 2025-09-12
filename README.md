# 💰 Savings Circle DAO

A decentralized group savings and rotating credit system built on Stacks blockchain using Clarity smart contracts. 

## 🌟 What is a Savings Circle?

Savings Circles (also known as rotating credit associations, tandas, chit funds, or susus) are a traditional form of informal finance where a group of people pool their money together and take turns receiving the total amount. This smart contract digitizes this time-tested concept on the blockchain!

## ✨ Features

- 🏛️ **Create Circles**: Start your own savings group with custom parameters
- 👥 **Join Circles**: Become a member of existing circles
- 💸 **Contribute**: Make regular contributions to the circle pool
- 🎯 **Distribute Funds**: Automated round-based distribution to members
- 🔍 **Track Progress**: Monitor contributions, rounds, and member status
- 🛡️ **Trustless**: No need for a central authority - smart contract handles everything

## 🚀 Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- [Stacks CLI](https://docs.stacks.co/references/stacks-cli) (optional)

### Installation

1. Clone this repository
2. Install dependencies: `npm install`
3. Check contract: `clarinet check`
4. Run tests: `clarinet test`

## 📋 Contract Functions

### Public Functions

#### `create-circle`
```clarity
(create-circle name contribution-amount max-members round-duration)
```
Creates a new savings circle with specified parameters.

**Parameters:**
- `name`: Circle name (max 50 characters)
- `contribution-amount`: Amount each member contributes per round (in microSTX)
- `max-members`: Maximum number of members (2-20)
- `round-duration`: Duration of each round in blocks

#### `join-circle`
```clarity
(join-circle circle-id)
```
Join an existing active circle.

#### `contribute`
```clarity
(contribute circle-id)
```
Make a contribution to your circle for the current round.

#### `distribute-round`
```clarity
(distribute-round circle-id recipient)
```
Distribute the pooled funds to the designated recipient for the current round.

### Read-Only Functions

#### `get-circle-info`
Get complete information about a circle including status and round details.

#### `get-member-info` 
Get member-specific information including contributions and payout status.

#### `get-circle-balance`
Check the current balance of a circle.

#### `is-member`
Check if an address is a member of a specific circle.

## 🎮 How to Use

### 1. Create a Circle 💫
```bash
clarinet console
(contract-call? .Savings-Circle-DAO create-circle "My Savings Group" u1000000 u5 u144)
```

### 2. Join a Circle 🤝
```bash
(contract-call? .Savings-Circle-DAO join-circle u1)
```

### 3. Make Contributions 💳
```bash
(contract-call? .Savings-Circle-DAO contribute u1)
```

### 4. Distribute Funds 🎁
```bash
(contract-call? .Savings-Circle-DAO distribute-round u1 'ST1HTBVD3JG9C05J7HBJTHGR0GGW7KXW28M5JS8QE)
```

## 📊 Example Workflow

1. **Alice** creates a circle for 5 people, 1 STX contribution each round
2. **Bob, Carol, Dave, and Eve** join the circle
3. All members contribute 1 STX each round (total pool: 5 STX)
4. **Round 1**: Alice receives 5 STX payout
5. **Round 2**: Bob receives 5 STX payout
6. This continues until all members receive their payout
7. Circle completes after 5 rounds

## 🔧 Error Codes

- `u100`: Owner only operation
- `u101`: Circle/member not found
- `u102`: Already exists
- `u103`: Invalid amount
- `u104`: Not a member
- `u105`: Already paid this round
- `u106`: Round not active
- `u107`: Insufficient balance
- `u108`: Circle is full
- `u109`: Already received payout

## 🧪 Testing

Run the test suite:
```bash
clarinet test
```

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Submit a pull request

## ⚖️ License

MIT License - feel free to use this in your own projects!

## 🚨 Disclaimer

This is experimental software. Use at your own risk. Always test thoroughly on testnet before mainnet deployment.

---

Built with ❤️ on Stacks blockchain

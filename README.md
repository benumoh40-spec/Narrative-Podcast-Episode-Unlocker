# 🎧 Narrative Podcast Episode Unlocker

> Transform your podcast into an exclusive NFT experience where listener milestones unlock premium episodes! 

## 🌟 Overview

The Narrative Podcast Episode Unlocker is a revolutionary Stacks smart contract that gamifies podcast consumption by creating an NFT-based episode unlocking system. Listeners earn milestones through engagement and can unlock exclusive episodes as NFTs, complete with a powerful referral system that rewards early adopters.

## ✨ Key Features

- 🎯 **Milestone-Based Unlocking**: Episodes unlock based on listener achievement milestones
- 🎁 **NFT Episode Ownership**: Each unlocked episode becomes a collectible NFT
- 💰 **Referral Rewards**: 10% bonus rewards for successful referrals
- 📊 **Progress Tracking**: Comprehensive listener statistics and streak tracking
- 🔒 **Episode Management**: Creators can activate/deactivate episodes
- 💎 **Milestone Bonuses**: Unlock discounts as you progress (up to 500,000 µSTX at 50+ episodes)

## 🚀 Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Stacks wallet with STX tokens
- Node.js (for testing)

### Installation

1. **Clone the repository**
   ```bash
   git clone https://github.com/yourusername/Narrative-Podcast-Episode-Unlocker.git
   cd Narrative-Podcast-Episode-Unlocker
   ```

2. **Verify the contract**
   ```bash
   clarinet check
   ```

3. **Run tests** (optional)
   ```bash
   npm install
   npm test
   ```

## 📋 Contract Functions

### 🎨 Creator Functions

#### `create-episode`
Create a new podcast episode with unlock requirements.
```clarity
(create-episode "Episode Title" "Episode description..." u5 u1000000)
```
- `title`: Episode title (max 100 chars)
- `description`: Episode description (max 500 chars)  
- `unlock-milestone`: Required episodes unlocked to access
- `unlock-fee`: Cost in µSTX to unlock

#### `set-episode-status`
Activate or deactivate an episode.
```clarity
(set-episode-status u1 true)
```

### 🎧 Listener Functions

#### `unlock-episode`
Unlock an episode and mint it as an NFT.
```clarity
(unlock-episode u1 (some "REFERRAL123"))
```
- Requires sufficient milestone progress
- Pays unlock fee to episode creator
- Mints episode NFT to caller
- Processes referral bonus if provided

#### `create-referral-code`
Generate a unique referral code.
```clarity
(create-referral-code "MYCODE123")
```

### 📊 Query Functions

#### `get-episode`
Retrieve episode information.
```clarity
(get-episode u1)
```

#### `get-user-stats`
Get comprehensive listener statistics.
```clarity
(get-user-stats 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

#### `get-episode-ownership`
Check if a user owns a specific episode.
```clarity
(get-episode-ownership u1 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

## 🎯 Milestone System

The contract features a progressive milestone system that rewards loyal listeners:

| Episodes Unlocked | Discount Bonus (µSTX) | Achievement |
|------------------|----------------------|-------------|
| 5+ | 50,000 | 🌱 Seedling |
| 10+ | 100,000 | 🌿 Growing |
| 25+ | 250,000 | 🌳 Flourishing |
| 50+ | 500,000 | 🏆 Master |

## 💰 Referral System

- 🔗 **Create unique codes**: Generate personalized referral codes
- 💸 **Earn 10% bonus**: Get 10% of unlock fees from referred users
- 📈 **Track performance**: Monitor your referral statistics

## 🛠️ Usage Examples

### Creating Your First Episode

```clarity
;; Create a premium episode requiring 5 unlocked episodes
(create-episode 
  "The Dark Tower: Part 1" 
  "Journey begins in Roland's world of gunslinging and ancient mysteries"
  u5
  u2000000
)
```

### Unlocking with Referral

```clarity
;; Unlock episode 3 with friend's referral code
(unlock-episode u3 (some "FRIEND2024"))
```

### Checking Progress

```clarity
;; View your listener journey
(get-user-stats 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
;; Returns: {total-episodes-unlocked: u12, total-referrals: u3, ...}
```

## 🔧 Configuration

### Default Settings
- **Referral Bonus**: 10% of unlock fees
- **Base Unlock Fee**: 1,000,000 µSTX
- **Maximum Referral Rate**: 50%

### Admin Controls
Contract owners can adjust:
- Referral bonus percentages
- Base unlock fees  
- Episode activation status

## 🧪 Testing

The contract includes comprehensive test coverage. Run tests with:

```bash
npm test
```

## 📊 Contract Statistics

- **Total Functions**: 15+ (public, private, read-only)
- **Lines of Code**: 280+
- **Storage Maps**: 7 different data structures
- **Error Handling**: 8 comprehensive error types

## 🤝 Contributing

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 🌐 Community

- 💬 [Discord](https://discord.gg/stacks)
- 🐦 [Twitter](https://twitter.com/stacks)
- 📖 [Documentation](https://docs.stacks.co/)

## ⚡ Quick Start Checklist

- [ ] Install Clarinet
- [ ] Clone repository
- [ ] Run `clarinet check`
- [ ] Deploy to testnet
- [ ] Create first episode
- [ ] Set up referral code
- [ ] Start building your listener community!

---

**Built with ❤️ on Stacks** | **Empowering Creators, Rewarding Listeners** 🎧✨

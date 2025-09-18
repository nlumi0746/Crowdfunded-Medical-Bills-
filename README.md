# 🏥 Crowdfunded Medical Bills Smart Contract

A decentralized crowdfunding platform built on Stacks blockchain for raising funds to help cover medical expenses. This smart contract enables patients to create fundraising campaigns and allows the community to contribute STX tokens to support those in need.

## ✨ Features

- 🎯 **Create Medical Campaigns**: Patients can create fundraising campaigns with titles, descriptions, and target amounts
- 💰 **Secure Contributions**: Community members can contribute STX tokens to active campaigns
- ⏰ **Time-Based Campaigns**: Campaigns have configurable durations and automatic expiry
- 🔒 **Fund Withdrawal**: Campaign creators can withdraw funds when target is met or campaign expires
- 💸 **Refund System**: Contributors can claim refunds if campaigns fail to meet targets
- ✅ **Campaign Verification**: Contract owner can verify legitimate medical campaigns
- 📊 **Progress Tracking**: Real-time tracking of campaign progress and remaining time
- 🛡️ **Campaign Management**: Ability to extend, deactivate, and manage campaigns

## 🚀 Quick Start


## 📋 Contract Functions

### Public Functions

#### `create-campaign`
Creates a new medical fundraising campaign.

**Parameters:**
- `title` (string-ascii 100): Campaign title
- `description` (string-ascii 500): Detailed description of medical need
- `target-amount` (uint): Fundraising goal in microSTX
- `duration-blocks` (uint): Campaign duration in Stacks blocks

**Returns:** Campaign ID on success

#### `contribute`
Contribute STX tokens to an active campaign.

**Parameters:**
- `campaign-id` (uint): ID of the campaign to support
- `amount` (uint): Contribution amount in microSTX

**Returns:** Contribution amount on success

#### `withdraw-funds`
Allows campaign creator to withdraw raised funds.

**Parameters:**
- `campaign-id` (uint): Campaign ID to withdraw from

**Returns:** Withdrawal amount on success

**Requirements:**
- Must be campaign creator
- Campaign must be expired OR target amount reached
- Funds not already withdrawn

#### `refund`
Allows contributors to claim refunds from failed campaigns.

**Parameters:**
- `campaign-id` (uint): Campaign ID to refund from

**Returns:** Refund amount on success

**Requirements:**
- Campaign must be expired
- Target amount not reached
- Must have made a contribution

#### `verify-campaign`
**Admin Only** - Verifies the legitimacy of a medical campaign.

**Parameters:**
- `campaign-id` (uint): Campaign ID to verify

#### `extend-campaign`
Allows campaign creator to extend the campaign duration.

**Parameters:**
- `campaign-id` (uint): Campaign ID to extend
- `additional-blocks` (uint): Additional blocks to add

### Read-Only Functions

#### `get-campaign`
Retrieves campaign details.

**Parameters:**
- `campaign-id` (uint): Campaign ID

**Returns:** Campaign data structure or none

#### `get-campaign-progress`
Gets campaign progress information.

**Parameters:**
- `campaign-id` (uint): Campaign ID

**Returns:** Object with current amount, target, percentage, and time remaining

#### `is-campaign-active`
Checks if a campaign is currently active.

**Parameters:**
- `campaign-id` (uint): Campaign ID

**Returns:** Boolean indicating if campaign is active

#### `get-contributor-total`
Gets total contribution amount from a specific contributor.

**Parameters:**
- `campaign-id` (uint): Campaign ID
- `contributor` (principal): Contributor's address

**Returns:** Total contribution amount

## 🏗️ Data Structures

### Campaign Structure
```clarity
{
  patient: principal,
  title: (string-ascii 100),
  description: (string-ascii 500),
  target-amount: uint,
  current-amount: uint,
  end-block: uint,
  active: bool,
  verified: bool,
  withdrawn: bool
}
```

## 🛠️ Usage Examples

### Creating a Campaign
```clarity
(contract-call? .crowdfunded-medical-bills create-campaign 
  "Emergency Surgery Fund" 
  "Need help covering costs for urgent appendectomy surgery"
  u1000000000  ;; 1000 STX in microSTX
  u1440        ;; ~10 days in blocks
)
```

### Contributing to a Campaign
```clarity
(contract-call? .crowdfunded-medical-bills contribute 
  u1           ;; Campaign ID
  u50000000    ;; 50 STX contribution
)
```

### Checking Campaign Progress
```clarity
(contract-call? .crowdfunded-medical-bills get-campaign-progress u1)
```

## ⚠️ Important Notes

- **Amounts**: All STX amounts are in microSTX (1 STX = 1,000,000 microSTX)
- **Time**: Campaign durations are measured in Stacks blocks (~10 minutes per block)
- **Security**: Always verify campaign legitimacy before contributing
- **Refunds**: Only available for failed campaigns after expiry
- **Withdrawals**: Only campaign creators can withdraw funds

## 🔐 Security Considerations

- Contract owner verification adds trust layer
- Time-locked withdrawals prevent premature fund access
- Refund mechanism protects contributors from failed campaigns
- Input validation prevents invalid campaign parameters


---

*Built with ❤️ for the Stacks community to help those in medical need*

# Crowdfunded Medical Bills 


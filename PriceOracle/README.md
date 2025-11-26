# PriceOracle - Decentralized Price Feed Protocol

A decentralized oracle network built on the Stacks blockchain for tracking and publishing reliable asset price data with configurable confidence levels.

## Overview

PriceOracle enables a network of trusted price feed providers to submit and synchronize price data across the Stacks ecosystem. Users can query prices with different confidence tiers, subscribe to automatic updates, and access historical price snapshots.

## Features

### 🔮 Oracle Network
- **Decentralized Providers**: Multiple independent oracles can register and submit price data
- **Submission Tracking**: Monitor oracle activity and submission counts
- **Provider Management**: Contract owner can activate or deactivate oracle providers

### 📊 Multi-Tier Pricing
- **Low Confidence**: Basic price tier for general reference
- **Medium Confidence**: Standard price tier with moderate reliability
- **High Confidence**: Premium price tier with highest accuracy
- **Confidence Scores**: Each snapshot includes a confidence score (0-100)

### 👤 Subscriber Configuration
- **Price Limits**: Set maximum acceptable price thresholds
- **Auto-Update**: Enable automatic price refresh
- **Tier Preferences**: Choose preferred confidence level

### 📝 Price Queries
- **Query Logging**: Track all price requests with unique identifiers
- **Fulfillment Tracking**: Monitor query completion status
- **Historical Records**: Access past price queries by ID

## Smart Contract Functions

### Read-Only Functions

#### `get-current-prices`
Returns the latest price snapshot for all confidence tiers.

```clarity
(get-current-prices)
```

#### `get-price-by-tier`
Fetch price for a specific confidence tier: "basic", "standard", or "premium".

```clarity
(get-price-by-tier "standard")
```

#### `get-subscriber-settings`
Retrieve subscription configuration for a specific user.

```clarity
(get-subscriber-settings 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

#### `calculate-price`
Calculate scaled price based on tier and multiplier.

```clarity
(calculate-price "premium" u2)
```

#### `get-confidence-score`
Get the current confidence score (0-100).

```clarity
(get-confidence-score)
```

#### `is-oracle-active`
Check if a provider address is an active oracle.

```clarity
(is-oracle-active 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Public Functions

#### `register-as-oracle`
Register the caller as a new oracle provider.

```clarity
(register-as-oracle)
```

#### `submit-price-data`
Submit new price data across all confidence tiers (oracle providers only).

```clarity
(submit-price-data u1000 u2000 u3000 u85)
```

Parameters:
- `low`: Low confidence price
- `medium`: Medium confidence price
- `high`: High confidence price
- `confidence`: Overall confidence score (0-100)

#### `configure-subscription`
Configure user subscription settings.

```clarity
(configure-subscription u5000000 true "premium")
```

#### `create-price-query`
Create a new price query request.

```clarity
(create-price-query 0x1234... "standard")
```

#### `fulfill-query`
Mark a price query as fulfilled (requester only).

```clarity
(fulfill-query 0x1234...)
```

### Admin Functions

#### `set-minimum-price`
Update the base minimum price (owner only).

```clarity
(set-minimum-price u2000)
```

#### `set-confidence-multiplier`
Adjust the confidence multiplier (owner only).

```clarity
(set-confidence-multiplier u175)
```

#### `deactivate-oracle`
Deactivate an oracle provider (owner only).

```clarity
(deactivate-oracle 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u600 | `err-owner-only` | Action requires contract owner |
| u601 | `err-invalid-price` | Invalid price value provided |
| u602 | `err-invalid-confidence` | Confidence score out of range |
| u603 | `err-unauthorized` | Caller not authorized for action |
| u604 | `err-already-exists` | Record already exists |
| u605 | `err-not-found` | Record not found |

## Usage Example

### For Oracle Providers

```clarity
;; 1. Register as an oracle
(contract-call? .price-oracle register-as-oracle)

;; 2. Submit price data
(contract-call? .price-oracle submit-price-data 
  u1000000  ;; low confidence
  u1500000  ;; medium confidence  
  u2000000  ;; high confidence
  u90)      ;; 90% confidence score
```

### For Price Consumers

```clarity
;; 1. Configure subscription preferences
(contract-call? .price-oracle configure-subscription
  u10000000  ;; price limit
  true       ;; auto-update
  "premium") ;; tier preference

;; 2. Query current price
(contract-call? .price-oracle get-price-by-tier "premium")

;; 3. Create a price query log
(contract-call? .price-oracle create-price-query 
  0xabcd1234... 
  "standard")
```

## Architecture

### Data Storage

- **price-snapshots**: Historical price data indexed by block height
- **oracle-providers**: Registry of authorized price feed providers
- **subscriber-settings**: User preferences and configurations
- **price-queries**: Log of all price requests and fulfillments

### Security Model

- Only registered oracles can submit price data
- Contract owner controls oracle activation/deactivation
- Users can only fulfill their own queries
- Price validation ensures proper tier ordering

## Development

### Testing

Ensure proper validation of:
- Price tier ordering (low < medium < high)
- Confidence scores (0-100 range)
- Oracle authorization
- Query ownership

### Deployment

Deploy with Clarinet or your preferred Stacks development tool:

```bash
clarinet deploy price-oracle.clar
```

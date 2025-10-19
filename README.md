# GovernmentBid

A multi-signature wallet smart contract for government contracts requiring approval from both the government agency and contractor before fund execution on the Stacks blockchain.

## Overview

GovernmentBid is a Clarity smart contract that manages government contract funds with a dual-approval mechanism. It ensures transparency and accountability in government procurement by requiring both the contracting agency and contractor to approve before funds are released.

## Features

- **Multi-Signature Approval**: Requires approval from both government agency and contractor
- **Secure Fund Management**: STX tokens are held securely until both parties approve
- **Contract Lifecycle Management**: Complete workflow from creation to execution
- **Flexible Funding**: Anyone can fund a contract, enabling transparent public funding
- **Immutable Execution**: Once executed, contracts cannot be modified or re-executed
- **Comprehensive Validation**: Built-in checks for authorization, fund sufficiency, and contract state
- **Read-Only Queries**: Multiple functions to inspect contract state without modification

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Version**: 1.0.0
- **Clarity Version**: 3
- **Token Standard**: STX (native Stacks token)

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- Node.js (for testing and development)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd GovernmentBid
```

2. Navigate to the contract directory:
```bash
cd GovernmentBid_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify the installation:
```bash
clarinet check
```

## Usage Examples

### Creating a Contract

```clarity
;; Create a new government contract
(contract-call? .GovernmentBid create-contract
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM  ;; agency address
  'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG  ;; contractor address
  u1000000                                      ;; amount in microSTX
  "Road Construction Project Phase 1")         ;; description
```

### Funding a Contract

```clarity
;; Fund an existing contract (contract-id: 0)
(contract-call? .GovernmentBid fund-contract u0 u1000000)
```

### Approving a Contract

```clarity
;; Agency approves (called by agency principal)
(contract-call? .GovernmentBid agency-approve u0)

;; Contractor approves (called by contractor principal)
(contract-call? .GovernmentBid contractor-approve u0)
```

### Executing a Contract

```clarity
;; Execute contract after both parties approve (can be called by either party)
(contract-call? .GovernmentBid execute-contract u0)
```

### Querying Contract Information

```clarity
;; Get contract details
(contract-call? .GovernmentBid get-contract u0)

;; Get contract balance
(contract-call? .GovernmentBid get-contract-balance u0)

;; Check if fully approved
(contract-call? .GovernmentBid is-fully-approved u0)

;; Check if executed
(contract-call? .GovernmentBid is-executed u0)

;; Get current contract nonce (next contract ID)
(contract-call? .GovernmentBid get-contract-nonce)
```

## Contract Functions Documentation

### Public Functions

#### `create-contract`
Creates a new government contract with specified parties and amount.

**Parameters:**
- `agency` (principal): Government agency address
- `contractor` (principal): Contractor address
- `amount` (uint): Contract amount in microSTX
- `description` (string-ascii 256): Contract description

**Returns:** `(response uint uint)` - Contract ID on success

**Requirements:**
- Amount must be greater than 0

---

#### `fund-contract`
Adds funds to an existing contract. Can be called by anyone.

**Parameters:**
- `contract-id` (uint): ID of the contract to fund
- `amount` (uint): Amount to fund in microSTX

**Returns:** `(response bool uint)`

**Requirements:**
- Contract must exist
- Amount must be greater than 0

---

#### `agency-approve`
Government agency approves the contract.

**Parameters:**
- `contract-id` (uint): ID of the contract to approve

**Returns:** `(response bool uint)`

**Requirements:**
- Caller must be the designated agency
- Contract must not already be approved by agency
- Contract must not be executed

---

#### `contractor-approve`
Contractor approves the contract.

**Parameters:**
- `contract-id` (uint): ID of the contract to approve

**Returns:** `(response bool uint)`

**Requirements:**
- Caller must be the designated contractor
- Contract must not already be approved by contractor
- Contract must not be executed

---

#### `execute-contract`
Executes the contract and transfers funds to contractor.

**Parameters:**
- `contract-id` (uint): ID of the contract to execute

**Returns:** `(response bool uint)`

**Requirements:**
- Caller must be either agency or contractor
- Both parties must have approved
- Contract must not already be executed
- Contract balance must be sufficient

---

### Read-Only Functions

#### `get-contract`
Retrieves complete contract details.

**Parameters:**
- `contract-id` (uint): Contract ID

**Returns:** Contract data or none

---

#### `get-contract-balance`
Gets the current balance of a contract.

**Parameters:**
- `contract-id` (uint): Contract ID

**Returns:** Balance data

---

#### `get-contract-nonce`
Returns the next contract ID to be created.

**Returns:** `(response uint uint)`

---

#### `is-fully-approved`
Checks if both parties have approved the contract.

**Parameters:**
- `contract-id` (uint): Contract ID

**Returns:** `(response bool uint)`

---

#### `is-executed`
Checks if the contract has been executed.

**Parameters:**
- `contract-id` (uint): Contract ID

**Returns:** `(response bool uint)`

---

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller is not authorized for this action |
| u101 | ERR-CONTRACT-NOT-FOUND | Contract ID does not exist |
| u102 | ERR-ALREADY-APPROVED | Party has already approved this contract |
| u103 | ERR-INSUFFICIENT-FUNDS | Contract balance is insufficient |
| u104 | ERR-ALREADY-EXECUTED | Contract has already been executed |
| u105 | ERR-NOT-APPROVED | Contract is not fully approved |
| u106 | ERR-INVALID-AMOUNT | Amount must be greater than zero |
| u107 | ERR-CONTRACT-EXISTS | Contract already exists |

## Deployment Guide

### Local Development (Devnet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy and interact with the contract in the REPL.

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deployments apply -p testnet
```

### Mainnet Deployment

1. Review and update `settings/Mainnet.toml`

2. Thoroughly test on testnet before mainnet deployment

3. Deploy to mainnet:
```bash
clarinet deployments apply -p mainnet
```

**Important:** Always audit the contract and test extensively before mainnet deployment.

## Security Notes

### Best Practices

1. **Dual Authorization**: The contract enforces a two-party approval system, preventing unilateral fund transfers
2. **Immutable Execution**: Contracts can only be executed once, preventing replay attacks
3. **Balance Verification**: Execution requires sufficient contract balance
4. **Access Control**: Only designated parties can approve; either party can execute once approved
5. **State Validation**: Multiple checks prevent invalid state transitions

### Considerations

- **Contract Funding**: Anyone can fund a contract. Consider implementing access controls if needed
- **Fund Recovery**: There is no mechanism to withdraw funds from unexecuted contracts. Consider adding a cancellation mechanism for specific use cases
- **Amount Validation**: The contract validates that amounts are greater than zero
- **Block Height Tracking**: Contract creation time is recorded using `stacks-block-height`

### Audit Recommendations

Before production use:
- Conduct a professional security audit
- Implement comprehensive unit and integration tests
- Test all edge cases and error conditions
- Review gas consumption and optimize if necessary
- Consider implementing time locks or cancellation mechanisms
- Add event logging for better transparency

## Contract Workflow

1. **Creation**: A contract is created with agency, contractor, amount, and description
2. **Funding**: The contract is funded (by agency, contractor, or third party)
3. **Agency Approval**: Government agency reviews and approves
4. **Contractor Approval**: Contractor reviews and approves
5. **Execution**: Either party executes the contract, transferring funds to the contractor

## Development

### Running Tests

```bash
clarinet test
```

### Checking Contract

```bash
clarinet check
```

### Project Structure

```
GovernmentBid/
├── GovernmentBid_contract/
│   ├── contracts/
│   │   └── GovernmentBid.clar
│   ├── settings/
│   │   ├── Devnet.toml
│   │   ├── Testnet.toml
│   │   └── Mainnet.toml
│   ├── Clarinet.toml
│   └── package.json
└── README.md
```

## License

Please refer to the project license file for licensing information.

## Contributing

Contributions are welcome. Please submit pull requests or open issues for bugs and feature requests.

## Support

For questions or support, please open an issue in the repository.

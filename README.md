# ZkSync Era Native Account Abstraction

A minimal smart contract wallet implementing **native Account Abstraction** on zkSync Era using the `IAccount` interface.

This project demonstrates how to build a simple AA account that can:
- Validate transactions (signature + nonce checks)
- Pay for its own gas (no paymaster)
- Execute arbitrary calls

Built with **Foundry + zkSync tooling**.

## Features

- Full implementation of `IAccount` interface
- EIP-712 signature validation
- Native zkSync transaction support (`Transaction` struct)
- Gas payment via `payForTransaction`
- Tested with zkSync EraVM (`--zksync` flag)

## Prerequisites

- [Foundry](https://getfoundry.sh/) (latest)
- `foundryup-zksync` (for zkSync compiler)

```
curl -L https://foundry.paradigm.xyz | bash
foundryup-zksync
```

## QuickStart

### 1. Clone Repo

```
git clone https://github.com/Nuelonye/ZkSync-Era-Account-Abstraction
cd zksync-era-account-abstraction
```

```bash
forge install
```

### 2. Build and Test Project
```
forge build --zksync --system-mode=true
forge test --zksync --system-mode=true -vvvv
```

## Project Structure

```
├── src/
│   └── ZkMinimalAccount.sol
├── test/
│   └── ZkMinimalAccountTest.t.sol
├── lib/
│   ├── openzeppelin-contracts
│   └── foundry-era-contracts/
├── foundry.toml
└── remappings.txt
```

# Thank You
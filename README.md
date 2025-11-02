# Cold-Chain-Compliance

Traceable temperature compliance for perishable shipments on Stacks.

## Overview
Cold-Chain-Compliance provides two on-chain components:

- shipment-passport: A non-fungible shipment record with HACCP-style checkpoints and immutable metadata.
- temp-oracle: An append-only temperature log per shipment with tamper-evident hashing and breach detection.

No cross-contract calls are used; each contract is designed to operate independently and can be integrated off-chain.

## Goals
- Verifiable shipment identity and lifecycle events
- Transparent, append-only temperature logs
- Simple breach rules and attestations
- Minimalistic, auditable Clarity code

## Contracts

### shipment-passport
Core ideas:
- Mint a unique shipment token id with a canonical owner
- Record static metadata (e.g., description, sku, expected temp range as text)
- Append HACCP checkpoints (timestamped notes with actor and status)
- Freeze a shipment (mark complete/closed) to stop further mutation
- Transfer shipment ownership

State:
- next-id counter
- ownership map (id -> principal)
- metadata map (id -> {description, extra})
- checkpoints map (id -> list of checkpoints as a fixed-size vector or iterable log)
- frozen set

Key functions:
- create-shipment, set-meta, add-checkpoint, transfer, freeze, get-*

### temp-oracle
Core ideas:
- Append temperature samples per shipment id
- Keep a running content hash (chain-hash) for tamper evidence
- Simple breach rule using configured min/max thresholds stored per shipment id
- Allow an attestor to sign off a breach/clearance record

State:
- thresholds map (id -> {min, max})
- latest-hash map (id -> (optional) hash)
- samples count map (id -> uint)
- breaches set (id -> bool)

Key functions:
- set-thresholds, append-sample, get-latest-hash, get-status, attest-breach, clear-breach

## Development

Prerequisites:
- Clarinet installed (https://docs.hiro.so/clarinet)

Commands:
- clarinet check — typecheck and lint contracts
- clarinet console — local testing REPL

Project layout:
- contracts/ — Clarity source files (.clar)
- tests/ — Vitest/TypeScript tests scaffold
- Clarinet.toml — project configuration
- package.json — Node scripts and dev tooling

## Usage flow (suggested)
1) Mint a shipment in shipment-passport and record initial metadata
2) Append HACCP checkpoints as the shipment progresses
3) Configure temp thresholds in temp-oracle for the shipment id
4) Append temperature samples as they are collected
5) Monitor get-status for breach state; if breached, file an attestation

## Security considerations
- No cross-contract calls; integration is performed off-chain
- Authorization checks on mutating functions (owner/attestor)
- Append-only logging; frozen shipments block further changes

## License
MIT
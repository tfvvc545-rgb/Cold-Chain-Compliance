Summary

This PR introduces two standalone Clarity contracts that enable traceable cold-chain compliance without cross-contract calls.

What’s included

- contracts/shipment-passport.clar — Mintable shipment ledger with ownership, metadata, checkpoints, transfers, and freeze controls.
- contracts/temp-oracle.clar — Append-only temperature log per shipment id with thresholds, breach flags, and attestations.

Design notes

- Simplicity first: minimal state and straightforward authorization (owner or manager per id).
- No traits or cross-contract calls; off-chain systems can coordinate ids between contracts.
- Append-only logs provide clear audit trails; breach state is explicit and requires deliberate clearing.

How to test locally

- clarinet check — Typecheck both contracts (should pass cleanly).
- clarinet console — Try common flows:
  - (contract-call? .shipment-passport create-shipment tx-sender "Init" "SKU-123")
  - (contract-call? .shipment-passport add-checkpoint u1 "Pickup" "loaded")
  - (contract-call? .temp-oracle set-manager u1 tx-sender)
  - (contract-call? .temp-oracle set-thresholds u1 -5 8)
  - (contract-call? .temp-oracle append-sample u1 10) ;; expect breach
  - (contract-call? .temp-oracle clear-breach u1)

Security and constraints

- Authorization guarded on all mutating entry points.
- Shipments can be frozen to prevent further mutation.
- Temperature thresholds require a manager; optional attestor may toggle breach flags.

Documentation

- See README.md for system overview, goals, and usage flow.

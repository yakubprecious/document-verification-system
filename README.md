A blockchain-based solution for verifying the authenticity of lost or misplaced identification documents, certificates, diplomas, licenses, and other official records. This system allows authorized issuers to register documents on-chain, enabling instant verification even when physical copies are unavailable.

## Overview

When documents are lost, stolen, or damaged, verifying their legitimacy becomes challenging. This smart contract provides a tamper-proof registry where document issuers can record official documents, and anyone can verify their authenticity using document identifiers and holder information.

## Core Features

### Document Registration
- Authorized issuers can register documents with unique identifiers
- Records include document type, holder details, issuance date, and expiration
- Supports various document categories (ID cards, passports, certificates, licenses, diplomas)
- Permanent on-chain storage prevents tampering or unauthorized modifications

### Verification System
- Instant verification using document ID and holder information
- Public verification endpoint accessible to anyone
- Returns full document details including validity status
- Checks expiration dates automatically

### Issuer Management
- Contract deployer controls issuer authorization
- Add or revoke issuer privileges
- Issuers can update or revoke their own documents
- Multi-issuer support for different organizations

### Document Lifecycle
- Mark documents as revoked (for fraud, replacement, etc.)
- Update expiration dates when renewals occur
- Track document status (active, expired, revoked)
- Immutable audit trail of all actions

## Use Cases

- **Lost ID Cards**: Verify government-issued identification when physical card is missing
- **Academic Credentials**: Confirm diploma or certificate authenticity for employers
- **Professional Licenses**: Validate medical, legal, or other professional certifications
- **Travel Documents**: Verify passport information in emergency situations
- **Insurance Documents**: Confirm policy details when paperwork is unavailable

## Technical Details

### Data Structure

Documents are stored with:
- Unique document identifier (hash or serial number)
- Document type classification
- Holder's name and identification
- Issuing authority principal
- Issue and expiration timestamps
- Active/revoked status flag

### Security Features

- Only authorized issuers can register documents
- Issuers can only modify their own documents
- Contract owner maintains issuer registry
- All verification operations are read-only and public
- Status changes are permanently recorded

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity smart contracts

### Installation

```bash
# Clone the repository
cd document-verification-system

# Check contract syntax
clarinet check

# Run tests
npm test
```

### Deployment

Deploy the contract to Stacks blockchain using Clarinet or your preferred deployment method. The deployer becomes the contract owner with issuer management privileges.

## Contract Functions

### Administrative
- `add-issuer`: Grant document issuance rights to an organization
- `revoke-issuer`: Remove issuance privileges

### Document Management
- `register-document`: Create new document record
- `update-expiration`: Extend or modify expiration date
- `revoke-document`: Mark document as invalid

### Verification
- `verify-document`: Check authenticity and status
- `get-document-details`: Retrieve complete document information
- `check-issuer-status`: Verify issuer authorization

## Example Workflow

1. Government agency is added as authorized issuer
2. Agency registers citizen's ID card with unique serial number
3. Citizen loses physical ID card
4. Bank verifies ID authenticity using blockchain registry
5. Citizen gets replacement; old document is revoked
6. Future verifications return revoked status for old ID

## License

MIT License - See LICENSE file for details

## Contributing

Contributions are welcome. Please ensure all tests pass and contracts are syntactically valid before submitting.

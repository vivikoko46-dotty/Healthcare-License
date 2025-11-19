# Healthcare License Verification System

## Overview
A decentralized blockchain-based system for verifying and tracking medical professional licenses issued by accredited healthcare facilities. This system ensures transparency, security, and immutability of medical credentials.

## Key Features
- **Secure License Issuance**: Only accredited medical facilities can issue licenses
- **Verification Milestones**: Track ongoing competency verification and professional development
- **Facility Accreditation**: Multi-tier accreditation system for healthcare institutions
- **Practitioner Records**: Comprehensive tracking of practitioner licensing status
- **Competency Scoring**: Minimum competency thresholds ensure quality standards
- **License Validity**: Time-based license expiration with block height tracking

## Core Functions

### Administrator Functions
- `accredit-medical-facility`: Register and accredit healthcare facilities
- `deactivate-system`: Pause system operations for maintenance
- `reactivate-system`: Resume system operations

### Facility Functions
- `issue-medical-license`: Issue licenses to registered practitioners
- `register-practitioner`: Register practitioners with the facility
- `add-verification-milestone`: Record competency verifications
- `suspend-practice`: Revoke or suspend practitioner licenses

### Query Functions
- `get-medical-license`: Retrieve full license information
- `verify-license-validity`: Check if license is current and valid
- `check-practitioner-status`: Check practitioner's current status
- `is-facility-accredited`: Verify facility accreditation status

## Security Features
- Role-based access control (administrators, facilities, practitioners)
- Input validation on all parameters
- Hash-based practitioner anonymization
- Block height-based license expiration
- Immutable audit trail via blockchain
- Minimum competency score requirements

## Deployment
Deploy to Stacks blockchain testnet or mainnet. Ensure the deployer principal is set as the LICENSE_AUTHORITY.

## Testing
Test all public functions with valid and invalid inputs. Verify access controls are properly enforced.

# Library Resource Sharing Network

A decentralized library resource sharing network built on Stacks blockchain using Clarity smart contracts. This system enables multiple libraries to share resources, manage inter-library loans, track late fees, and coordinate digital rights management.

## System Overview

The Library Resource Sharing Network consists of five interconnected smart contracts:

### 1. Resource Registry (`resource-registry.clar`)
- Manages the catalog of all books and digital resources
- Tracks availability across different libraries
- Handles resource metadata and categorization
- Supports both physical and digital resource types

### 2. Library Management (`library-management.clar`)
- Registers and manages participating libraries
- Tracks library-specific policies and capabilities
- Manages library staff permissions and roles
- Handles library reputation and trust scores

### 3. Loan Processing (`loan-processing.clar`)
- Processes inter-library loan requests
- Manages loan approval workflows
- Tracks loan status and due dates
- Handles loan extensions and renewals

### 4. Fee Management (`fee-management.clar`)
- Calculates and tracks late fees
- Manages fee collection and distribution
- Handles fee waivers and adjustments
- Processes payments between libraries

### 5. Digital Rights (`digital-rights.clar`)
- Manages digital content licensing
- Tracks usage rights and restrictions
- Handles concurrent access limits
- Manages subscription-based resources

## Key Features

- **Decentralized Resource Sharing**: Libraries can share resources without central authority
- **Automated Loan Processing**: Smart contracts handle loan requests and approvals
- **Transparent Fee Management**: All fees and payments are tracked on-chain
- **Digital Rights Protection**: Licensed content usage is properly managed
- **Inter-library Coordination**: Seamless coordination between participating libraries

## Data Structures

### Resource Types
- Physical books and materials
- Digital books and documents
- Research databases
- Multimedia content
- Special collections

### Loan States
- Requested
- Approved
- In Transit
- Active
- Returned
- Overdue

### Fee Types
- Late fees
- Processing fees
- Shipping costs
- Digital access fees

## Getting Started

1. Deploy all five contracts to the Stacks blockchain
2. Register your library using the library-management contract
3. Add your resources to the resource-registry
4. Configure your loan policies and fee structures
5. Start processing inter-library loan requests

## Testing

Run the comprehensive test suite:

\`\`\`bash
npm test
\`\`\`

The test suite covers all contract functionality including edge cases and error conditions.

## Architecture Benefits

- **Transparency**: All transactions are recorded on-chain
- **Trust**: Smart contracts eliminate need for intermediaries
- **Efficiency**: Automated processing reduces manual overhead
- **Scalability**: Network can grow without central bottlenecks
- **Interoperability**: Standardized interfaces enable easy integrations

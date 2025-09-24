# Expense Reimbursement DAO

Decentralized expense approval system for corporate reimbursements with multi-signature authorization built on the Stacks blockchain using Clarity smart contracts.

## Overview

The Expense Reimbursement DAO is a decentralized autonomous organization designed to streamline corporate expense management through blockchain-based approval workflows. The system enables transparent, democratic decision-making for expense reimbursements while maintaining security through multi-signature authorization mechanisms.

## Features

### Core Functionality
- **Decentralized Approval Process**: Democratic voting system for expense approvals
- **Multi-Signature Authorization**: Configurable approval thresholds for different expense categories
- **Automated Reimbursement Processing**: Instant payouts upon approval completion
- **Expense Category Management**: Structured classification of expenses with custom approval rules
- **Real-time Tracking**: Complete visibility into expense submission and approval status
- **Budget Management**: Automated budget tracking and spending limits enforcement
- **Audit Trail**: Immutable records of all submissions, approvals, and payments

### DAO Governance Features
- **Voting Mechanisms**: Weighted voting based on stake or role hierarchy
- **Proposal System**: Structured expense proposals with detailed justification
- **Approval Workflows**: Customizable multi-step approval processes
- **Delegation Support**: Vote delegation to trusted representatives
- **Quorum Requirements**: Minimum participation thresholds for valid decisions
- **Time-locked Decisions**: Cooling-off periods for large expense approvals
- **Emergency Overrides**: Fast-track approvals for urgent expenses

## Smart Contracts

### expense-approval.clar
Main contract handling:
- Expense submission and categorization
- Multi-signature approval workflows
- Automated reimbursement processing
- Voting mechanism implementation
- Budget management and controls
- Audit trail maintenance

## Architecture

```
┌─────────────────┐    ┌─────────────────┐    ┌─────────────────┐
│   Employees     │    │   Approvers     │    │   Finance Team  │
└─────────┬───────┘    └─────────┬───────┘    └─────────┬───────┘
          │                      │                      │
          ▼                      ▼                      ▼
┌─────────────────────────────────────────────────────────────────┐
│                Expense Approval DAO Contract                   │
├─────────────────────────────────────────────────────────────────┤
│  • Expense Submissions      • Multi-Sig Approvals             │
│  • Category Management      • Voting Mechanisms               │
│  • Budget Controls          • Reimbursement Processing        │
│  • Audit & Compliance       • DAO Governance                  │
└─────────────────────────────────────────────────────────────────┘
          │
          ▼
┌─────────────────────────────────────────────────────────────────┐
│                    Stacks Blockchain                           │
└─────────────────────────────────────────────────────────────────┘
```

## Installation

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- [Node.js](https://nodejs.org/) (v16 or higher)
- [Stacks Wallet](https://www.hiro.so/wallet) for testing

### Setup
1. Clone the repository:
   ```bash
   git clone https://github.com/eyibra/expense-reimbursement-dao.git
   cd expense-reimbursement-dao
   ```

2. Install dependencies:
   ```bash
   npm install
   ```

3. Run tests:
   ```bash
   clarinet test
   ```

4. Check contracts:
   ```bash
   clarinet check
   ```

## Usage

### Contract Deployment
1. Configure your deployment settings in `settings/Devnet.toml`
2. Deploy to local devnet:
   ```bash
   clarinet integrate
   ```

### Basic Operations

#### Submit Expense
```clarity
(contract-call? .expense-approval submit-expense 
  u50000           ;; amount in micro-STX
  \"Travel\"        ;; category
  \"Business trip to conference\" ;; description
  \"receipt-hash-123\" ;; receipt hash
)
```

#### Approve Expense
```clarity
(contract-call? .expense-approval approve-expense 
  u1    ;; expense ID
  true  ;; approval vote
)
```

#### Process Reimbursement
```clarity
(contract-call? .expense-approval process-reimbursement 
  u1    ;; expense ID
)
```

#### Add Approver
```clarity
(contract-call? .expense-approval add-approver 
  'SP1HTBVD3JG9C05J7HBJTHGR0GGW7KXW28M5JS8QE
  u100  ;; voting weight
)
```

## DAO Governance

### Voting System
- **Weighted Voting**: Each approver has a configurable voting weight
- **Approval Threshold**: Minimum percentage of votes required for approval
- **Quorum Requirements**: Minimum participation for valid decisions
- **Time Limits**: Voting periods with automatic closure

### Expense Categories
- **Travel**: Business travel and accommodation expenses
- **Equipment**: Office supplies, technology, and equipment purchases
- **Marketing**: Advertising, promotional materials, and events
- **Operations**: Utilities, rent, insurance, and operational costs
- **Emergency**: Urgent expenses with fast-track approval
- **Custom**: Configurable categories for specific organizational needs

### Approval Workflows

#### Standard Workflow
1. Employee submits expense with documentation
2. Automatic categorization and routing to relevant approvers
3. Voting period opens with configurable duration
4. Approvers review and vote on the expense
5. Automatic reimbursement upon reaching approval threshold
6. Audit trail creation and notification

#### Emergency Workflow
1. Employee marks expense as emergency with justification
2. Reduced approval threshold and voting period
3. Automatic escalation to senior approvers
4. Fast-track processing with post-approval review

## Security Features

- **Multi-Signature Security**: Configurable approval thresholds prevent unilateral decisions
- **Role-Based Access**: Hierarchical permissions with principle of least privilege
- **Budget Controls**: Automatic spending limits and category-based restrictions
- **Fraud Detection**: Pattern analysis and anomaly detection for suspicious expenses
- **Immutable Records**: Blockchain-based audit trail for regulatory compliance
- **Emergency Pause**: Circuit breaker functionality for system protection

## Compliance & Auditing

### Regulatory Compliance
- **Expense Documentation**: Mandatory receipt and justification requirements
- **Approval Trails**: Complete record of all approval decisions and rationale
- **Budget Tracking**: Real-time monitoring of departmental and category budgets
- **Tax Compliance**: Automatic categorization for tax reporting requirements
- **Policy Enforcement**: Configurable rules engine for corporate expense policies

### Audit Features
- **Immutable Ledger**: Blockchain-based record keeping
- **Real-time Monitoring**: Live dashboard for expense tracking and analysis
- **Historical Reports**: Comprehensive reporting for audit and compliance
- **Data Export**: Standard formats for integration with accounting systems
- **Anomaly Detection**: AI-powered identification of unusual spending patterns

## Integration

### External Systems
- **Accounting Software**: QuickBooks, SAP, Oracle integration capabilities
- **Banking Systems**: Direct integration with corporate banking APIs
- **Receipt Scanning**: OCR integration for automatic expense data extraction
- **Mobile Applications**: Native mobile apps for expense submission
- **Notification Systems**: Slack, email, and SMS notification support

### API Endpoints
- **REST API**: Complete programmatic access to all contract functions
- **Webhooks**: Real-time notifications for expense status changes
- **GraphQL**: Flexible data querying for analytics and reporting
- **SDK Support**: JavaScript, Python, and Go client libraries

## Testing

Run the test suite:
```bash
clarinet test
```

Run specific test file:
```bash
clarinet test tests/expense-approval_test.ts
```

Run integration tests:
```bash
npm run test:integration
```

## Contributing

1. Fork the repository
2. Create a feature branch: `git checkout -b feature/new-feature`
3. Make your changes and add tests
4. Run the test suite: `clarinet test`
5. Commit your changes: `git commit -am 'Add new feature'`
6. Push to the branch: `git push origin feature/new-feature`
7. Submit a pull request

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## Support

For support and questions:
- Create an issue in the GitHub repository
- Join our [Discord community](https://discord.gg/stacks)
- Check the [Clarinet documentation](https://docs.hiro.so/clarinet)

## Roadmap

- [ ] Advanced analytics dashboard
- [ ] Machine learning fraud detection
- [ ] Mobile application development
- [ ] Multi-chain deployment support
- [ ] Integration with major accounting platforms
- [ ] Automated policy enforcement engine
- [ ] Real-time budget optimization suggestions

---

Built with ❤️ on the Stacks blockchain
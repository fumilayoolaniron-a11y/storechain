
## Overview

StoreChain is a decentralized warehouse management system that enables:
- **Warehouse Creation & Management**: Create and manage multiple warehouses with capacity tracking
- **Product Registration**: Register products with detailed specifications and pricing
- **Inventory Tracking**: Real-time inventory management with quantity and ownership tracking
- **Ownership Transfers**: Secure transfer of goods ownership between parties
- **Access Control**: Role-based access with warehouse manager authorization
- **Transaction History**: Complete audit trail of all warehouse operations
- **Reservation System**: Reserve inventory for future transactions
- **Stock Monitoring**: Track minimum stock levels and capacity utilization

## Smart Contract Features

### Core Functionality

#### Warehouse Management
- Create warehouses with name, location, and capacity
- Track current stock levels and capacity utilization
- Authorize multiple managers per warehouse
- Monitor warehouse activity and performance

#### Product Registration
- Register products with comprehensive metadata
- Track product categories, pricing, and manufacturers
- Maintain product creation history and ownership

#### Inventory Operations
- Add inventory to warehouses with minimum stock alerts
- Remove inventory with proper authorization checks
- Transfer ownership between parties securely
- Reserve inventory for pending transactions
- Real-time quantity and availability tracking

#### Access Control & Security
- Contract owner privileges for system administration
- Warehouse-specific manager authorization
- Owner-based inventory access control
- Comprehensive error handling and validation

### Data Structures

#### Warehouses
```clarity
{
  name: string-ascii 50,
  location: string-ascii 100,
  capacity: uint,
  current-stock: uint,
  manager: principal,
  created-at: uint,
  is-active: bool
}
```

#### Products
```clarity
{
  name: string-ascii 50,
  description: string-ascii 200,
  category: string-ascii 30,
  unit-price: uint,
  manufacturer: string-ascii 50,
  created-by: principal,
  created-at: uint
}
```

#### Inventory
```clarity
{
  quantity: uint,
  owner: principal,
  last-updated: uint,
  minimum-stock: uint,
  reserved-quantity: uint
}
```

## Public Functions

### Warehouse Operations
- `create-warehouse(name, location, capacity)` - Create a new warehouse
- `authorize-manager(warehouse-id, manager)` - Authorize warehouse managers

### Product Operations
- `register-product(name, description, category, unit-price, manufacturer)` - Register new products

### Inventory Operations
- `add-inventory(warehouse-id, product-id, quantity, minimum-stock)` - Add inventory to warehouse
- `remove-inventory(warehouse-id, product-id, quantity, reason)` - Remove inventory from warehouse
- `transfer-ownership(warehouse-id, product-id, quantity, to-owner)` - Transfer goods ownership
- `reserve-inventory(warehouse-id, product-id, quantity)` - Reserve inventory for future use

### Read-Only Functions
- `get-warehouse(warehouse-id)` - Get warehouse information
- `get-product(product-id)` - Get product details
- `get-inventory(warehouse-id, product-id)` - Get inventory status
- `get-available-quantity(warehouse-id, product-id)` - Get available (non-reserved) quantity
- `get-transaction(transaction-id)` - Get transaction details
- `is-authorized-manager(warehouse-id, manager)` - Check manager authorization
- `get-capacity-utilization(warehouse-id)` - Get warehouse capacity usage percentage
- `is-below-minimum-stock(warehouse-id, product-id)` - Check if inventory is below minimum
- `get-total-warehouses()` - Get total number of warehouses
- `get-total-products()` - Get total number of registered products

## Error Codes

| Code | Description |
|------|-------------|
| u100 | ERR_UNAUTHORIZED - User not authorized for this operation |
| u101 | ERR_NOT_FOUND - Requested resource not found |
| u102 | ERR_ALREADY_EXISTS - Resource already exists |
| u103 | ERR_INSUFFICIENT_QUANTITY - Not enough inventory available |
| u104 | ERR_INVALID_INPUT - Invalid input parameters |
| u105 | ERR_WAREHOUSE_FULL - Warehouse capacity exceeded |
| u106 | ERR_WAREHOUSE_NOT_FOUND - Warehouse does not exist |
| u107 | ERR_NOT_WAREHOUSE_MANAGER - User not authorized as warehouse manager |
| u108 | ERR_PRODUCT_NOT_IN_WAREHOUSE - Product not found in specified warehouse |

## Usage Examples

### Creating a Warehouse
```clarity
(contract-call? .warehouse-manager create-warehouse "Main Warehouse" "New York, NY" u10000)
```

### Registering a Product
```clarity
(contract-call? .warehouse-manager register-product "iPhone 15" "Latest smartphone model" "Electronics" u999 "Apple Inc.")
```

### Adding Inventory
```clarity
(contract-call? .warehouse-manager add-inventory u1 u1 u100 u10)
```

### Transferring Ownership
```clarity
(contract-call? .warehouse-manager transfer-ownership u1 u1 u50 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

## Development

### Prerequisites
- Clarinet CLI installed
- Node.js (for testing)
- TypeScript

### Setup
1. Clone the repository
2. Navigate to the project directory
3. Install dependencies: `npm install`

### Testing
```bash
# Check contract syntax
clarinet check

# Run tests
npm test

# Type check
npm run typecheck
```

### Project Structure
```
storechain/
├── contracts/
│   └── warehouse-manager.clar    # Main warehouse management contract
├── tests/
│   └── warehouse-manager.test.ts # Contract tests
├── settings/
│   ├── Devnet.toml              # Development network settings
│   ├── Testnet.toml             # Testnet settings
│   └── Mainnet.toml             # Mainnet settings
├── docs/                        # Additional documentation
├── Clarinet.toml               # Project configuration
├── package.json                # Node.js dependencies
└── README.md                   # This file
```

## Security Considerations

- **Authorization Checks**: All sensitive operations require proper authorization
- **Input Validation**: Comprehensive validation of all input parameters
- **Overflow Protection**: Built-in protection against arithmetic overflows
- **Access Control**: Role-based permissions for different operations
- **Audit Trail**: Complete transaction history for accountability

## License

This project is open source and available under the [MIT License](LICENSE).

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Ensure all tests pass
6. Submit a pull request

## Support

For questions, issues, or contributions, please visit our [GitHub repository](https://github.com/your-username/storechain).
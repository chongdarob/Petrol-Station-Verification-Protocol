# ⛽ Petrol Station Verification Protocol

A blockchain-based smart contract system that validates actual fuel sales volume and prevents fuel subsidy fraud through digital pump logs and transparent verification mechanisms.

## 🚀 Overview

The Petrol Station Verification Protocol leverages the Stacks blockchain to create an immutable record of fuel transactions, ensuring transparency in fuel subsidy distribution and preventing fraudulent claims. The system provides real-time monitoring of petrol stations, pump operations, and fuel transactions.

## ✨ Key Features

- 🏪 **Station Registration**: Register and manage petrol stations with licensing verification
- ⛽ **Pump Management**: Track individual fuel pumps with calibration and maintenance records
- 📊 **Transaction Logging**: Immutable fuel transaction records with cryptographic verification
- 💰 **Subsidy Management**: Automated fuel subsidy calculation and distribution
- 🛡️ **Anti-Fraud System**: Real-time fraud detection and station suspension mechanisms
- 📈 **Analytics**: Daily volume tracking and comprehensive reporting

## 🛠️ Smart Contract Functions

### Public Functions

#### Station Management
- `register-station` - Register a new petrol station
- `suspend-station` - Suspend a station for violations
- `reactivate-station` - Reactivate a suspended station

#### Pump Operations
- `register-pump` - Register a new fuel pump at a station
- `calibrate-pump` - Update pump calibration records

#### Transaction Processing
- `record-transaction` - Log a fuel transaction with verification
- `set-subsidy-rate` - Set fuel subsidy rates (admin only)
- `add-subsidy-funds` - Add funds to the subsidy pool (admin only)

### Read-Only Functions

- `get-station-info` - Retrieve station details
- `get-pump-info` - Get pump information
- `get-transaction-info` - Fetch transaction details
- `get-daily-volume` - Get daily volume statistics
- `get-subsidy-rate` - Check current subsidy rates
- `get-contract-stats` - View overall contract statistics
- `verify-transaction-hash` - Verify transaction authenticity
- `get-station-fraud-score` - Check station fraud score

## 📋 Usage Instructions

### 1. Register a Petrol Station

```clarity
(contract-call? .Petrol-Station-Verification-Protocol register-station 
  "Shell Station Downtown" 
  "123 Main Street, City" 
  "PS-2024-001")
```

### 2. Register Fuel Pumps

```clarity
(contract-call? .Petrol-Station-Verification-Protocol register-pump 
  u1 
  "Wayne" 
  "Helix 6000")
```

### 3. Set Subsidy Rates (Admin Only)

```clarity
(contract-call? .Petrol-Station-Verification-Protocol set-subsidy-rate 
  "diesel" 
  u50 
  u10000)
```

### 4. Record Fuel Transactions

```clarity
(contract-call? .Petrol-Station-Verification-Protocol record-transaction 
  u1 
  u1 
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 
  "diesel" 
  u50 
  u1200)
```

### 5. Check Station Information

```clarity
(contract-call? .Petrol-Station-Verification-Protocol get-station-info u1)
```

## 🔒 Security Features

- **Role-based Access Control**: Only authorized operators can record transactions
- **Fraud Detection**: Automatic detection of suspicious volume patterns
- **Cryptographic Verification**: Each transaction includes a verification hash
- **Immutable Records**: All transactions are permanently recorded on blockchain
- **Station Suspension**: Automatic suspension for high fraud scores

## 📊 Data Structures

### Station Data
- Owner principal
- Station name and location
- License number
- Active status
- Registration block
- Total volume sold
- Fraud score

### Pump Data
- Manufacturer and model
- Installation and calibration dates
- Operational status
- Total dispensed volume
- Maintenance schedule

### Transaction Data
- Station and pump IDs
- Customer principal
- Fuel type and volume
- Pricing information
- Subsidy claimed
- Timestamp and block height
- Verification hash

## 🚨 Error Codes

- `ERR_UNAUTHORIZED (100)` - Unauthorized access attempt
- `ERR_STATION_NOT_FOUND (101)` - Station does not exist
- `ERR_PUMP_NOT_FOUND (102)` - Pump not found or not operational
- `ERR_INVALID_VOLUME (103)` - Invalid fuel volume
- `ERR_INVALID_PRICE (104)` - Invalid price per liter
- `ERR_STATION_EXISTS (105)` - Station already registered
- `ERR_PUMP_EXISTS (106)` - Pump already registered
- `ERR_INSUFFICIENT_SUBSIDY (107)` - Insufficient subsidy funds
- `ERR_FRAUD_DETECTED (108)` - Fraudulent activity detected
- `ERR_STATION_SUSPENDED (109)` - Station is suspended

## 🧪 Testing

Run the contract tests using Clarinet:

```bash
clarinet test
```

Check contract syntax:

```bash
clarinet check
```

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Implement your changes
4. Add comprehensive tests
5. Submit a pull request

## 📜 License

This project is open source and available under the MIT License.

## 🎯 Future Enhancements

- Integration with IoT fuel pump sensors
- Mobile app for real-time monitoring
- Advanced analytics dashboard
- Multi-region support
- Environmental impact tracking

---

Built with ❤️ on Stacks blockchain for a transparent fuel economy.

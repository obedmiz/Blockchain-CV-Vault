# 🎓 Blockchain CV Vault

A decentralized platform for storing and verifying academic records and certificates on the Stacks blockchain. Students can securely store their credentials while employers get instant, tamper-proof verification.

## 🚀 Features

- **🔐 Secure Storage**: Academic records stored immutably on-chain
- **⚡ Instant Verification**: Employers verify credentials in real-time
- **🏛️ Institution Control**: Only authorized institutions can issue records
- **📋 Batch Operations**: Add and verify multiple records efficiently
- **🕒 Expiry Management**: Handle time-sensitive certifications
- **🔍 Search & Filter**: Find records by type and validity

## 📋 Contract Functions

### Institution Management
- `add-authorized-institution` - Add verified institutions (owner only)
- `remove-authorized-institution` - Remove institution authorization
- `is-authorized-institution` - Check if institution is authorized

### Record Management
- `add-cv-record` - Store new academic record (institutions only)
- `bulk-add-records` - Add multiple records in one transaction
- `update-record-status` - Update record verification status
- `revoke-record` - Revoke a previously issued record

### Verification & Queries
- `verify-record` - Mark record as verified by employer
- `batch-verify-records` - Verify multiple records at once
- `get-cv-record` - Retrieve specific record details
- `get-student-records` - Get all records for a student
- `get-valid-student-records` - Get only valid (non-expired) records
- `verify-record-hash` - Verify record integrity using hash

## 🛠️ Usage Examples

### For Institutions 📚

```clarity
;; Add a degree record
(contract-call? .blockchain-cv-vault add-cv-record
  'SP1234...STUDENT  ;; student address
  "degree"           ;; record type
  "Bachelor of Computer Science"
  "4-year program completed with honors"
  u1640995200       ;; issue date (timestamp)
  none              ;; no expiry
  "abc123def456..." ;; verification hash
  (some "QmX5F2...") ;; IPFS hash
)
```

### For Employers 🏢

```clarity
;; Verify a student's records
(contract-call? .blockchain-cv-vault get-valid-student-records 'SP1234...STUDENT)

;; Verify specific record
(contract-call? .blockchain-cv-vault verify-record u1)
```

### For Students 👨‍🎓

```clarity
;; View your records
(contract-call? .blockchain-cv-vault get-student-record-summary 'SP1234...YOUR-ADDRESS)
```

## 🏗️ Setup & Deployment

### Prerequisites
- [Clarinet CLI](https://github.com/hirosystems/clarinet) installed
- Stacks wallet for testing

### Installation

1. **Clone the repository**
   ```bash
   git clone https://github.com/your-username/blockchain-cv-vault
   cd blockchain-cv-vault
   ```

2. **Check contract syntax**
   ```bash
   clarinet check
   ```

3. **Run tests**
   ```bash
   clarinet test
   ```

4. **Deploy locally**
   ```bash
   clarinet integrate
   ```

## 📊 Data Structures

### CV Record
```clarity
{
  student: principal,           ;; Student's address
  institution: principal,       ;; Issuing institution
  record-type: string,         ;; "degree", "certificate", "transcript"
  title: string,               ;; Record title
  description: string,         ;; Detailed description
  issue-date: uint,            ;; Issuance timestamp
  expiry-date: optional uint,  ;; Optional expiry
  verification-hash: string,   ;; Integrity hash
  ipfs-hash: optional string,  ;; Optional IPFS document hash
  created-at: uint,            ;; Creation block height
  verified: bool               ;; Verification status
}
```

## 🔒 Security Features

- **Access Control**: Only authorized institutions can issue records
- **Immutability**: Records cannot be deleted, only revoked
- **Hash Verification**: Each record includes integrity hash
- **Ownership Verification**: Students own their records
- **Expiry Handling**: Automatic expiry checking for time-sensitive credentials

## 🎯 Use Cases

1. **🎓 Universities**: Issue degrees and transcripts
2. **📜 Certification Bodies**: Provide professional certifications  
3. **🏢 Employers**: Instant credential verification
4. **👨‍🎓 Students**: Portable, verifiable academic portfolio
5. **🔍 Background Checks**: Streamlined verification process

## 📈 Benefits

- **No Middlemen**: Direct verification between institutions and employers
- **Global Access**: Records available worldwide instantly
- **Cost Effective**: Eliminate verification processing fees
- **Fraud Prevention**: Cryptographic proof prevents forgery
- **Student Ownership**: Students control their academic data

## 🛡️ Error Codes

- `100` - Not authorized to perform action
- `101` - Record not found
- `102` - Invalid input provided
- `103` - Record already exists
- `104` - Institution not authorized

## 📄 License

MIT License - see LICENSE file for details

## 🤝 Contributing

1. Fork the repository
2. Create feature branch (`git checkout -b feature/amazing-feature`)
3. Commit changes (`git commit -m 'Add amazing feature'`)
4. Push to branch (`git push origin feature/amazing-feature`)
5. Open Pull Request

---

**Built with ❤️ on Stacks blockchain**

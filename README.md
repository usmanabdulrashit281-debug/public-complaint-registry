
A blockchain-based system that enables citizens to submit verified complaints directly to government agencies, ensuring transparency, accountability, and immutable record-keeping of public grievances.

## Overview

This smart contract provides a decentralized platform where citizens can lodge complaints about public services, infrastructure issues, or administrative concerns. Each complaint is permanently recorded on the blockchain, assigned a unique identifier, and tracked through various stages of resolution.

## Core Features

### Complaint Submission
Citizens can file detailed complaints with:
- Category classification (infrastructure, services, safety, environment, administration)
- Location information
- Detailed description
- Evidence references (IPFS hash or document ID)
- Severity level (low, medium, high, critical)

### Agency Management
Government agencies can:
- Claim ownership of complaints within their jurisdiction
- Update complaint status throughout the resolution process
- Add resolution notes and action taken
- Close complaints with detailed outcomes

### Public Transparency
Anyone can:
- View any complaint details
- Track complaint resolution progress
- Search complaints by location or category
- Monitor agency response times
- Access historical complaint data

### Status Tracking
Complaints progress through defined stages:
- **Submitted**: Initial complaint lodged by citizen
- **Acknowledged**: Agency has reviewed the complaint
- **Under Investigation**: Active review process
- **Action Taken**: Agency has implemented resolution steps
- **Resolved**: Complaint fully addressed
- **Closed**: Final state with complete documentation

### Verification System
Built-in verification mechanisms:
- Citizen identity verification through wallet signatures
- Agency authentication for authorized personnel only
- Timestamp tracking for all actions
- Immutable audit trail

## Technical Architecture

### Data Structures

**Complaint Record**
- Unique complaint ID (auto-incremented)
- Submitter principal (citizen wallet)
- Category and severity classification
- Location and description
- Evidence hash
- Submission timestamp
- Current status
- Assigned agency (optional)
- Resolution details (when applicable)

**Agency Registry**
- Agency principal (authorized wallet)
- Agency name and type
- Registration status
- Complaint count handled
- Active/inactive status

**Statistics Tracking**
- Total complaints submitted
- Complaints by status
- Complaints by category
- Complaints by location
- Agency performance metrics

## Usage

### For Citizens

1. **Submit a Complaint**
   ```clarity
   (submit-complaint 
     u1                                    ;; category
     "Downtown Main Street"                ;; location
     "Large pothole causing traffic issues" ;; description
     "QmX...hash"                          ;; evidence
     u3)                                   ;; severity
   ```

2. **Check Complaint Status**
   ```clarity
   (get-complaint u1001)  ;; Returns full complaint details
   ```

3. **View Complaints by Location**
   ```clarity
   (get-complaints-by-location "Downtown Main Street")
   ```

### For Government Agencies

1. **Register Agency**
   ```clarity
   (register-agency "Department of Public Works" "Infrastructure")
   ```

2. **Claim Complaint**
   ```clarity
   (claim-complaint u1001)
   ```

3. **Update Status**
   ```clarity
   (update-complaint-status u1001 u2)  ;; Move to "Under Investigation"
   ```

4. **Resolve Complaint**
   ```clarity
   (resolve-complaint u1001 "Pothole repaired on March 15. Road resurfaced.")
   ```

## Benefits

- **Transparency**: All complaints are publicly viewable and immutable
- **Accountability**: Agencies are held responsible for timely responses
- **Efficiency**: Automated tracking reduces administrative overhead
- **Trust**: Blockchain ensures data integrity and prevents tampering
- **Analytics**: Historical data enables pattern recognition and resource allocation
- **Citizen Empowerment**: Direct channel for public grievances without intermediaries

## Security Considerations

- Only contract owner can register agencies
- Only registered agencies can claim and update complaints
- Citizens can only submit complaints, not modify them
- All state changes are logged with timestamps
- No complaint data can be deleted, only status updated

## Future Enhancements

- Multi-agency collaboration on complex complaints
- Citizen feedback and satisfaction ratings
- Automated escalation for overdue complaints
- Integration with off-chain notification systems
- Anonymous complaint submission option
- Voting mechanism for complaint priority

## License

MIT License

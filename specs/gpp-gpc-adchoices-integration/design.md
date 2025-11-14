# Design Document

## Overview

This design document describes the architecture and implementation approach for integrating Global Privacy Platform (GPP), Global Privacy Control (GPC), and DAA AdChoices into the existing Cookie Consent Management Platform to create a Universal Consent Manager (UCM). The system will provide a unified consent management solution that supports multiple privacy frameworks, multi-tenant architecture, and real-time partner synchronization.

The UCM will extend the existing single-page HTML application with new JavaScript modules for GPP string generation, GPC detection, AdChoices integration, and backend API communication. The architecture follows a layered approach with clear separation between the presentation layer (CMP UI), business logic layer (consent processing), and data layer (storage and synchronization).

## Architecture

### High-Level Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                     User Browser / Device                    │
│  ┌────────────────────────────────────────────────────────┐ │
│  │  CMP UI Layer (Enhanced index.html)                    │ │
│  │  - Consent Banner                                      │ │
│  │  - GPP API (__gpp)                                     │ │
│  │  - GPC Detector                                        │ │
│  │  - AdChoices Widget                                    │ │
│  └────────────────────────────────────────────────────────┘ │
└─────────────────────────────────────────────────────────────┘
                            │
                            │ HTTPS/JSON
                            ▼
┌─────────────────────────────────────────────────────────────┐
│                    UCM Backend Services                      │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐     │
│  │ Consent API  │  │ GPP Encoder/ │  │ Partner Sync │     │
│  │   Gateway    │  │   Decoder    │  │    Engine    │     │
│  └──────────────┘  └──────────────┘  └──────────────┘     │
└─────────────────────────────────────────────────────────────┘
                            │
                            ▼
┌─────────────────────────────────────────────────────────────┐
│                      Data Layer                              │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐     │
│  │ Compliance   │  │ Tenant       │  │ Message      │     │
│  │     DB       │  │  Config DB   │  │    Queue     │     │
│  └──────────────┘  └──────────────┘  └──────────────┘     │
└─────────────────────────────────────────────────────────────┘
```


### Component Architecture

The system consists of three primary layers:

1. **Browser Layer**: Enhanced client-side application with GPP API, GPC detection, and AdChoices UI
2. **Backend Services Layer**: RESTful APIs for consent processing, GPP encoding/decoding, and partner synchronization
3. **Data Layer**: Persistent storage for consent records, tenant configurations, and async message queues

### Multi-Tenant Architecture

Each tenant (Comcast, Xfinity, DataSafeguard) has isolated configuration:
- Unique tenant ID and domain mapping
- Custom GPP section configurations
- Brand-specific AdChoices URLs
- Independent GPC enforcement policies
- Isolated consent data storage

## Components and Interfaces

### 1. GPP API Module (__gpp)

**Purpose**: Expose IAB-compliant GPP JavaScript API for partner integrations

**Key Functions**:
```javascript
// Core GPP API interface
window.__gpp = function(command, parameter, callback) {
  // Supported commands: 'ping', 'getGPPData', 'addEventListener', 'removeEventListener'
}
```

**Data Structures**:
```javascript
// GPP Data Object
{
  gppVersion: "1.1",
  gppString: "DBABMA~CPXxRfAPXxRfAAfKABENB-CgAAAAAAAAAAYgAAAAAAAA",
  applicableSections: [2, 6, 7],  // GDPR, CCPA, etc.
  parsedSections: {
    tcfeuv2: { ... },
    uspv1: { ... }
  },
  gpcEnabled: true
}
```

**Interface Methods**:
- `ping()`: Returns API readiness status
- `getGPPData()`: Returns complete consent data object
- `addEventListener(event, callback)`: Registers consent change listener
- `removeEventListener(listenerId)`: Unregisters listener


### 2. GPC Detection Module

**Purpose**: Detect and honor Global Privacy Control signals from browsers

**Detection Methods**:
1. HTTP Header Detection: Check `navigator.globalPrivacyControl` JavaScript API
2. Server-side Header: Parse `Sec-GPC: 1` HTTP header (requires backend support)

**Implementation**:
```javascript
class GPCDetector {
  isGPCEnabled() {
    return navigator.globalPrivacyControl === true;
  }
  
  applyGPCDefaults(consentState) {
    if (this.isGPCEnabled()) {
      consentState.analytics = false;
      consentState.marketing = false;
      consentState.gpcApplied = true;
    }
    return consentState;
  }
}
```

**User Experience Flow**:
1. On page load, check for GPC signal
2. If GPC detected, pre-configure consent to reject non-essential
3. Display notification: "Your browser's privacy preference (GPC) has been honored"
4. Allow user to override via explicit consent interaction

### 3. GPP String Encoder/Decoder

**Purpose**: Convert consent choices to/from IAB GPP string format

**Encoding Process**:
1. Determine applicable sections based on user location (IP geolocation)
2. Map consent choices to section-specific fields
3. Encode each section using IAB specification
4. Concatenate sections with delimiters
5. Generate checksum for integrity validation

**Section Mapping**:
```javascript
const sectionMap = {
  2: 'tcfeuv2',      // GDPR (EU)
  6: 'uspv1',        // CCPA (California)
  7: 'usnat',        // US National
  8: 'usca',         // US California
  9: 'usva',         // US Virginia
  10: 'usco',        // US Colorado
  11: 'usut'         // US Utah
};
```

**Example GPP String**:
```
DBABMA~CPXxRfAPXxRfAAfKABENB-CgAAAAAAAAAAYgAAAAAAAA~1YNN
│      │                                              │
│      └─ GDPR TCF v2 section                        └─ CCPA section
└─ Header with version and applicable sections
```


### 4. AdChoices Integration Module

**Purpose**: Implement DAA self-regulatory opt-out mechanism

**Components**:
- AdChoices icon widget (displayed on pages with targeted ads)
- Opt-out status synchronization
- DAA API integration for vendor list

**UI Elements**:
```html
<div class="adchoices-widget">
  <a href="https://optout.aboutads.info/?c=2&lang=EN" target="_blank">
    <img src="adchoices-icon.svg" alt="AdChoices" />
    <span>Ad Choices</span>
  </a>
  <div class="adchoices-status">
    Status: <span id="adchoices-status">Active</span>
  </div>
</div>
```

**Opt-Out Flow**:
1. User clicks AdChoices icon
2. Redirect to DAA opt-out page with pre-populated preferences
3. DAA page sets opt-out cookies
4. User returns to site
5. UCM detects opt-out cookies and updates consent state
6. Marketing consent set to false, GPP string updated
7. Partner sync triggered to propagate opt-out

**DAA Integration**:
```javascript
class AdChoicesManager {
  checkOptOutStatus() {
    // Check for DAA opt-out cookies
    return document.cookie.includes('OPT_OUT_MULTI=');
  }
  
  syncOptOutToConsent(consentState) {
    if (this.checkOptOutStatus()) {
      consentState.marketing = false;
      consentState.adChoicesOptOut = true;
    }
    return consentState;
  }
}
```

### 5. Consent API Gateway

**Purpose**: Backend REST API for consent submission and retrieval

**Endpoints**:

```
POST /api/v1/consent/submit
Request Body:
{
  "tenantId": "comcast",
  "userId": "uuid-12345",
  "gppString": "DBABMA~...",
  "gpcEnabled": true,
  "adChoicesOptOut": false,
  "timestamp": "2025-11-11T10:30:00Z",
  "userAgent": "Mozilla/5.0...",
  "ipAddress": "192.168.1.1"
}

Response:
{
  "consentId": "consent-uuid-67890",
  "status": "accepted",
  "syncStatus": "queued"
}
```

```
GET /api/v1/consent/{userId}
Response:
{
  "consentId": "consent-uuid-67890",
  "gppString": "DBABMA~...",
  "gpcEnabled": true,
  "adChoicesOptOut": false,
  "lastUpdated": "2025-11-11T10:30:00Z",
  "applicableSections": [2, 6, 7]
}
```

```
POST /api/v1/gpp/decode
Request Body:
{
  "gppString": "DBABMA~CPXxRfAPXxRfAAfKABENB-CgAAAAAAAAAAYgAAAAAAAA"
}

Response:
{
  "version": "1.1",
  "sections": {
    "tcfeuv2": {
      "purposeConsents": [1, 2, 3],
      "vendorConsents": [1, 5, 10]
    },
    "uspv1": {
      "notice": 1,
      "optOutSale": 0
    }
  }
}
```


### 6. Partner Synchronization Engine

**Purpose**: Distribute consent updates to external partners (IAB, AdTech, Analytics, DAA)

**Architecture**:
- Async message queue (e.g., RabbitMQ, AWS SQS)
- Worker pool for parallel processing
- Retry logic with exponential backoff
- Dead-letter queue for failed syncs

**Sync Flow**:
```
Consent Submitted → Queue Message → Worker Picks Up → Call Partner API → Log Result
                                         ↓ (on failure)
                                    Retry Queue (3 attempts)
                                         ↓ (after 3 failures)
                                    Dead Letter Queue
```

**Partner Configurations**:
```javascript
const partnerConfigs = {
  iab: {
    endpoint: 'https://iab-partner.com/api/consent',
    method: 'POST',
    format: 'gpp',
    retries: 3
  },
  googleAnalytics: {
    endpoint: 'https://analytics.google.com/consent',
    method: 'POST',
    format: 'custom',
    retries: 3
  },
  daa: {
    endpoint: 'https://daa-api.aboutads.info/optout',
    method: 'POST',
    format: 'adchoices',
    retries: 3
  }
};
```

**Message Format**:
```javascript
{
  "messageId": "msg-uuid-123",
  "tenantId": "comcast",
  "userId": "user-uuid-456",
  "consentId": "consent-uuid-789",
  "gppString": "DBABMA~...",
  "gpcEnabled": true,
  "adChoicesOptOut": false,
  "timestamp": "2025-11-11T10:30:00Z",
  "partners": ["iab", "googleAnalytics", "daa"]
}
```

### 7. Tenant Configuration Service

**Purpose**: Manage multi-tenant settings and policies

**Configuration Schema**:
```javascript
{
  "tenantId": "comcast",
  "domains": ["comcast.com", "*.comcast.com"],
  "gppConfig": {
    "defaultSections": [2, 6, 7],
    "regionMapping": {
      "EU": [2],
      "US-CA": [6, 8],
      "US-VA": [7, 9]
    }
  },
  "gpcPolicy": {
    "enabled": true,
    "enforcement": "strict",  // or "permissive"
    "showNotification": true
  },
  "adChoicesConfig": {
    "enabled": true,
    "optOutUrl": "https://optout.aboutads.info/?c=2&lang=EN",
    "iconPosition": "bottom-right"
  },
  "partnerSync": {
    "enabled": ["iab", "googleAnalytics", "daa"],
    "syncDelay": 0  // milliseconds
  }
}
```


## Data Models

### Consent Record

```javascript
{
  "consentId": "uuid",
  "tenantId": "string",
  "userId": "uuid",
  "gppString": "string",
  "gppVersion": "string",
  "applicableSections": [number],
  "decodedSections": {
    "tcfeuv2": { /* decoded data */ },
    "uspv1": { /* decoded data */ }
  },
  "gpcEnabled": boolean,
  "gpcApplied": boolean,
  "adChoicesOptOut": boolean,
  "consentChoices": {
    "necessary": boolean,
    "analytics": boolean,
    "marketing": boolean,
    "preferences": boolean
  },
  "metadata": {
    "userAgent": "string",
    "ipAddress": "string",
    "country": "string",
    "region": "string",
    "timestamp": "ISO8601",
    "source": "banner|api|gpc"
  },
  "syncStatus": {
    "iab": { "status": "success", "timestamp": "ISO8601" },
    "googleAnalytics": { "status": "pending", "timestamp": null },
    "daa": { "status": "failed", "retries": 2, "timestamp": "ISO8601" }
  },
  "createdAt": "ISO8601",
  "updatedAt": "ISO8601",
  "expiresAt": "ISO8601"
}
```

### Tenant Configuration

```javascript
{
  "tenantId": "string",
  "tenantName": "string",
  "domains": ["string"],
  "gppConfig": { /* see above */ },
  "gpcPolicy": { /* see above */ },
  "adChoicesConfig": { /* see above */ },
  "partnerSync": { /* see above */ },
  "branding": {
    "primaryColor": "#0066cc",
    "logo": "url",
    "privacyPolicyUrl": "url"
  },
  "createdAt": "ISO8601",
  "updatedAt": "ISO8601"
}
```

### Sync Message

```javascript
{
  "messageId": "uuid",
  "consentId": "uuid",
  "tenantId": "string",
  "userId": "uuid",
  "partnerId": "string",
  "payload": { /* partner-specific data */ },
  "status": "pending|processing|success|failed",
  "retries": number,
  "lastAttempt": "ISO8601",
  "error": "string|null",
  "createdAt": "ISO8601"
}
```

## Error Handling

### Client-Side Error Handling

**GPP API Errors**:
- Invalid command: Return error object with code and message
- API not ready: Queue commands until initialization complete
- Callback errors: Catch and log, don't break API

**GPC Detection Errors**:
- Browser doesn't support GPC: Gracefully degrade, continue without GPC
- Conflicting signals: Prioritize explicit user choice over GPC

**AdChoices Errors**:
- DAA service unavailable: Show fallback message, allow manual opt-out
- Cookie detection fails: Assume no opt-out, log warning

### Backend Error Handling

**API Errors**:
```javascript
{
  "error": {
    "code": "INVALID_GPP_STRING",
    "message": "GPP string format is invalid",
    "details": "Expected format: DBABMA~...",
    "timestamp": "ISO8601"
  }
}
```

**Error Codes**:
- `INVALID_GPP_STRING`: Malformed GPP string
- `TENANT_NOT_FOUND`: Unknown tenant ID
- `USER_NOT_FOUND`: Unknown user ID
- `SYNC_FAILED`: Partner synchronization failed
- `RATE_LIMIT_EXCEEDED`: Too many requests
- `INTERNAL_ERROR`: Unexpected server error

**Retry Strategy**:
- Exponential backoff: 1s, 2s, 4s
- Max retries: 3
- Dead-letter queue after max retries
- Manual intervention for DLQ items


## Testing Strategy

### Unit Testing

**Client-Side Tests**:
- GPP API command handling (ping, getGPPData, addEventListener)
- GPC detection logic with mocked navigator.globalPrivacyControl
- GPP string encoding/decoding functions
- AdChoices opt-out detection
- Consent state management

**Backend Tests**:
- API endpoint request/response validation
- GPP encoder/decoder with various section combinations
- Tenant configuration loading and validation
- Partner sync message formatting
- Error handling and validation logic

**Test Framework**: Jest for JavaScript, Mocha/Chai for Node.js backend

### Integration Testing

**End-to-End Flows**:
1. User accepts all cookies → GPP string generated → API called → Partners synced
2. GPC enabled → Consent pre-configured → GPP reflects opt-out → Partners notified
3. AdChoices opt-out → Consent updated → GPP regenerated → DAA synced
4. Multi-tenant: Different domains → Correct tenant config applied → Isolated data

**Test Scenarios**:
- Cross-domain consent sharing with GPP
- GPC override by explicit user choice
- AdChoices opt-out propagation
- Partner sync retry on failure
- Concurrent consent updates

**Tools**: Cypress for browser automation, Postman for API testing

### Performance Testing

**Load Testing**:
- Simulate 10,000 concurrent consent submissions
- Measure API response time (target: <200ms)
- Monitor queue depth and worker throughput
- Test partner sync scalability

**Stress Testing**:
- Push system beyond normal capacity
- Identify breaking points
- Validate backpressure mechanisms
- Test recovery after overload

**Tools**: Apache JMeter, k6

### Compliance Testing

**GPP Specification Compliance**:
- Validate GPP strings against IAB test vectors
- Verify section encoding matches specification
- Test all supported jurisdiction sections
- Validate API behavior against IAB CMP API spec

**GPC Compliance**:
- Verify GPC signal detection
- Test automatic opt-out application
- Validate user override capability

**AdChoices Compliance**:
- Verify DAA icon display requirements
- Test opt-out URL functionality
- Validate vendor list synchronization

**Audit Testing**:
- Verify all consent records are logged
- Test data retention policies
- Validate audit report generation
- Test GDPR/CCPA data export


## Implementation Phases

### Phase 1: Core GPP Integration (Foundation)
- Implement GPP string encoder/decoder
- Create __gpp() API with basic commands (ping, getGPPData)
- Add GPP string generation to consent flow
- Store GPP strings in localStorage
- Update consent banner to display GPP status

**Deliverables**: Working GPP API, encoded consent strings

### Phase 2: GPC Detection and Enforcement
- Implement GPC detector using navigator.globalPrivacyControl
- Add GPC notification UI
- Pre-configure consent based on GPC signal
- Update GPP string to reflect GPC choices
- Add GPC flag to consent records

**Deliverables**: Functional GPC detection, automatic opt-out

### Phase 3: AdChoices Integration
- Add AdChoices icon widget to UI
- Implement DAA opt-out cookie detection
- Create AdChoices status synchronization
- Update consent state based on opt-out
- Add AdChoices flag to GPP string

**Deliverables**: Working AdChoices widget, opt-out detection

### Phase 4: Backend API Development
- Create consent submission API endpoint
- Implement GPP decode API endpoint
- Build tenant configuration service
- Add consent retrieval API
- Implement validation and error handling

**Deliverables**: RESTful API for consent management

### Phase 5: Partner Synchronization
- Set up message queue infrastructure
- Implement sync worker pool
- Create partner-specific adapters (IAB, AdTech, DAA)
- Add retry logic and dead-letter queue
- Build sync status tracking

**Deliverables**: Async partner sync system

### Phase 6: Multi-Tenant Support
- Implement tenant configuration loading
- Add domain-to-tenant mapping
- Create tenant-specific GPP section logic
- Isolate consent data by tenant
- Add tenant branding support

**Deliverables**: Multi-tenant architecture

### Phase 7: Analytics and Reporting
- Create analytics API endpoints
- Build consent metrics aggregation
- Implement audit report generation
- Add dashboard for consent trends
- Create compliance export functionality

**Deliverables**: Analytics dashboard, audit reports

### Phase 8: Testing and Optimization
- Comprehensive unit test coverage
- End-to-end integration tests
- Performance and load testing
- Security audit and penetration testing
- Compliance validation

**Deliverables**: Production-ready system

## Security Considerations

### Data Protection
- Encrypt consent data at rest (AES-256)
- Use HTTPS/TLS for all API communication
- Implement JWT authentication for API access
- Hash user identifiers before storage
- Apply data retention policies (3 years)

### Privacy by Design
- Minimize data collection (only necessary fields)
- Anonymize IP addresses (last octet masked)
- Provide user data export capability
- Implement right-to-be-forgotten
- Audit all data access

### API Security
- Rate limiting (100 requests/minute per IP)
- Input validation and sanitization
- CORS policy enforcement
- API key rotation
- Request signing for partner APIs

### Compliance
- GDPR Article 30 record-keeping
- CCPA consumer rights support
- SOC 2 Type II controls
- Regular security audits
- Incident response plan

## Monitoring and Observability

### Metrics
- Consent submission rate
- GPP API call volume
- GPC detection rate
- AdChoices opt-out rate
- Partner sync success/failure rate
- API response times
- Queue depth and processing lag

### Logging
- All consent submissions (with PII redaction)
- API requests and responses
- Partner sync attempts and results
- Error events with stack traces
- GPC signal detections
- AdChoices opt-out events

### Alerting
- API error rate > 5%
- Partner sync failure rate > 10%
- Queue depth > 10,000 messages
- API response time > 500ms
- Dead-letter queue items > 100
- Database connection failures

### Dashboards
- Real-time consent metrics
- Partner sync health
- System performance metrics
- Error rate trends
- Compliance audit trail

## Deployment Strategy

### Infrastructure
- Cloud-native deployment (AWS/Azure/GCP)
- Containerized services (Docker/Kubernetes)
- Auto-scaling based on load
- Multi-region for redundancy
- CDN for static assets

### CI/CD Pipeline
- Automated testing on commit
- Staging environment deployment
- Production deployment with blue-green strategy
- Automated rollback on errors
- Feature flags for gradual rollout

### Rollout Plan
1. Deploy to staging environment
2. Run full test suite
3. Deploy to 5% of production traffic
4. Monitor metrics for 24 hours
5. Gradually increase to 100%
6. Monitor for 7 days post-deployment

## Dependencies

### External Libraries
- `@iabtcf/core`: IAB TCF string encoding/decoding
- `@iabtcf/cmpapi`: IAB CMP API implementation
- `gpp-string-encoder`: GPP string generation
- `axios`: HTTP client for API calls
- `uuid`: Unique identifier generation

### Browser APIs
- `navigator.globalPrivacyControl`: GPC detection
- `localStorage`: Client-side consent storage
- `document.cookie`: Cookie management
- `window.postMessage`: Cross-domain communication

### Backend Services
- Message Queue: RabbitMQ or AWS SQS
- Database: PostgreSQL for consent records
- Cache: Redis for tenant configs
- Object Storage: S3 for audit logs

## Migration Strategy

### Existing Consent Data
- Export current consent records
- Map to new GPP format
- Backfill GPP strings for existing users
- Maintain backward compatibility
- Gradual migration over 30 days

### API Versioning
- Version 1: Current implementation
- Version 2: GPP/GPC/AdChoices support
- Support both versions for 6 months
- Deprecation notices for v1
- Force migration after 6 months

## Success Metrics

### Technical Metrics
- 99.9% API uptime
- <200ms average API response time
- <5 seconds partner sync latency
- 100% GPP specification compliance
- Zero data breaches

### Business Metrics
- 95% consent collection rate
- 80% user acceptance rate
- 50% reduction in compliance violations
- 30% increase in partner satisfaction
- 100% audit pass rate

### User Experience Metrics
- <3 seconds banner load time
- <2 clicks to complete consent
- 90% user comprehension score
- <1% support tickets related to consent
- 85% user trust score

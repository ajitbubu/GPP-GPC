# UCM Flow Diagrams - SVG Format

This directory contains all the Universal Consent Manager (UCM) flow diagrams in SVG format.

## Available Diagrams

### 1. User Consent Flow - Complete Journey
**File:** [01-user-consent-flow.svg](./01-user-consent-flow.svg)

Complete end-to-end user journey from page load to consent submission:
- Existing consent validation
- GPC signal detection
- Location-based section determination (EU, California, Virginia, etc.)
- GPP string generation and encoding
- API submission with retry logic
- Partner synchronization trigger

### 2. GPC Detection & Enforcement Flow
**File:** [02-gpc-detection-flow.svg](./02-gpc-detection-flow.svg)

Global Privacy Control (GPC) detection and enforcement workflow:
- Browser GPC signal detection via `navigator.globalPrivacyControl`
- Tenant policy enforcement (Strict vs Permissive)
- User notification display
- Override capabilities for permissive policy
- GPP string generation with GPC flags

### 3. AdChoices Integration Flow
**File:** [03-adchoices-integration-flow.svg](./03-adchoices-integration-flow.svg)

DAA AdChoices widget and opt-out workflow:
- Widget rendering and configuration
- DAA opt-out cookie monitoring (OPT_OUT_MULTI)
- User interaction with DAA website
- Consent state updates on opt-out
- Partner synchronization for opt-out status

### 4. Partner Synchronization Flow
**File:** [04-partner-sync-flow.svg](./04-partner-sync-flow.svg)

Async partner synchronization system:
- Message queue processing
- Multi-partner iteration (IAB, AdTech, DAA)
- Partner-specific payload formatting
- Retry logic with exponential backoff (1s, 2s, 4s)
- Dead letter queue for failed syncs
- Operations alerting

### 5. GPP String Generation Flow
**File:** [05-gpp-generation-flow.svg](./05-gpp-generation-flow.svg)

IAB GPP string encoding process:
- Location-based section determination
- Section mapping (GDPR TCF v2, CCPA, US state laws)
- Field mapping for each section
- GPC flag integration
- Base64 encoding
- Checksum generation and validation

### 6. Error Handling & Retry Flow
**File:** [06-error-handling-flow.svg](./06-error-handling-flow.svg)

Comprehensive error handling and retry logic:
- Request validation (400 errors)
- Authentication & authorization (401, 403, 404)
- Rate limiting (429)
- Database errors with retry (503)
- Queue publishing errors
- Client retry guidance

### 7. Multi-Tenant Request Routing Flow
**File:** [07-multi-tenant-routing-flow.svg](./07-multi-tenant-routing-flow.svg)

Multi-tenant architecture and request routing:
- Domain-to-tenant resolution
- Redis cache optimization
- Wildcard pattern matching (*.domain.com)
- Tenant configuration loading
- Data isolation enforcement
- Tenant-specific processing

### 8. Consent Lifecycle Management Flow
**File:** [08-consent-lifecycle-flow.svg](./08-consent-lifecycle-flow.svg)

Complete consent lifecycle from creation to deletion:
- Consent creation and storage
- Expiry management (13-month default)
- User-initiated updates and versioning
- Re-consent workflows
- User deletion requests (GDPR right to be forgotten)
- Archival and retention period
- Hard deletion and audit logging

## File Information

- **Total Files:** 8 SVG diagrams
- **Total Size:** ~1.3 MB
- **Format:** SVG (Scalable Vector Graphics)
- **Generated:** 2025-11-11
- **Source:** flow-diagrams.md (Mermaid format)

## Usage

### Viewing in Browser
Simply open any SVG file in a web browser (Chrome, Firefox, Safari, Edge).

### Embedding in Documentation
```html
<img src="./diagrams/01-user-consent-flow.svg" alt="User Consent Flow" />
```

### Markdown
```markdown
![User Consent Flow](./diagrams/01-user-consent-flow.svg)
```

### Importing into Presentation Tools
SVG files can be directly imported into:
- PowerPoint / Keynote
- Google Slides
- Figma / Adobe XD
- Draw.io / Lucidchart

## Regenerating SVGs

To regenerate the SVG files from the source Mermaid diagrams:

```bash
cd /Users/ajitsahu/Project/UCM/comcast/Code-calude/.kiro/specs/gpp-gpc-adchoices-integration
./extract_and_convert.sh
```

## Notes

- SVGs are scalable without loss of quality
- All diagrams use consistent color coding:
  - Green: Start/End points
  - Blue: Process steps
  - Orange: Decision points
  - Purple: Data storage
  - Red: Errors
  - Cyan: External systems

## Related Files

- [flow-diagrams.md](../flow-diagrams.md) - Source Mermaid diagrams
- [architecture-diagram.md](../architecture-diagram.md) - Overall architecture diagrams
- [design.md](../design.md) - Complete design document

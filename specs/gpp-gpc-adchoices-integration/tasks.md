# Implementation Plan

- [x] 1. Set up GPP core infrastructure and data structures
  - Create GPP data model interfaces and types for consent objects, GPP strings, and section mappings
  - Implement base64url encoding/decoding utilities for GPP string manipulation
  - Create tenant configuration data structure with GPP, GPC, and AdChoices settings
  - _Requirements: 1.1, 1.5, 4.1, 4.2_
  - _Status: Complete - All data models, Base64URL utilities, and tenant configuration system implemented and tested_

- [x] 2. Implement GPP string encoder and decoder
  - [x] 2.1 Create GPP header encoder with version and section list
    - Write function to encode GPP version (1.1) and applicable sections array
    - Implement section delimiter handling (~)
    - _Requirements: 1.1, 1.5_

  - [x] 2.2 Implement GDPR TCF v2 section encoder (section 2)
    - Encode purpose consents, vendor consents, and legitimate interests using bit fields
    - Handle special features and publisher restrictions
    - Use Base64URL encoding for binary data
    - _Requirements: 1.1, 1.5_

  - [x] 2.3 Implement CCPA/US Privacy section encoder (section 6)
    - Encode notice, opt-out sale, and LSPA fields as bit string
    - Handle US state-specific variations (sections 7-12)
    - _Requirements: 1.1, 1.5_

  - [x] 2.4 Create GPP string concatenation logic
    - Combine header and encoded sections with tilde delimiters
    - Generate complete GPP string (e.g., "DBABMA~CPXxRfA...~1YNN")
    - Integrate with GPPData class to populate gppString property
    - _Requirements: 1.1, 9.3_

  - [x] 2.5 Implement GPP string decoder
    - Parse GPP header to extract version and section IDs
    - Decode section-specific data using Base64URL
    - Populate decodedSections in ConsentRecord
    - Validate string format and structure
    - _Requirements: 9.1, 9.2, 2.3_

- [x] 3. Build GPP JavaScript API (__gpp)
  - [x] 3.1 Create core API structure and command router
    - Implement window.__gpp function with command dispatcher
    - Add command queue for pre-initialization calls
    - Handle invalid commands with error responses
    - _Requirements: 1.4, 5.1, 5.4_

  - [x] 3.2 Implement 'ping' command
    - Return API readiness status, GPP version, and cmpStatus
    - Include applicableSections array in response
    - _Requirements: 5.4_

  - [x] 3.3 Implement 'getGPPData' command
    - Return complete GPP data object with gppString and parsedSections
    - Include gpcEnabled flag in response
    - Support optional section ID parameter
    - _Requirements: 5.2_

  - [x] 3.4 Implement event listener system
    - Create addEventListener and removeEventListener commands
    - Trigger callbacks on consent state changes
    - Manage listener registry with unique IDs
    - Return listenerId for removal
    - _Requirements: 5.3_

  - [x] 3.5 Integrate __gpp API with consent banner
    - Call __gpp event listeners when consent is updated
    - Update GPPData when user accepts/rejects cookies
    - Expose API on page load
    - _Requirements: 1.4, 5.1_


- [x] 4. Implement GPC detection and enforcement
  - [x] 4.1 Create GPC detector module
    - Check navigator.globalPrivacyControl API on page load
    - Return boolean indicating GPC status
    - Handle browsers that don't support GPC
    - _Requirements: 6.1_

  - [x] 4.2 Implement GPC consent pre-configuration
    - Apply GPC defaults (set analytics and marketing to false)
    - Set gpcEnabled and gpcApplied flags in consentState
    - Update GPPData to reflect GPC choices
    - _Requirements: 6.2, 6.4_

  - [x] 4.3 Add GPC notification UI
    - Create notification banner element for GPC detection
    - Display tenant-specific notification message
    - Show notification when GPC is detected on page load
    - Add dismiss functionality
    - _Requirements: 6.3_

  - [x] 4.4 Implement GPC override mechanism
    - Allow users to explicitly accept cookies despite GPC
    - Update gpcApplied flag when override occurs
    - Regenerate GPP string with new consent choices
    - Log override event in consent metadata
    - _Requirements: 6.5_

  - [x] 4.5 Integrate GPC with consent banner
    - Check GPC status before showing banner
    - Pre-select reject options if GPC is enabled
    - Update banner UI to indicate GPC is active
    - _Requirements: 6.2, 6.3_

- [x] 5. Build AdChoices integration
  - [x] 5.1 Create AdChoices widget component
    - Design and implement AdChoices icon (SVG or image)
    - Create widget HTML with link to DAA opt-out page
    - Position widget based on tenant configuration (bottom-right, etc.)
    - Make widget responsive for mobile devices
    - _Requirements: 10.1_

  - [x] 5.2 Implement DAA opt-out cookie detection
    - Check for OPT_OUT_MULTI cookie on page load
    - Parse opt-out vendor list from cookie value
    - Store detection result in consentState.adChoicesOptOut
    - _Requirements: 10.3_

  - [x] 5.3 Create AdChoices opt-out synchronization
    - Detect opt-out status on page load
    - Update consentState.marketing to false when opt-out detected
    - Regenerate GPP string with marketing disabled
    - Trigger __gpp event listeners on sync
    - _Requirements: 1.3, 10.3, 10.4_

  - [x] 5.4 Build AdChoices status display
    - Show current opt-out status in UI
    - Display list of opted-out vendor categories
    - Add "Manage AdChoices" button linking to DAA
    - _Requirements: 10.5_

  - [x] 5.5 Implement AdChoices redirect with preferences
    - Generate DAA opt-out URL with current consent state
    - Pass vendor preferences as URL parameters
    - Open in new tab/window
    - _Requirements: 10.2_

- [x] 6. Enhance consent banner with GPP/GPC/AdChoices
  - [x] 6.1 Update consent acceptance handlers
    - Generate GPP string when user accepts/rejects cookies
    - Apply GPC logic before finalizing consent
    - Check AdChoices opt-out status before saving
    - Trigger __gpp event listeners on consent change
    - Update localStorage with GPP data
    - _Requirements: 1.1, 6.2, 1.3_

  - [x] 6.2 Modify consent banner UI
    - Add GPP status indicator showing current GPP string
    - Display GPC notification badge when GPC is active
    - Show AdChoices icon on banner
    - Add "View GPP Details" link
    - _Requirements: 6.3, 10.1_

  - [x] 6.3 Update localStorage schema
    - Store gppString in consent record
    - Save gpcEnabled, gpcApplied flags
    - Store adChoicesOptOut status
    - Include applicableSections array
    - _Requirements: 1.1, 6.2, 1.3_


- [x] 7. Add new UI tab for GPP/GPC/AdChoices management
  - [x] 7.1 Create "Privacy Frameworks" tab in navigation
    - Add new tab button to existing nav-tabs
    - Create tab-content container with demo-area
    - _Requirements: 1.1, 6.1, 1.3_

  - [x] 7.2 Build GPP status display section
    - Show current GPP string (truncated with expand option)
    - Display applicable sections with human-readable labels
    - Show decoded consent purposes from parsedSections
    - Add "Copy GPP String" button
    - Add "Regenerate GPP String" button for testing
    - _Requirements: 1.4, 5.2_

  - [x] 7.3 Create GPC status and control section
    - Display GPC detection status (enabled/disabled)
    - Show GPC notification if active
    - Add toggle to override GPC (with warning message)
    - Display GPC impact on consent choices
    - Show gpcApplied flag status
    - _Requirements: 6.1, 6.3, 6.5_

  - [x] 7.4 Build AdChoices management section
    - Display current AdChoices opt-out status
    - Show list of opted-out vendor categories
    - Add "Manage AdChoices" button linking to DAA
    - Display AdChoices icon with transparency info
    - Show sync status with DAA
    - _Requirements: 10.1, 10.5_

  - [x] 7.5 Add unified consent summary
    - Show combined view of GPP + GPC + AdChoices status
    - Display effective consent state (what's actually allowed)
    - Highlight conflicts or overrides between frameworks
    - Show tenant-specific settings
    - _Requirements: 7.1_

- [x] 8. Integrate GPP/GPC/AdChoices with existing features
  - [x] 8.1 Update cross-domain consent sharing (IDP-8969)
    - Include GPP string in postMessage cross-domain sync
    - Propagate gpcEnabled and gpcApplied flags across domains
    - Sync adChoicesOptOut status across domains
    - Update switchDomain() function
    - _Requirements: 1.1, 6.2, 1.3_

  - [x] 8.2 Enhance SPA consent handling (IDP-8972)
    - Revalidate GPP string on route changes in navigateTo()
    - Check for GPC changes during navigation
    - Monitor AdChoices status on SPA transitions
    - Update revalidateConsent() function
    - _Requirements: 1.1, 6.1, 1.3_

  - [x] 8.3 Update subdomain cookie behavior (IDP-8970)
    - Apply GPP consent to subdomain cookies
    - Inherit GPC settings from parent domain
    - Sync AdChoices across subdomains
    - Update switchSubdomain() and validateSubdomainConsent()
    - _Requirements: 1.1, 6.2, 1.3_

  - [x] 8.4 Enhance iframe/embed control (IDP-8973)
    - Check GPP consent before loading iframes
    - Honor GPC for embedded content
    - Apply AdChoices opt-out to third-party embeds
    - Update loadYouTubeEmbed() and loadMapsEmbed()
    - _Requirements: 1.4, 6.2, 1.3_

  - [x] 8.5 Update path-based policies (IDP-8971)
    - Apply GPP section restrictions by path
    - Enforce stricter GPC on sensitive paths (/checkout, /admin)
    - Block AdChoices tracking on restricted paths
    - Update navigateToPath() function
    - _Requirements: 1.1, 6.2, 1.3_

  - [x] 8.6 Enhance lazy-load control (IDP-8974)
    - Validate GPP consent for dynamically loaded scripts
    - Block scripts if GPC is enabled
    - Prevent AdChoices pixels on opt-out
    - Update loadAnalyticsScript() and loadMarketingWidget()
    - _Requirements: 1.4, 6.2, 1.3_

- [x] 9. Create comprehensive test suite
  - [x] 9.1 Write unit tests for GPP encoder/decoder
    - Test encoding with various consent combinations
    - Test decoding with valid and invalid strings
    - Test section-specific encoding (GDPR, CCPA)
    - _Requirements: 9.1, 9.2, 9.3_

  - [ ]* 9.2 Write unit tests for GPC detection
    - Mock navigator.globalPrivacyControl
    - Test GPC application to consent state
    - Test GPC override logic
    - _Requirements: 6.1, 6.2, 6.5_

  - [ ]* 9.3 Write unit tests for AdChoices integration
    - Test DAA cookie detection
    - Test opt-out synchronization
    - Test AdChoices URL generation
    - _Requirements: 1.3, 10.2, 10.3_

  - [ ]* 9.4 Write integration tests for __gpp API
    - Test all API commands (ping, getGPPData, addEventListener)
    - Test event listener triggering
    - Test API error handling
    - _Requirements: 5.1, 5.2, 5.3, 5.4_

  - [ ]* 9.5 Write end-to-end tests
    - Test complete consent flow with GPP generation
    - Test GPC detection and enforcement
    - Test AdChoices opt-out propagation
    - Test multi-tenant configuration
    - _Requirements: 1.1, 6.2, 1.3, 4.5_

- [ ] 10. Add documentation and developer tools
  - [ ] 10.1 Build GPP string debugging tool in UI
    - Create input field to paste GPP strings
    - Show section-by-section breakdown
    - Validate GPP string format
    - Display decoded purposes and vendors
    - _Requirements: 9.1_

  - [ ] 10.2 Create developer documentation
    - Document __gpp() API usage with examples
    - Provide code samples for common scenarios
    - Document tenant configuration options
    - Add integration guide for partners
    - _Requirements: 5.1, 5.2, 4.1_

  - [ ] 10.3 Add inline code comments and JSDoc
    - Document all public functions and classes
    - Add usage examples in comments
    - Document data structures and interfaces
    - _Requirements: All_

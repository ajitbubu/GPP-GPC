# Universal Consent Manager (UCM) - Flow Diagrams

## 1. User Consent Flow - Complete Journey

```mermaid
flowchart TD
    Start([User Visits Website]) --> LoadPage[Load CMP Script]
    LoadPage --> CheckExisting{Existing<br/>Consent?}

    CheckExisting -->|Yes| LoadConsent[Load from localStorage]
    CheckExisting -->|No| DetectGPC{GPC Signal<br/>Present?}

    LoadConsent --> ValidateConsent{Valid &<br/>Not Expired?}
    ValidateConsent -->|Yes| ApplyConsent[Apply Stored Consent]
    ValidateConsent -->|No| DetectGPC

    DetectGPC -->|Yes| GPC_Flow[Go to GPC Detection Flow]
    DetectGPC -->|No| ShowBanner[Show Consent Banner]

    GPC_Flow --> PreConfig[Pre-configure Opt-out Settings]
    PreConfig --> ShowBanner

    ShowBanner --> UserInteraction{User Action}

    UserInteraction -->|Accept All| AcceptAll[Set All Categories: true<br/>necessary=true<br/>analytics=true<br/>marketing=true<br/>preferences=true]

    UserInteraction -->|Reject All| RejectAll[Set Only Necessary: true<br/>analytics=false<br/>marketing=false<br/>preferences=false]

    UserInteraction -->|Customize| ShowPreferences[Show Preference Center]
    ShowPreferences --> CustomSelect[User Selects Categories]
    CustomSelect --> SaveCustom[Save Custom Preferences]

    AcceptAll --> DetermineLocation[Determine User Location<br/>via GeoIP]
    RejectAll --> DetermineLocation
    SaveCustom --> DetermineLocation

    DetermineLocation --> Location{Location}

    Location -->|EU| SetSections_EU[Applicable Sections: 2<br/>GDPR TCF v2]
    Location -->|California| SetSections_CA[Applicable Sections: 6, 8<br/>CCPA + US-CA]
    Location -->|Virginia| SetSections_VA[Applicable Sections: 7, 9<br/>US National + US-VA]
    Location -->|Other US| SetSections_US[Applicable Sections: 7<br/>US National]
    Location -->|Other| SetSections_Default[Applicable Sections: 2, 7<br/>Default]

    SetSections_EU --> BuildGPP[Build GPP String]
    SetSections_CA --> BuildGPP
    SetSections_VA --> BuildGPP
    SetSections_US --> BuildGPP
    SetSections_Default --> BuildGPP

    BuildGPP --> EncodeGPP[Encode GPP String<br/>using IAB library]
    EncodeGPP --> ValidateGPP{GPP Valid?}

    ValidateGPP -->|No| LogError[Log Error]
    ValidateGPP -->|Yes| StoreLocal[Store in localStorage]

    LogError --> UseDefault[Use Default Consent]
    UseDefault --> StoreLocal

    StoreLocal --> PreparePayload[Prepare API Payload<br/>+ GPP String<br/>+ GPC Status<br/>+ User Metadata]

    PreparePayload --> SubmitAPI[POST /api/v1/consent/submit]
    SubmitAPI --> APIResponse{API Response}

    APIResponse -->|200 OK| GetConsentID[Receive Consent ID]
    APIResponse -->|4xx/5xx| RetryLogic{Retry Count<br/>< 3?}

    RetryLogic -->|Yes| Wait[Wait 1s, 2s, 4s]
    RetryLogic -->|No| ShowError[Show Error Message<br/>Store Locally Only]
    Wait --> SubmitAPI

    GetConsentID --> TriggerEvents[Trigger GPP Events<br/>__gpp addEventListener]
    ShowError --> TriggerEvents

    TriggerEvents --> UpdateUI[Update UI:<br/>Hide Banner<br/>Show Confirmation]

    UpdateUI --> ApplyConsent
    ApplyConsent --> LoadContent[Load Page Content<br/>with Consent Applied]

    LoadContent --> PartnerSync[Backend: Queue Partner Sync]
    PartnerSync --> End([End])

    classDef startEndClass fill:#4caf50,stroke:#1b5e20,stroke-width:3px,color:#fff
    classDef processClass fill:#2196f3,stroke:#0d47a1,stroke-width:2px,color:#fff
    classDef decisionClass fill:#ff9800,stroke:#e65100,stroke-width:2px,color:#fff
    classDef storageClass fill:#9c27b0,stroke:#4a148c,stroke-width:2px,color:#fff
    classDef errorClass fill:#f44336,stroke:#b71c1c,stroke-width:2px,color:#fff
    classDef externalClass fill:#00bcd4,stroke:#006064,stroke-width:2px,color:#fff

    class Start,End startEndClass
    class LoadPage,ShowBanner,PreConfig,AcceptAll,RejectAll,ShowPreferences,CustomSelect,SaveCustom,DetermineLocation,SetSections_EU,SetSections_CA,SetSections_VA,SetSections_US,SetSections_Default,BuildGPP,EncodeGPP,PreparePayload,SubmitAPI,GetConsentID,TriggerEvents,UpdateUI,LoadContent,UseDefault,Wait processClass
    class CheckExisting,DetectGPC,ValidateConsent,UserInteraction,Location,ValidateGPP,APIResponse,RetryLogic decisionClass
    class LoadConsent,StoreLocal,PartnerSync storageClass
    class ShowError,LogError errorClass
    class GPC_Flow externalClass
```

## 2. GPC Detection & Enforcement Flow

```mermaid
flowchart TD
    Start([Page Load Initiated]) --> CheckGPC[Check navigator.globalPrivacyControl]

    CheckGPC --> GPCValue{GPC Value}

    GPCValue -->|undefined| BrowserNoSupport[Browser doesn't support GPC]
    GPCValue -->|false| GPCDisabled[GPC explicitly disabled]
    GPCValue -->|true| GPCEnabled[GPC Signal Detected]

    BrowserNoSupport --> NormalFlow[Continue Normal Flow]
    GPCDisabled --> NormalFlow

    GPCEnabled --> LogGPC[Log GPC Detection Event]
    LogGPC --> CheckTenantPolicy{Tenant GPC<br/>Policy?}

    CheckTenantPolicy -->|Strict| EnforceStrict[Enforce GPC<br/>No User Override]
    CheckTenantPolicy -->|Permissive| EnforcePermissive[Honor GPC<br/>Allow User Override]
    CheckTenantPolicy -->|Disabled| NormalFlow

    EnforceStrict --> SetOptOut[Set Consent State:<br/>necessary=true<br/>analytics=false<br/>marketing=false<br/>preferences=false<br/>gpcApplied=true]

    EnforcePermissive --> SetOptOut

    SetOptOut --> ShowNotification{Show GPC<br/>Notification?}

    ShowNotification -->|Yes| DisplayNotice[Display Banner:<br/>Your browser privacy<br/>preference GPC has been honored]
    ShowNotification -->|No| BuildGPPWithGPC

    DisplayNotice --> CheckPolicy{Tenant<br/>Policy}

    CheckPolicy -->|Strict| NoOverride[No Override Option<br/>Apply & Close]
    CheckPolicy -->|Permissive| ShowOverride[Show Change Preferences<br/>Button]

    NoOverride --> BuildGPPWithGPC[Build GPP String<br/>with GPC flag]

    ShowOverride --> UserAction{User Action}
    UserAction -->|Accept GPC| BuildGPPWithGPC
    UserAction -->|Change Prefs| ShowPreferenceCenter[Show Preference Center]

    ShowPreferenceCenter --> UserModifies[User Modifies Consent]
    UserModifies --> UpdateConsent[Update Consent State<br/>gpcApplied=false<br/>userOverride=true]

    UpdateConsent --> BuildGPPManual[Build GPP String<br/>without GPC flag]
    BuildGPPManual --> StoreConsent

    BuildGPPWithGPC --> AddGPCField[Add GPC Section Fields:<br/>Section 2: GpcSegmentIncluded=true<br/>Section 6: OptOutSale=1]

    AddGPCField --> StoreConsent[Store Consent]
    StoreConsent --> SubmitAPI[Submit to API]

    SubmitAPI --> AuditLog[Log to Audit Trail:<br/>GPC Status, User Override]

    AuditLog --> TriggerSync[Trigger Partner Sync<br/>with GPC flag]

    TriggerSync --> End([End])
    NormalFlow --> End

    classDef startEndClass fill:#4caf50,stroke:#1b5e20,stroke-width:3px,color:#fff
    classDef processClass fill:#2196f3,stroke:#0d47a1,stroke-width:2px,color:#fff
    classDef decisionClass fill:#ff9800,stroke:#e65100,stroke-width:2px,color:#fff
    classDef gpcClass fill:#673ab7,stroke:#311b92,stroke-width:2px,color:#fff
    classDef userActionClass fill:#00bcd4,stroke:#006064,stroke-width:2px,color:#fff

    class Start,End startEndClass
    class CheckGPC,LogGPC,SetOptOut,DisplayNotice,NoOverride,BuildGPPWithGPC,AddGPCField,StoreConsent,SubmitAPI,AuditLog,TriggerSync,BuildGPPManual,UpdateConsent processClass
    class GPCValue,CheckTenantPolicy,ShowNotification,CheckPolicy,UserAction decisionClass
    class GPCEnabled,EnforceStrict,EnforcePermissive gpcClass
    class ShowOverride,ShowPreferenceCenter,UserModifies userActionClass
```

## 3. AdChoices Integration Flow

```mermaid
flowchart TD
    Start([User on Page with Ads]) --> CheckConfig{AdChoices<br/>Enabled for<br/>Tenant?}

    CheckConfig -->|No| End([End])
    CheckConfig -->|Yes| RenderWidget[Render AdChoices Widget<br/>with Icon & Link]

    RenderWidget --> MonitorCookies[Monitor for DAA<br/>Opt-out Cookies]

    MonitorCookies --> CheckCookie{DAA Cookie<br/>Present?}

    CheckCookie -->|No| WaitUser[Wait for User Action]
    CheckCookie -->|Yes| ParseCookie[Parse OPT_OUT_MULTI Cookie]

    ParseCookie --> UpdateConsent[Update Consent State:<br/>marketing=false<br/>adChoicesOptOut=true]

    UpdateConsent --> RegenerateGPP[Regenerate GPP String]
    RegenerateGPP --> SubmitUpdate[Submit Updated Consent]
    SubmitUpdate --> SyncDAA[Sync to DAA Partners]
    SyncDAA --> ShowStatusUpdate[Update Widget Status:<br/>Opted Out]
    ShowStatusUpdate --> End

    WaitUser --> UserClick{User Clicks<br/>AdChoices?}

    UserClick -->|No| WaitUser
    UserClick -->|Yes| GetTenantURL[Get Tenant-specific<br/>DAA Opt-out URL]

    GetTenantURL --> PrepareURL[Prepare URL with params:<br/>?c=2&lang=EN<br/>&return_url=...]

    PrepareURL --> OpenWindow[Open DAA Website<br/>in New Tab/Window]

    OpenWindow --> DAAFlow[User on DAA Website]

    DAAFlow --> DAAAction{User Action<br/>on DAA}

    DAAAction -->|Cancel| CloseWindow[User Closes Window]
    DAAAction -->|Opt Out| DAASetsCookie[DAA Sets Opt-out Cookies]

    CloseWindow --> End

    DAASetsCookie --> UserReturns[User Returns to Site]
    UserReturns --> MonitorCookies

    classDef startEndClass fill:#4caf50,stroke:#1b5e20,stroke-width:3px,color:#fff
    classDef processClass fill:#2196f3,stroke:#0d47a1,stroke-width:2px,color:#fff
    classDef decisionClass fill:#ff9800,stroke:#e65100,stroke-width:2px,color:#fff
    classDef daaClass fill:#e91e63,stroke:#880e4f,stroke-width:2px,color:#fff
    classDef updateClass fill:#9c27b0,stroke:#4a148c,stroke-width:2px,color:#fff

    class Start,End startEndClass
    class RenderWidget,MonitorCookies,ParseCookie,GetTenantURL,PrepareURL,OpenWindow,ShowStatusUpdate,CloseWindow,UserReturns processClass
    class CheckConfig,CheckCookie,WaitUser,UserClick,DAAAction decisionClass
    class DAAFlow,DAASetsCookie daaClass
    class UpdateConsent,RegenerateGPP,SubmitUpdate,SyncDAA updateClass
```

## 4. Partner Synchronization Flow

```mermaid
flowchart TD
    Start([Consent Submitted]) --> QueueMsg[Publish Message to Queue]

    QueueMsg --> MsgQueued[Message in Queue]
    MsgQueued --> WorkerPoll[Sync Worker Polls Queue]

    WorkerPoll --> PickMsg[Pick Message from Queue]
    PickMsg --> ParseMsg[Parse Message:<br/>- Tenant ID<br/>- User ID<br/>- GPP String<br/>- Partners List]

    ParseMsg --> LoadTenantConfig[Load Tenant Config:<br/>Partner Settings]

    LoadTenantConfig --> IteratePartners[Iterate Through Partners]

    IteratePartners --> Partner1{Process IAB<br/>Partner}

    Partner1 --> PrepareIAB[Prepare IAB Payload:<br/>Full GPP String]
    PrepareIAB --> CallIAB[POST to IAB Endpoint]
    CallIAB --> IABResponse{Response}

    IABResponse -->|200 OK| LogSuccess1[Log Success:<br/>IAB Synced]
    IABResponse -->|4xx/5xx| LogError1[Log Error:<br/>IAB Failed]

    LogSuccess1 --> UpdateDB1[Update DB:<br/>iab: success]
    LogError1 --> UpdateDB1Error[Update DB:<br/>iab: failed, retries=1]

    UpdateDB1 --> Partner2
    UpdateDB1Error --> Partner2

    Partner2{Process AdTech<br/>Partner}

    Partner2 --> PrepareAdTech[Prepare AdTech Payload:<br/>Custom Format]
    PrepareAdTech --> CallAdTech[POST to AdTech Endpoint]
    CallAdTech --> AdTechResponse{Response}

    AdTechResponse -->|200 OK| LogSuccess2[Log Success:<br/>AdTech Synced]
    AdTechResponse -->|4xx/5xx| LogError2[Log Error:<br/>AdTech Failed]

    LogSuccess2 --> UpdateDB2[Update DB:<br/>adtech: success]
    LogError2 --> UpdateDB2Error[Update DB:<br/>adtech: failed, retries=1]

    UpdateDB2 --> Partner3
    UpdateDB2Error --> Partner3

    Partner3{Process DAA<br/>Partner}

    Partner3 --> CheckOptOut{AdChoices<br/>Opt-out?}

    CheckOptOut -->|No| SkipDAA[Skip DAA Sync]
    CheckOptOut -->|Yes| PrepareDAA[Prepare DAA Payload:<br/>Opt-out Signal]

    PrepareDAA --> CallDAA[POST to DAA Endpoint]
    CallDAA --> DAAResponse{Response}

    DAAResponse -->|200 OK| LogSuccess3[Log Success:<br/>DAA Synced]
    DAAResponse -->|4xx/5xx| LogError3[Log Error:<br/>DAA Failed]

    LogSuccess3 --> UpdateDB3[Update DB:<br/>daa: success]
    LogError3 --> UpdateDB3Error[Update DB:<br/>daa: failed, retries=1]

    UpdateDB3 --> CheckAllComplete
    UpdateDB3Error --> CheckAllComplete
    SkipDAA --> CheckAllComplete

    CheckAllComplete{All Partners<br/>Processed?}

    CheckAllComplete -->|Yes| CheckFailures{Any<br/>Failures?}
    CheckAllComplete -->|No| IteratePartners

    CheckFailures -->|No| AckMessage[Acknowledge Message:<br/>Remove from Queue]
    CheckFailures -->|Yes| CheckRetries{Retries<br/>< 3?}

    CheckRetries -->|Yes| RequeueMsg[Requeue Message:<br/>Exponential Backoff<br/>1s, 2s, 4s]
    CheckRetries -->|No| MoveToDLQ[Move to Dead Letter Queue]

    MoveToDLQ --> AlertOps[Alert Operations Team]
    AlertOps --> ManualReview[Manual Review Required]

    AckMessage --> LogAudit[Log to Audit Trail]
    RequeueMsg --> MsgQueued

    LogAudit --> End([End])
    ManualReview --> End

    classDef startEndClass fill:#4caf50,stroke:#1b5e20,stroke-width:3px,color:#fff
    classDef processClass fill:#2196f3,stroke:#0d47a1,stroke-width:2px,color:#fff
    classDef decisionClass fill:#ff9800,stroke:#e65100,stroke-width:2px,color:#fff
    classDef successClass fill:#66bb6a,stroke:#2e7d32,stroke-width:2px,color:#fff
    classDef errorClass fill:#f44336,stroke:#b71c1c,stroke-width:2px,color:#fff
    classDef queueClass fill:#9c27b0,stroke:#4a148c,stroke-width:2px,color:#fff

    class Start,End startEndClass
    class WorkerPoll,PickMsg,ParseMsg,LoadTenantConfig,IteratePartners,PrepareIAB,CallIAB,PrepareAdTech,CallAdTech,PrepareDAA,CallDAA,SkipDAA processClass
    class Partner1,Partner2,Partner3,IABResponse,AdTechResponse,DAAResponse,CheckOptOut,CheckAllComplete,CheckFailures,CheckRetries decisionClass
    class LogSuccess1,LogSuccess2,LogSuccess3,UpdateDB1,UpdateDB2,UpdateDB3,AckMessage,LogAudit successClass
    class LogError1,LogError2,LogError3,UpdateDB1Error,UpdateDB2Error,UpdateDB3Error,MoveToDLQ,AlertOps,ManualReview errorClass
    class QueueMsg,MsgQueued,RequeueMsg queueClass
```

## 5. GPP String Generation Flow

```mermaid
flowchart TD
    Start([Generate GPP String]) --> InputData[Input:<br/>- Consent Choices<br/>- User Location<br/>- GPC Status<br/>- Tenant Config]

    InputData --> DetermineVersion[Determine GPP Version:<br/>Default: 1.1]

    DetermineVersion --> MapLocation{User<br/>Location}

    MapLocation -->|EU| Sections_EU[Applicable Sections: 2<br/>GDPR TCF v2]
    MapLocation -->|California| Sections_CA[Applicable Sections: 6, 8<br/>CCPA, US-CA]
    MapLocation -->|Virginia| Sections_VA[Applicable Sections: 7, 9<br/>US National, US-VA]
    MapLocation -->|Colorado| Sections_CO[Applicable Sections: 7, 10<br/>US National, US-CO]
    MapLocation -->|Utah| Sections_UT[Applicable Sections: 7, 11<br/>US National, US-UT]
    MapLocation -->|Other US| Sections_US[Applicable Sections: 7<br/>US National]
    MapLocation -->|Unknown| Sections_Default[Default Sections: 2, 7<br/>GDPR, US National]

    Sections_EU --> BuildHeader
    Sections_CA --> BuildHeader
    Sections_VA --> BuildHeader
    Sections_CO --> BuildHeader
    Sections_UT --> BuildHeader
    Sections_US --> BuildHeader
    Sections_Default --> BuildHeader

    BuildHeader[Build GPP Header:<br/>Version + Applicable Sections]

    BuildHeader --> IterateSections[Iterate Through Sections]

    IterateSections --> Section{Section<br/>Type}

    Section -->|Section 2| EncodeGDPR[Encode GDPR TCF v2]
    Section -->|Section 6| EncodeCCPA[Encode CCPA USPv1]
    Section -->|Section 7| EncodeUSNat[Encode US National]
    Section -->|Section 8| EncodeUSCA[Encode US California]
    Section -->|Section 9| EncodeUSVA[Encode US Virginia]
    Section -->|Section 10| EncodeUSCO[Encode US Colorado]
    Section -->|Section 11| EncodeUSUT[Encode US Utah]

    EncodeGDPR --> GDPR_Fields[Map Consent to GDPR Fields:<br/>- CmpId, CmpVersion<br/>- ConsentScreen<br/>- ConsentLanguage<br/>- VendorConsents<br/>- VendorLegitimateInterests<br/>- PurposeConsents<br/>- PurposeLegitimateInterests<br/>- SpecialFeatureOptIns]

    GDPR_Fields --> CheckGPC_GDPR{GPC<br/>Enabled?}
    CheckGPC_GDPR -->|Yes| AddGPC_GDPR[Add GPC Fields:<br/>GpcSegmentIncluded=true]
    CheckGPC_GDPR -->|No| EncodeSection2
    AddGPC_GDPR --> EncodeSection2[Encode to Base64<br/>Section 2 String]

    EncodeCCPA --> CCPA_Fields[Map Consent to CCPA Fields:<br/>- Version: 1<br/>- Notice: Y/N<br/>- OptOutSale: Y/N<br/>- LspaCovered: Y/N]

    CCPA_Fields --> CheckGPC_CCPA{GPC<br/>Enabled?}
    CheckGPC_CCPA -->|Yes| SetOptOut[Set OptOutSale: Y]
    CheckGPC_CCPA -->|No| EncodeSection6
    SetOptOut --> EncodeSection6[Encode to String<br/>Section 6]

    EncodeUSNat --> USNat_Fields[Map Consent to US Nat Fields:<br/>- SharingNotice<br/>- SaleOptOutNotice<br/>- TargetedAdvertisingOptOut<br/>- SensitiveDataProcessing<br/>- KnownChildSensitiveDataConsents]
    USNat_Fields --> EncodeSection7[Encode to Base64<br/>Section 7 String]

    EncodeUSCA --> USCA_Fields[Map to California Fields:<br/>Similar to US National<br/>+ CA-specific fields]
    USCA_Fields --> EncodeSection8[Encode to Base64<br/>Section 8 String]

    EncodeUSVA --> USVA_Fields[Map to Virginia Fields:<br/>Similar to US National<br/>+ VA-specific fields]
    USVA_Fields --> EncodeSection9[Encode to Base64<br/>Section 9 String]

    EncodeUSCO --> USCO_Fields[Map to Colorado Fields:<br/>Similar to US National<br/>+ CO-specific fields]
    USCO_Fields --> EncodeSection10[Encode to Base64<br/>Section 10 String]

    EncodeUSUT --> USUT_Fields[Map to Utah Fields:<br/>Similar to US National<br/>+ UT-specific fields]
    USUT_Fields --> EncodeSection11[Encode to Base64<br/>Section 11 String]

    EncodeSection2 --> CollectSections
    EncodeSection6 --> CollectSections
    EncodeSection7 --> CollectSections
    EncodeSection8 --> CollectSections
    EncodeSection9 --> CollectSections
    EncodeSection10 --> CollectSections
    EncodeSection11 --> CollectSections

    CollectSections[Collect All Encoded Sections]

    CollectSections --> ConcatenateSections[Concatenate Sections:<br/>Header~Section2~Section6~...]

    ConcatenateSections --> ValidateFormat{Valid GPP<br/>Format?}

    ValidateFormat -->|No| LogValidationError[Log Validation Error]
    ValidateFormat -->|Yes| GenerateChecksum[Generate Checksum<br/>for Integrity]

    LogValidationError --> ReturnError[Return Error]

    GenerateChecksum --> FinalGPPString[Final GPP String:<br/>DBABMA~CPXx...~1YNN]

    FinalGPPString --> CacheString[Cache GPP String<br/>with Consent ID]

    CacheString --> ReturnGPP[Return GPP String]

    ReturnGPP --> End([End])
    ReturnError --> End

    classDef startEndClass fill:#4caf50,stroke:#1b5e20,stroke-width:3px,color:#fff
    classDef processClass fill:#2196f3,stroke:#0d47a1,stroke-width:2px,color:#fff
    classDef decisionClass fill:#ff9800,stroke:#e65100,stroke-width:2px,color:#fff
    classDef sectionClass fill:#673ab7,stroke:#311b92,stroke-width:2px,color:#fff
    classDef encodeClass fill:#00bcd4,stroke:#006064,stroke-width:2px,color:#fff
    classDef errorClass fill:#f44336,stroke:#b71c1c,stroke-width:2px,color:#fff

    class Start,End startEndClass
    class InputData,DetermineVersion,BuildHeader,IterateSections,CollectSections,ConcatenateSections,GenerateChecksum,FinalGPPString,CacheString,ReturnGPP processClass
    class MapLocation,Section,CheckGPC_GDPR,CheckGPC_CCPA,ValidateFormat decisionClass
    class Sections_EU,Sections_CA,Sections_VA,Sections_CO,Sections_UT,Sections_US,Sections_Default sectionClass
    class EncodeGDPR,EncodeCCPA,EncodeUSNat,EncodeUSCA,EncodeUSVA,EncodeUSCO,EncodeUSUT,GDPR_Fields,CCPA_Fields,USNat_Fields,USCA_Fields,USVA_Fields,USCO_Fields,USUT_Fields,EncodeSection2,EncodeSection6,EncodeSection7,EncodeSection8,EncodeSection9,EncodeSection10,EncodeSection11,AddGPC_GDPR,SetOptOut encodeClass
    class LogValidationError,ReturnError errorClass
```

## 6. Error Handling & Retry Flow

```mermaid
flowchart TD
    Start([API Request Received]) --> ValidateRequest{Valid<br/>Request?}

    ValidateRequest -->|No| ValidationError[Validation Error]
    ValidateRequest -->|Yes| CheckAuth{Authenticated?}

    ValidationError --> DetermineError{Error Type}

    DetermineError -->|Missing Fields| Error400[400 Bad Request:<br/>INVALID_REQUEST]
    DetermineError -->|Invalid GPP| Error400_GPP[400 Bad Request:<br/>INVALID_GPP_STRING]
    DetermineError -->|Invalid Format| Error400_Format[400 Bad Request:<br/>INVALID_FORMAT]

    CheckAuth -->|No| Error401[401 Unauthorized:<br/>AUTHENTICATION_REQUIRED]
    CheckAuth -->|Yes| CheckTenant{Tenant<br/>Valid?}

    CheckTenant -->|No| Error404_Tenant[404 Not Found:<br/>TENANT_NOT_FOUND]
    CheckTenant -->|Yes| CheckRateLimit{Within Rate<br/>Limit?}

    CheckRateLimit -->|No| Error429[429 Too Many Requests:<br/>RATE_LIMIT_EXCEEDED]
    CheckRateLimit -->|Yes| ProcessRequest[Process Request]

    ProcessRequest --> DatabaseOp{Database<br/>Operation}

    DatabaseOp -->|Success| SuccessResponse[200 OK Response]
    DatabaseOp -->|Connection Error| DBError[Database Connection Error]
    DatabaseOp -->|Timeout| DBTimeout[Database Timeout]
    DatabaseOp -->|Constraint Error| DBConstraint[Database Constraint Violation]

    DBError --> RetryDB{Retry<br/>< 3?}
    DBTimeout --> RetryDB

    RetryDB -->|Yes| WaitBackoff[Wait with Exponential Backoff:<br/>1s, 2s, 4s]
    RetryDB -->|No| Error503[503 Service Unavailable:<br/>DATABASE_ERROR]

    WaitBackoff --> ProcessRequest

    DBConstraint --> Error409[409 Conflict:<br/>DUPLICATE_ENTRY]

    SuccessResponse --> QueueSync{Queue Sync<br/>Success?}

    QueueSync -->|Yes| ReturnSuccess[Return Consent ID<br/>+ Sync Status]
    QueueSync -->|No| QueueError[Queue Publishing Error]

    QueueError --> LogQueueError[Log Queue Error]
    LogQueueError --> ReturnPartialSuccess[Return Consent ID<br/>+ Sync Status: Failed]

    ReturnPartialSuccess --> AlertOps[Alert Operations]

    Error400 --> LogError[Log Error with Context]
    Error400_GPP --> LogError
    Error400_Format --> LogError
    Error401 --> LogError
    Error404_Tenant --> LogError
    Error429 --> LogError
    Error503 --> LogError
    Error409 --> LogError

    LogError --> ReturnErrorResponse[Return Error Response:<br/>JSON with Error Code]

    ReturnErrorResponse --> ClientRetry{Client<br/>Retryable?}

    ClientRetry -->|Yes - 5xx| ClientCanRetry[Client Should Retry]
    ClientRetry -->|No - 4xx| ClientShouldNotRetry[Client Should Not Retry]

    ReturnSuccess --> End([End])
    ClientCanRetry --> End
    ClientShouldNotRetry --> End
    AlertOps --> End

    classDef startEndClass fill:#4caf50,stroke:#1b5e20,stroke-width:3px,color:#fff
    classDef processClass fill:#2196f3,stroke:#0d47a1,stroke-width:2px,color:#fff
    classDef decisionClass fill:#ff9800,stroke:#e65100,stroke-width:2px,color:#fff
    classDef successClass fill:#66bb6a,stroke:#2e7d32,stroke-width:2px,color:#fff
    classDef errorClass fill:#f44336,stroke:#b71c1c,stroke-width:2px,color:#fff
    classDef warningClass fill:#ffc107,stroke:#f57c00,stroke-width:2px,color:#000

    class Start,End startEndClass
    class ProcessRequest,WaitBackoff,LogError,LogQueueError,AlertOps processClass
    class ValidateRequest,CheckAuth,CheckTenant,CheckRateLimit,DatabaseOp,RetryDB,QueueSync,DetermineError,ClientRetry decisionClass
    class SuccessResponse,ReturnSuccess,ReturnPartialSuccess,ClientCanRetry successClass
    class ValidationError,Error400,Error400_GPP,Error400_Format,Error401,Error404_Tenant,Error429,Error503,Error409,DBError,DBTimeout,DBConstraint,QueueError,ReturnErrorResponse,ClientShouldNotRetry errorClass
```

## 7. Multi-Tenant Request Routing Flow

```mermaid
flowchart TD
    Start([HTTP Request Arrives]) --> ParseRequest[Parse Request Headers:<br/>- Host<br/>- Origin<br/>- Referer]

    ParseRequest --> ExtractDomain[Extract Domain:<br/>e.g., comcast.com]

    ExtractDomain --> LookupCache{Domain in<br/>Cache?}

    LookupCache -->|Yes| GetCachedTenant[Get Tenant from Cache]
    LookupCache -->|No| QueryDatabase[Query Tenant Database]

    QueryDatabase --> DatabaseResult{Tenant<br/>Found?}

    DatabaseResult -->|No| CheckWildcard[Check Wildcard Patterns:<br/>*.comcast.com]
    DatabaseResult -->|Yes| CacheResult[Cache Result for 5 min]

    CheckWildcard --> WildcardMatch{Match<br/>Found?}

    WildcardMatch -->|No| UseDefault[Use Default Tenant<br/>or Return 404]
    WildcardMatch -->|Yes| CacheResult

    CacheResult --> GetCachedTenant
    GetCachedTenant --> ValidateTenant{Tenant<br/>Active?}

    ValidateTenant -->|No| Error403[403 Forbidden:<br/>TENANT_INACTIVE]
    ValidateTenant -->|Yes| LoadTenantConfig[Load Tenant Configuration:<br/>- GPP Config<br/>- GPC Policy<br/>- AdChoices Settings<br/>- Partner List<br/>- Branding]

    LoadTenantConfig --> SetContext[Set Request Context:<br/>req.tenant = tenantConfig]

    SetContext --> RouteRequest{Request<br/>Type}

    RouteRequest -->|Submit Consent| SubmitFlow[Consent Submission Flow]
    RouteRequest -->|Get Consent| GetFlow[Consent Retrieval Flow]
    RouteRequest -->|Decode GPP| DecodeFlow[GPP Decode Flow]
    RouteRequest -->|Analytics| AnalyticsFlow[Analytics Flow]

    SubmitFlow --> ApplyTenantRules[Apply Tenant Rules:<br/>- Validate against tenant schema<br/>- Apply tenant GPP sections<br/>- Check tenant partner list]

    GetFlow --> QueryTenantData[Query Tenant-specific Data:<br/>WHERE tenantId = ?]

    DecodeFlow --> UseTenantFormat[Use Tenant-specific Format]

    AnalyticsFlow --> FilterTenantData[Filter by Tenant ID]

    ApplyTenantRules --> IsolateData[Ensure Data Isolation]
    QueryTenantData --> IsolateData
    UseTenantFormat --> IsolateData
    FilterTenantData --> IsolateData

    IsolateData --> ProcessRequest[Process Request with<br/>Tenant Context]

    ProcessRequest --> PrepareResponse[Prepare Response with<br/>Tenant Branding]

    PrepareResponse --> AddTenantHeaders[Add Response Headers:<br/>X-Tenant-ID<br/>X-Request-ID]

    AddTenantHeaders --> LogRequest[Log Request:<br/>Tenant ID + Action + Result]

    LogRequest --> ReturnResponse[Return Response]

    UseDefault --> Error403
    Error403 --> LogError[Log Error]
    LogError --> ReturnError[Return Error Response]

    ReturnResponse --> End([End])
    ReturnError --> End

    classDef startEndClass fill:#4caf50,stroke:#1b5e20,stroke-width:3px,color:#fff
    classDef processClass fill:#2196f3,stroke:#0d47a1,stroke-width:2px,color:#fff
    classDef decisionClass fill:#ff9800,stroke:#e65100,stroke-width:2px,color:#fff
    classDef tenantClass fill:#673ab7,stroke:#311b92,stroke-width:2px,color:#fff
    classDef cacheClass fill:#00bcd4,stroke:#006064,stroke-width:2px,color:#fff
    classDef errorClass fill:#f44336,stroke:#b71c1c,stroke-width:2px,color:#fff

    class Start,End startEndClass
    class ParseRequest,ExtractDomain,QueryDatabase,CheckWildcard,LoadTenantConfig,SetContext,ProcessRequest,PrepareResponse,AddTenantHeaders,LogRequest,ReturnResponse,LogError,ReturnError processClass
    class LookupCache,DatabaseResult,WildcardMatch,ValidateTenant,RouteRequest decisionClass
    class GetCachedTenant,ApplyTenantRules,QueryTenantData,UseTenantFormat,FilterTenantData,IsolateData tenantClass
    class CacheResult cacheClass
    class UseDefault,Error403 errorClass
```

## 8. Consent Lifecycle Management Flow

```mermaid
flowchart TD
    Start([Consent Created]) --> StoreConsent[Store in Database:<br/>- Consent Record<br/>- Timestamp<br/>- Expiry Date]

    StoreConsent --> SetExpiry[Set Expiry:<br/>Default: 13 months]

    SetExpiry --> Active[Consent Status: ACTIVE]

    Active --> MonitorLifecycle{Lifecycle<br/>Events}

    MonitorLifecycle -->|User Updates| UserUpdate[User Updates Consent]
    MonitorLifecycle -->|Scheduled Check| ExpiryCheck[Check Expiry Date]
    MonitorLifecycle -->|User Deletes| UserDelete[User Requests Deletion]
    MonitorLifecycle -->|Regulation Change| RegulationUpdate[Regulation Changes]

    UserUpdate --> ValidateUpdate{Valid<br/>Update?}

    ValidateUpdate -->|No| RejectUpdate[Reject Update]
    ValidateUpdate -->|Yes| CreateNewVersion[Create New Version:<br/>Increment version number<br/>Keep old version in history]

    CreateNewVersion --> UpdateGPP[Regenerate GPP String]
    UpdateGPP --> SyncPartners[Sync to Partners]
    SyncPartners --> Active

    ExpiryCheck --> CheckDate{Expiry<br/>Date Passed?}

    CheckDate -->|No| Active
    CheckDate -->|Yes| MarkExpired[Mark Status: EXPIRED]

    MarkExpired --> NotifyUser[Notify User:<br/>Consent Expired]
    NotifyUser --> RequestReconsent[Request Re-consent]
    RequestReconsent --> UserAction{User<br/>Action}

    UserAction -->|Re-consents| StoreConsent
    UserAction -->|No Action| DefaultExpired[Apply Default:<br/>Only Necessary Cookies]
    UserAction -->|Opts Out| DeleteConsent

    UserDelete --> VerifyIdentity{Identity<br/>Verified?}

    VerifyIdentity -->|No| RejectDelete[Reject Deletion Request]
    VerifyIdentity -->|Yes| DeleteConsent[Soft Delete Consent:<br/>Set deleted_at timestamp]

    DeleteConsent --> NotifyPartners[Notify Partners:<br/>Consent Withdrawn]
    NotifyPartners --> ArchiveData[Archive to Cold Storage]
    ArchiveData --> SchedulePurge[Schedule Purge:<br/>After retention period]

    RegulationUpdate --> AssessImpact{Requires<br/>Re-consent?}

    AssessImpact -->|No| UpdateMetadata[Update Metadata Only]
    AssessImpact -->|Yes| InvalidateCurrent[Invalidate Current Consent]

    InvalidateCurrent --> RequestReconsent
    UpdateMetadata --> Active

    SchedulePurge --> RetentionPeriod[Wait Retention Period:<br/>30-90 days]
    RetentionPeriod --> HardDelete[Hard Delete from Database]
    HardDelete --> AuditLog[Log Deletion in Audit Trail]

    AuditLog --> End([End])
    RejectUpdate --> End
    RejectDelete --> End
    DefaultExpired --> End

    classDef startEndClass fill:#4caf50,stroke:#1b5e20,stroke-width:3px,color:#fff
    classDef processClass fill:#2196f3,stroke:#0d47a1,stroke-width:2px,color:#fff
    classDef decisionClass fill:#ff9800,stroke:#e65100,stroke-width:2px,color:#fff
    classDef activeClass fill:#66bb6a,stroke:#2e7d32,stroke-width:2px,color:#fff
    classDef expiredClass fill:#ff9800,stroke:#e65100,stroke-width:2px,color:#fff
    classDef deleteClass fill:#f44336,stroke:#b71c1c,stroke-width:2px,color:#fff

    class Start,End startEndClass
    class StoreConsent,SetExpiry,CreateNewVersion,UpdateGPP,SyncPartners,NotifyUser,RequestReconsent,NotifyPartners,ArchiveData,SchedulePurge,RetentionPeriod,HardDelete,AuditLog,UpdateMetadata processClass
    class MonitorLifecycle,ValidateUpdate,CheckDate,UserAction,VerifyIdentity,AssessImpact decisionClass
    class Active,RejectUpdate,RejectDelete activeClass
    class MarkExpired,DefaultExpired,InvalidateCurrent expiredClass
    class UserDelete,DeleteConsent deleteClass
```


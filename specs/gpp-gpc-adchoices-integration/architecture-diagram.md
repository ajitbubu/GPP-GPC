# Universal Consent Manager (UCM) - Overall Architecture

## System Architecture Diagram

```mermaid
graph TB
    subgraph Browser["User Browser / Device"]
        Banner[Consent Banner UI]
        GPP_API[GPP API __gpp]
        GPC[GPC Detector]
        AdChoices[AdChoices Widget]
        LocalStorage[(localStorage<br/>GPP Strings)]
        Cookies[(Cookies<br/>DAA Opt-out)]
    end

    subgraph Backend["UCM Backend Services"]
        API_Gateway[Consent API Gateway<br/>REST Endpoints]
        GPP_Encoder[GPP Encoder/Decoder<br/>IAB Compliance]
        Sync_Engine[Partner Sync Engine<br/>Async Workers]
        Tenant_Service[Tenant Config Service<br/>Multi-tenant Management]
        Auth[JWT Authentication]
    end

    subgraph DataLayer["Data Layer"]
        ConsentDB[(Compliance Database<br/>PostgreSQL)]
        TenantDB[(Tenant Config DB<br/>PostgreSQL)]
        Cache[(Redis Cache<br/>Config Caching)]
        Queue[(Message Queue<br/>RabbitMQ/SQS)]
        DLQ[(Dead Letter Queue<br/>Failed Syncs)]
        AuditLogs[(S3 Object Storage<br/>Audit Logs)]
    end

    subgraph External["External Systems"]
        IAB[IAB TCF Partners]
        AdTech[AdTech Platforms<br/>Google Analytics]
        DAA_Service[DAA Service<br/>aboutads.info]
        GeoIP[GeoIP Service<br/>Location Detection]
    end

    %% Browser Layer Interactions
    Banner --> GPP_API
    Banner --> AdChoices
    GPC -->|Detect Signal| Banner
    GPP_API --> LocalStorage
    AdChoices --> Cookies
    Banner -->|User Consent| API_Gateway

    %% Backend Processing Flow
    API_Gateway -->|Validate| Auth
    API_Gateway --> GPP_Encoder
    API_Gateway --> Tenant_Service
    API_Gateway -->|Store Consent| ConsentDB
    API_Gateway -->|Queue Sync| Queue

    Tenant_Service --> TenantDB
    Tenant_Service --> Cache

    GPP_Encoder -->|Encode/Decode| ConsentDB

    Sync_Engine -->|Poll Messages| Queue
    Sync_Engine -->|Failed Messages| DLQ
    Sync_Engine -->|Log Activity| AuditLogs

    %% Data Layer Interactions
    ConsentDB -->|Audit Trail| AuditLogs

    %% External System Integrations
    Sync_Engine -->|Sync Consent| IAB
    Sync_Engine -->|Sync Consent| AdTech
    Sync_Engine -->|Sync Opt-out| DAA_Service

    API_Gateway -->|Detect Location| GeoIP
    AdChoices -.->|User Opt-out Flow| DAA_Service
    DAA_Service -.->|Set Cookies| Cookies

    %% Styling
    classDef browserClass fill:#e1f5ff,stroke:#0066cc,stroke-width:2px
    classDef backendClass fill:#fff3e0,stroke:#ff6f00,stroke-width:2px
    classDef dataClass fill:#f3e5f5,stroke:#7b1fa2,stroke-width:2px
    classDef externalClass fill:#e8f5e9,stroke:#2e7d32,stroke-width:2px

    class Banner,GPP_API,GPC,AdChoices,LocalStorage,Cookies browserClass
    class API_Gateway,GPP_Encoder,Sync_Engine,Tenant_Service,Auth backendClass
    class ConsentDB,TenantDB,Cache,Queue,DLQ,AuditLogs dataClass
    class IAB,AdTech,DAA_Service,GeoIP externalClass
```

## Component Interaction Flow

```mermaid
sequenceDiagram
    participant User
    participant Browser
    participant CMP as CMP UI
    participant GPC as GPC Detector
    participant API as Consent API
    participant GPP as GPP Encoder
    participant DB as Database
    participant Queue as Message Queue
    participant Sync as Sync Workers
    participant Partners as External Partners

    User->>Browser: Load Page
    Browser->>GPC: Check GPC Signal
    GPC-->>CMP: GPC Enabled: true
    CMP->>CMP: Pre-configure Opt-out
    CMP->>User: Show Consent Banner

    User->>CMP: Accept/Reject Consent
    CMP->>CMP: Generate GPP String
    CMP->>API: POST /api/v1/consent/submit

    API->>GPP: Encode Consent to GPP
    GPP-->>API: GPP String
    API->>DB: Store Consent Record
    API->>Queue: Queue Sync Message
    API-->>CMP: 200 OK (Consent ID)

    CMP->>Browser: Store GPP in localStorage
    CMP->>User: Confirmation Message

    Queue->>Sync: New Message Available
    Sync->>Partners: Sync to IAB
    Sync->>Partners: Sync to AdTech
    Sync->>Partners: Sync to DAA
    Partners-->>Sync: Sync Results
    Sync->>DB: Update Sync Status
```

## Multi-Tenant Architecture

```mermaid
graph LR
    subgraph Tenants
        T1[Comcast<br/>comcast.com]
        T2[Xfinity<br/>xfinity.com]
        T3[DataSafeguard<br/>datasafeguard.com]
    end

    subgraph Shared["Shared Backend Services"]
        Router[Domain Router<br/>Tenant Resolution]
        API[Consent API<br/>Tenant-aware]
        Sync[Partner Sync<br/>Tenant-isolated]
    end

    subgraph Isolated["Tenant-Isolated Resources"]
        Config1[Comcast Config<br/>GPP Sections: 2,6,7<br/>GPC: Strict]
        Config2[Xfinity Config<br/>GPP Sections: 2,6,8<br/>GPC: Permissive]
        Config3[DataSafeguard Config<br/>GPP Sections: 2,7<br/>GPC: Strict]

        Data1[(Comcast<br/>Consent Data)]
        Data2[(Xfinity<br/>Consent Data)]
        Data3[(DataSafeguard<br/>Consent Data)]
    end

    T1 --> Router
    T2 --> Router
    T3 --> Router

    Router --> API
    API --> Config1
    API --> Config2
    API --> Config3

    Config1 --> Data1
    Config2 --> Data2
    Config3 --> Data3

    API --> Sync
    Sync --> Data1
    Sync --> Data2
    Sync --> Data3

    classDef tenantClass fill:#e3f2fd,stroke:#1976d2,stroke-width:2px
    classDef sharedClass fill:#fff9c4,stroke:#f57f17,stroke-width:2px
    classDef isolatedClass fill:#fce4ec,stroke:#c2185b,stroke-width:2px

    class T1,T2,T3 tenantClass
    class Router,API,Sync sharedClass
    class Config1,Config2,Config3,Data1,Data2,Data3 isolatedClass
```

## Data Flow Architecture

```mermaid
flowchart TD
    Start([Page Load]) --> DetectGPC{GPC Signal<br/>Detected?}

    DetectGPC -->|Yes| PreConfigOptOut[Pre-configure:<br/>Analytics=false<br/>Marketing=false]
    DetectGPC -->|No| ShowBanner[Show Consent Banner]
    PreConfigOptOut --> ShowBanner

    ShowBanner --> UserAction{User Action}

    UserAction -->|Accept All| SetAccept[Set All Consents: true]
    UserAction -->|Reject All| SetReject[Set All Consents: false]
    UserAction -->|Customize| SetCustom[Set Custom Consents]

    SetAccept --> BuildGPP[Build GPP String<br/>with applicable sections]
    SetReject --> BuildGPP
    SetCustom --> BuildGPP

    BuildGPP --> StoreLocal[Store in localStorage]
    BuildGPP --> SubmitAPI[Submit to API]

    SubmitAPI --> Validate{Valid<br/>Request?}

    Validate -->|No| ReturnError[Return Error]
    Validate -->|Yes| SaveDB[(Save to Database)]

    SaveDB --> QueueSync[Queue Partner Sync]
    QueueSync --> ProcessSync{Process<br/>Sync}

    ProcessSync -->|Success| UpdateStatus[Update Sync Status]
    ProcessSync -->|Failure| Retry{Retry<br/>< 3?}

    Retry -->|Yes| QueueSync
    Retry -->|No| DLQ[(Dead Letter Queue)]

    UpdateStatus --> AuditLog[(Audit Log)]
    ReturnError --> End([End])
    AuditLog --> End

    classDef startEndClass fill:#4caf50,stroke:#1b5e20,stroke-width:2px,color:#fff
    classDef processClass fill:#2196f3,stroke:#0d47a1,stroke-width:2px,color:#fff
    classDef decisionClass fill:#ff9800,stroke:#e65100,stroke-width:2px,color:#fff
    classDef storageClass fill:#9c27b0,stroke:#4a148c,stroke-width:2px,color:#fff
    classDef errorClass fill:#f44336,stroke:#b71c1c,stroke-width:2px,color:#fff

    class Start,End startEndClass
    class PreConfigOptOut,ShowBanner,SetAccept,SetReject,SetCustom,BuildGPP,StoreLocal,SubmitAPI,QueueSync,UpdateStatus processClass
    class DetectGPC,UserAction,Validate,ProcessSync,Retry decisionClass
    class SaveDB,DLQ,AuditLog storageClass
    class ReturnError errorClass
```

## Technology Stack

```mermaid
graph TB
    subgraph Frontend["Frontend Layer"]
        HTML[HTML5<br/>Single Page App]
        JS[JavaScript ES6+<br/>Vanilla JS]
        GPP_Lib[@iabtcf/cmpapi<br/>IAB CMP API]
        Storage[Web Storage API<br/>localStorage/Cookies]
    end

    subgraph Backend["Backend Layer"]
        API_Server[Node.js / Express<br/>REST API Server]
        GPP_Server[@iabtcf/core<br/>GPP Encoder/Decoder]
        Auth_Server[JWT Authentication<br/>Token-based Auth]
        Workers[Async Workers<br/>Partner Sync]
    end

    subgraph Data["Data Layer"]
        DB[PostgreSQL<br/>Relational Database]
        CacheDB[Redis<br/>In-memory Cache]
        QueueDB[RabbitMQ / AWS SQS<br/>Message Queue]
        ObjectStore[AWS S3<br/>Audit Logs]
    end

    subgraph Infrastructure["Infrastructure"]
        Container[Docker<br/>Containerization]
        Orchestrator[Kubernetes<br/>Orchestration]
        CDN[CloudFront / CDN<br/>Static Assets]
        Monitoring[Prometheus + Grafana<br/>Monitoring]
    end

    Frontend --> API_Server
    API_Server --> DB
    API_Server --> CacheDB
    API_Server --> QueueDB
    Workers --> QueueDB
    Workers --> ObjectStore

    Container --> Orchestrator
    API_Server --> Monitoring
    CDN --> HTML

    classDef frontendClass fill:#e1f5ff,stroke:#0066cc,stroke-width:2px
    classDef backendClass fill:#fff3e0,stroke:#ff6f00,stroke-width:2px
    classDef dataClass fill:#f3e5f5,stroke:#7b1fa2,stroke-width:2px
    classDef infraClass fill:#e8f5e9,stroke:#2e7d32,stroke-width:2px

    class HTML,JS,GPP_Lib,Storage frontendClass
    class API_Server,GPP_Server,Auth_Server,Workers backendClass
    class DB,CacheDB,QueueDB,ObjectStore dataClass
    class Container,Orchestrator,CDN,Monitoring infraClass
```

## Key Integration Points

### 1. **Browser to Backend**
- HTTPS/JSON REST API
- JWT token authentication
- CORS policy enforcement
- Rate limiting: 100 req/min

### 2. **Backend to Database**
- Connection pooling
- Read replicas for scalability
- Encrypted at rest (AES-256)
- Automatic backups

### 3. **Backend to Message Queue**
- Async message publishing
- Worker pool consumption
- Retry with exponential backoff
- Dead letter queue for failures

### 4. **Backend to External Partners**
- Partner-specific adapters
- API key authentication
- Request signing
- Webhook callbacks

### 5. **Multi-Tenant Isolation**
- Domain-based tenant resolution
- Tenant-scoped database queries
- Isolated configuration
- Separate sync queues per tenant

## Security Architecture

```mermaid
graph TB
    subgraph Public["Public Internet"]
        User[End User]
        Partner[External Partners]
    end

    subgraph DMZ["DMZ Layer"]
        WAF[Web Application Firewall<br/>Rate Limiting, DDoS Protection]
        CDN[CDN<br/>Static Asset Delivery]
        LB[Load Balancer<br/>SSL Termination]
    end

    subgraph AppLayer["Application Layer"]
        Auth[Authentication Service<br/>JWT Validation]
        API[API Gateway<br/>Request Validation]
        Services[Backend Services<br/>Business Logic]
    end

    subgraph DataLayer["Data Layer - Private Subnet"]
        DB[(Database<br/>Encrypted at Rest)]
        Cache[(Redis<br/>Encrypted)]
        Queue[(Message Queue<br/>Encrypted)]
    end

    User --> WAF
    Partner --> WAF
    WAF --> CDN
    WAF --> LB
    CDN --> LB
    LB --> Auth
    Auth --> API
    API --> Services
    Services --> DB
    Services --> Cache
    Services --> Queue

    classDef publicClass fill:#ffebee,stroke:#c62828,stroke-width:2px
    classDef dmzClass fill:#fff3e0,stroke:#e65100,stroke-width:2px
    classDef appClass fill:#e3f2fd,stroke:#1565c0,stroke-width:2px
    classDef dataClass fill:#f3e5f5,stroke:#6a1b9a,stroke-width:3px

    class User,Partner publicClass
    class WAF,CDN,LB dmzClass
    class Auth,API,Services appClass
    class DB,Cache,Queue dataClass
```


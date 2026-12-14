# Application Flowcharts

These Mermaid diagrams are editable in Markdown tools that support Mermaid.

If your Markdown viewer does not support Mermaid, open the static diagram image below:

![Ramro Postal Service application flowcharts](application-flowcharts.png)

## Combined application flow

```mermaid
flowchart TD
    A([Start]) --> B[Splash screen]
    B --> C{Choose user type}
    C -->|User| U1[Enter phone number]
    C -->|Driver| D1[Enter merchant-registered phone number]

    U1 --> U2{User account exists?}
    U2 -->|No| U3[Registration / KYC<br/>First name, last name, email, phone]
    U3 --> U4[OTP verification]
    U2 -->|Yes| U5{Device verified?}
    U5 -->|No| U4
    U5 -->|Yes| U6[User dashboard]
    U4 --> U6

    D1 --> D2{Driver account exists?}
    D2 -->|No| D3[Access denied<br/>Merchant must create account]
    D2 -->|Yes| D4{Device verified?}
    D4 -->|No| D5[OTP device verification]
    D4 -->|Yes| D6[Driver dashboard]
    D5 --> D6

    U6 --> UF[Find address<br/>Zoomed map / Long press / Search / QR]
    U6 --> UA[Saved addresses]
    U6 --> UQ[Generate and manage QR<br/>Requires token]
    U6 --> UM[Add missing place]
    U6 --> US[Packages / Subscription / Wallet]
    U6 --> UO[Merchant-created order history]

    D6 --> DO[Available merchant orders]
    DO --> DA{Accept order?}
    DA -->|Reject| DO
    DA -->|Accept first| DP[Navigate to pickup]
    DP --> DQ[Scan parcel QR if needed<br/>View address / house number]
    DQ --> DC[Confirm pickup]
    DC --> DD[Navigate to destination]
    DD --> DE[Complete delivery]
    DE --> DF[Earnings and history]

    U6 --> L[Logout]
    D6 --> L
    L --> C
```

## Merchant-to-mobile order flow

```mermaid
flowchart LR
    M([Merchant web system]) --> E[Calculate delivery estimate]
    E --> O[Create delivery order<br/>Set recipient, pickup, destination, and details]
    O --> UH[User mobile Order History]
    UH --> UP[Pending order for recipient]
    UP --> UR[Received / completed order]

    O --> AO[Available Orders for eligible Drivers]
    AO --> FA{First Driver accepts}
    FA --> PU[Navigate to pickup]
    PU --> PK[Confirm pickup]
    PK --> DS[Navigate to destination]
    DS --> CP[Complete delivery]
    CP --> UR
    CP --> DH[Driver history and earnings]
```

## User flow

```mermaid
flowchart TD
    A([Open app]) --> B[Splash]
    B --> C[Select User]
    C --> D[Enter phone number]
    D --> E{Account exists?}
    E -->|No| F[Enter first name, last name,<br/>email, and phone]
    F --> G[Verify OTP]
    E -->|Yes| H{Device verified?}
    H -->|No| G
    H -->|Yes| I[User dashboard]
    G --> I

    I --> J{Choose task}
    J --> K[Zoom in on Home map<br/>Tap Ramro house-number marker]
    J --> L[Search Ramro Postal<br/>or Google address]
    J --> M[Scan physical QR]
    J --> LP[Long-press map location]
    LP --> LR{Ramro Postal<br/>address found?}
    LR -->|Yes| RA[Show Ramro address / house number]
    LR -->|No| GA[Show Google address fallback]
    RA --> N
    GA --> N
    K --> N[Open exact house/address]
    L --> N
    M --> N
    N --> O[Get direction<br/>Draw polyline from current location]
    O --> ACT{User action}
    ACT --> NAV[Navigate]
    ACT --> SAV[Save address<br/>Coordinates + address + label]
    ACT --> Q[Generate QR]
    ACT --> SHR[Share]
    Q --> R{Token available?}
    R -->|Yes| S[Consume one token<br/>Create QR]
    R -->|No| T[Open packages/subscription]
    T --> U[Subscribe and receive tokens]
    U --> Q
    S --> HOME{Use Home<br/>as label?}
    HOME -->|Yes| DEF[Set as default Home QR]
    DEF --> SHARE[Show in scanner<br/>Share Your location]
    HOME -->|No| LIST[Show in My QR list]

    J --> PROF[Profile: change Address]
    PROF --> NEW[Select new searched location]
    NEW --> DEF

    J --> V[Add missing house number]
    V --> W[Submit missing-place request]
    J --> X[View notifications, wallet,<br/>subscription, or profile]
    J --> OH[Open Order History]
    OH --> OP[View pending deliveries<br/>addressed to User]
    OH --> OR[View orders already received]
    I --> Y[Logout to change role]
```

## Driver delivery flow

```mermaid
flowchart TD
    A([Open app]) --> B[Splash]
    B --> C[Select Driver]
    C --> D[Enter merchant-registered phone]
    D --> E{Account exists?}
    E -->|No| F[Merchant must create Driver account]
    E -->|Yes| G{Device verified?}
    G -->|No| H[OTP device verification]
    G -->|Yes| I[Driver dashboard]
    H --> I

    I --> J[Open Available Orders]
    I --> MAP[Find/select address on map]
    MAP --> DIR[Get direction / polyline]
    DIR --> ROLES[Driver actions:<br/>Navigate or Share only]
    J --> K[Review pickup, destination,<br/>details, and estimated earning]
    K --> L{Accept?}
    L -->|Reject before acceptance| J
    L -->|Accept| M[Order assigned to first accepting Driver]
    M --> N[Navigate inside app to pickup]
    N --> O[Scan parcel QR if needed<br/>View house/address]
    O --> P[Confirm pickup]
    P --> Q[Navigate inside app to destination]
    Q --> R[Scan parcel QR if needed<br/>Verify house/address]
    R --> S[Mark completed]
    S --> T[Order history and earnings update]
    T --> U{Another order?}
    U -->|Yes| J
    U -->|No| V[Logout]

    M -. No cancellation after acceptance .-> S
```

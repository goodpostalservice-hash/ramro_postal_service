# Feature Status

## Currently available

| Feature | Role | Business rule |
|---|---|---|
| Ramro Postal address discovery on map | User and Driver | Zoom in on Home to reveal mapped house-number markers. |
| Map long-press address lookup | User and Driver | Returns a Ramro Postal address when found; otherwise returns a Google address. |
| Address search | User and Driver | Search returns both Ramro Postal addresses and Google addresses. |
| House-marker details and directions | User and Driver | Tapping a visible house number shows details; directions draw a polyline from current location. |
| In-app navigation | User and Driver | Opens the selected destination inside the app. |
| Post-direction actions | User and Driver | User: Navigate, Save, Generate QR, Share. Driver: Navigate and Share only. |
| Saved addresses | User only | Requires coordinates, address, and Home/Work/Other label; saves for future use. |
| QR generation | User only | Requires and consumes one subscription token per QR. Driver has no access. |
| QR scanning | User and Driver | Displays the house number/address stored for the location/parcel. |
| Default Home QR | User only | “Use Home as the label” makes the QR the default shown under Share Your Location. |
| Profile address synchronization | User | Selecting a new Profile address generates/synchronizes the Home QR for that location. |
| Missing-place submission | User | Requests addition of a missing house number to the map. |
| User order history | User | Shows pending orders for the recipient and orders the User has received. |
| Driver order history | Driver | Shows merchant-created delivery records handled by the Driver. |
| Notifications | User and Driver | Displays account/order notifications. |
| Packages and subscriptions | User | A package supplies tokens. |
| Wallet/token balance | User | Shows available tokens; no payment gateway is integrated. |
| Available orders | Driver | Multiple Drivers may see an order; first acceptance wins. |
| Delivery status updates | Driver | Accepted → Picked Up → Completed. |
| Driver navigation | Driver | Pickup and destination navigation opens inside the app. |
| Driver earnings | Driver | Order detail shows estimated earning; dashboard shows today and monthly earnings. |
| Profile update | User and Driver | Updates supported account details. |
| Privacy Policy and Terms | User and Driver | Available through Settings. |

## Planned, not currently available

| Feature | Note |
|---|---|
| User order creation | Orders are currently created by a merchant through the web system. |
| Real-time order/Driver tracking | Planned for a future release. |
| Online payment | No payment gateway is currently integrated. |

## Merchant-side functionality

| Feature | Note |
|---|---|
| Delivery estimate | Implemented in the merchant web system; it is not calculated from the User mobile flow. |
| Order creation | Merchant creates the delivery order and identifies its recipient. |

## Confirmed delivery rules

- Driver accounts are created by the merchant; there is no Driver self-registration.
- A Driver may reject an order before acceptance.
- After accepting an order, the Driver cannot cancel it.
- A Driver must complete the current active order before accepting another.
- The first Driver to accept a shared available order receives it.
- A Driver cannot save an address or generate a QR code.

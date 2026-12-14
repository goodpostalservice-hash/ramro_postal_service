# Ramro Postal Service

## Client User Manual

Version 1.0 — Android production application

## 1. Purpose of the application

Ramro Postal Service helps people find an exact house number or address seamlessly. A User can locate a house from the map, search for it, scan its QR code, save it, and navigate to it. A Driver uses merchant-created delivery orders to find pickup and destination addresses, navigate inside the app, and complete deliveries.

The mobile application does not currently allow a User to create a delivery order. Delivery orders are created by a merchant through the web system, where the delivery estimate is also calculated.

### Address types

The application works with two address types:

- **Ramro Postal address:** An address mapped by Ramro Postal Service and identified by a house number.
- **Google address:** A place/address supplied through Google search data.

Search can return both Ramro Postal and Google addresses. On the Home map, zoom in to make Ramro Postal house-number markers visible.

The Home map also supports two direct interactions:

- **Long-press anywhere on the map:** The app requests the address for that location. It returns the Ramro Postal address when available; otherwise it returns the Google address.
- **Tap a visible house-number marker:** The app displays the Ramro house-number details. Choosing directions draws a route polyline between the current location and the selected house.

After **Get direction** displays the route and destination panel, actions depend on the role:

| Action | User | Driver |
|---|:---:|:---:|
| Navigate | Yes | Yes |
| Save address | Yes | No |
| Generate QR | Yes | No |
| Share | Yes | Yes |

Drivers cannot save addresses or generate QR codes.

## 2. Test access

For client review and routine manual testing, use:

| Role | Phone number | Note |
|---|---|---|
| User | `9800000001` | Device and other verification steps are bypassed for testing. |
| Driver | `9800000002` | Device and other verification steps are bypassed for testing. |

These numbers are for testing only. The client may use real phone numbers when testing registration, OTP, and device verification.

## 3. Getting started

1. Open the application. The splash screen appears.
2. Select **User** or **Driver**.
3. Tap **Continue**.
4. Enter the phone number belonging to the selected role.
5. Tap **Continue** to log in.
6. Follow the role-specific authentication flow described below.

To change roles, log out and return to role selection. A role cannot be changed inside an active session.

### User authentication

- If the phone number has a User account, the app checks device verification. A verified device proceeds to the User dashboard. An unverified device completes OTP verification first.
- If the phone number has no User account, the app opens registration/KYC. Enter first name, last name, email, and phone number, verify the OTP, and proceed to the dashboard.
- Registration does not require manual approval.

### Driver authentication

- Driver accounts are created by the merchant; Drivers cannot self-register.
- The Driver enters the registered phone number and completes device verification by OTP when required.
- An unregistered Driver phone number cannot create a Driver account through the app.

## 4. Main navigation

The bottom bar provides Home, Notifications, a role-specific third tab, and More. The center QR action opens the scanner.

| Navigation item | User | Driver |
|---|---|---|
| Home | Map and location tools | Map and location tools |
| Notifications | Messages/updates | Messages/updates |
| Third tab | Saved Addresses | Order History |
| More | User services and account settings | Driver services and account settings |

## 5. User guide

### Find a house number or address

1. Open **Home** and allow location access when requested.
2. To browse Ramro Postal addresses directly on Home, zoom in until the house-number markers become visible.
3. Find a destination from a Ramro house-number marker, search, or a physical QR code. Search supports both Ramro Postal and Google addresses.
4. Select the result and verify whether the displayed house number/address is the intended destination.
5. Navigate to the selected destination when required.

### Look up a location by long-pressing the map

1. Open Home and long-press the required point on the map.
2. Wait for the address lookup.
3. If that point has a Ramro Postal address, review its Ramro address/house information.
4. If no Ramro Postal address exists, review the Google address returned as the fallback.

### Open a Ramro house marker and draw directions

1. Zoom in on Home until Ramro house-number markers appear.
2. Tap the required house number.
3. Review its house-number/address details.
4. Tap **Get direction**.
5. Confirm that a polyline connects the current location to the selected house.
6. As a User, choose **Navigate**, **Save**, **Generate QR**, or **Share**. As a Driver, choose only **Navigate** or **Share**.

If location permission is denied, the map can use its fallback area, but current-location features will be limited.

### Get directions

1. Select the required destination from search, a long-pressed location, or a Ramro house-number marker.
2. Tap **Get direction** or **Navigate**.
3. Confirm that the origin is the current location and the destination is the selected address.
4. Follow the route shown or the platform navigation option provided.

### Save and remove an address

1. Select a location and tap **Save** when that action is available.
2. Confirm the coordinates and address.
3. Select **Home**, **Work**, or **Other**. For Other, enter a custom label such as School or Gym.
4. Save the form.
5. Open the third bottom tab, **Saved Addresses**, to review saved locations.
6. To remove one, choose its delete action and confirm. Cancelling the confirmation keeps the address.

### Generate and manage address QR codes

1. Select a valid location and tap **Generate QR**.
2. Review the address and enter a short location label such as Office, Shop, or Warehouse.
3. To make this the User's default location QR, select **Use “Home” as the label**. The label becomes Home and cannot be edited while selected.
4. Tap **Generate QR**. One token is consumed after successful generation.
5. Open **More → My QR** to see generated QR codes.
6. Tap a QR to preview it or use the available share/location actions.
7. To remove it, tap delete and confirm. QR deletion cannot be undone.

### Default Home QR and Share Your Location

The QR scanner contains **Scan QR code** and **Share Your location** sections. Share Your Location displays the User's default Home QR, address, and location information.

There are two ways to set or change the default Home QR:

1. Generate a QR for a selected map location and enable **Use “Home” as the label**.
2. Open **More → Profile**, edit the **Address** field, search/select a new address, and save the profile. The app generates or synchronizes the Home QR for the newly selected address.

After either action, reopen or refresh **Share Your location** and confirm it displays the new Home QR. Creating the Home QR consumes a token under the normal QR-generation rule; selecting an address without usable coordinates cannot generate it.

### Scan a QR code

1. Tap the center QR scanner action.
2. Allow camera permission.
3. Hold a supported Ramro Postal QR clearly inside the scan area.
4. Review the parsed address and open its location when required.

An unsupported or malformed QR should show an error rather than opening an incorrect location.

### Review pending and received orders

1. Open **More → Order History**.
2. Review pending orders that are expected to be delivered to the User.
3. Review completed orders the User has already received.
4. Use the available status filters when required.
5. Select an order to view its details.

An order appears for the User when the User is its recipient, including while it is pending and after it has been received. Users cannot create orders in the current application. Orders and their delivery estimates are created/calculated by merchants from the web system. User order creation and real-time tracking are planned mobile features.

### Packages and subscriptions

1. Open **More → Available Packages**.
2. Review active plans, price, and included allowance.
3. Select **Subscribe** if you do not have the matching subscription, or **Renew** for the current matching package.
4. Wait for success confirmation; do not repeatedly tap while processing.
5. Open **More → My Subscription** to review status, available tokens, validity, price, and remarks.

### Tokens, subscription, and wallet

- Subscribing to a package provides tokens.
- The Wallet shows the User's available token balance.
- Generating one QR code consumes one token.
- Scanning, saving, sharing, or deleting a QR code does not consume a token.
- When the balance is zero, QR generation is blocked and the User should open Packages/Subscription to obtain tokens.
- No online payment gateway is currently integrated.

### Submit a missing place

1. Open **More → Add missing place**.
2. Complete the requested location and contact information.
3. Submit the request once and wait for confirmation.

The request is submitted so the missing house number can be added to the map.

## 6. Driver guide

### Find and accept available orders

1. Open **More → Available orders**.
2. Review pickup, destination, and order details for pending merchant-created orders.
3. Select an order and tap **Accept order**.
4. The first Driver to accept receives the assignment. The order is no longer available to other Drivers.
5. A Driver must finish the active delivery before accepting another order.

If another driver accepts the same order first, the backend should reject the later attempt and the app will show an error.

### Complete a delivery

1. Open the accepted order from Driver order history/details.
2. When its status is **Accepted**, choose **Navigate to pickup**.
3. At pickup, scan the physical parcel QR when needed to display the pickup/destination house number or address, then tap **Confirm pickup**.
4. When its status is **Picked up**, choose **Navigate to destination**.
5. At delivery, the physical parcel QR may also be scanned to confirm the displayed address. Tap **Mark as completed** after delivery.

The normal progression is:

```text
Pending → Accepted → Picked up → Completed
```

For safety, the app requires fresh server order details before allowing a status update. If cached/stale information is displayed, reconnect and refresh first.

### Reject an order

A Driver may reject or decline an available order before accepting it. After acceptance, the Driver cannot cancel the order and must complete it.

### View earnings

The estimated earning for a parcel is shown in Order Details. Open **More → Earning Dashboard** to review today's earnings and monthly earnings.

## 7. Shared account features

### Notifications

Tap **Notifications** in the bottom bar. The screen displays account messages when available and an empty state when there are none.

### Profile

1. Open **More**.
2. Tap the profile card.
3. Review or edit the supported profile fields/image.
4. To change the default shared location, edit **Address**, search for and select the new location, then save.
5. Wait for profile and Home QR synchronization confirmation before leaving.

### Legal information

Open **More → Settings** to access **Privacy Policy** and **Terms & Conditions**.

### Logout

1. Open **More**.
2. Tap **Logout**.
3. Confirm the dialog.

Local login information is cleared even if the server is offline. Select the correct role again when signing back in.

## 8. Troubleshooting

| Problem | Suggested action |
|---|---|
| Map/current location is unavailable | Enable device Location, grant permission, and retry with internet access. |
| Scanner does not start | Grant Camera permission in device settings and reopen the scanner. |
| Data is marked old/stale | Reconnect to the internet and refresh before performing changes. |
| Order status button is disabled | Refresh the same order detail until current server data loads. |
| Package, wallet, earnings, or legal content does not load | Check the network and use the screen's retry/refresh action. |
| Wrong features are shown | Log out, select the correct role, and use the matching test/account phone. |
| Repeated server error | Record the time, screen, role, and steps, then report it with the client bug-report template. |

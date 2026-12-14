# Client Manual Testing Guide

## Test scope

- Application: Ramro Postal Service
- Platform: Android
- Environment: Production
- Tester: Client representative
- Method: Follow each step, compare the expected result, and mark Pass or Fail.

> Use only approved test data. When testing production, do not create misleading real-world addresses/orders or expose personal information.

## Test accounts

| Role | Phone | Verification |
|---|---|---|
| User | `9800000001` | Bypassed for routine testing |
| Driver | `9800000002` | Bypassed for routine testing |

Real phone numbers may be used to test User registration, OTP, and User/Driver device verification.

## A. Common and authentication tests

| Test | Steps | Expected result | Result |
|---|---|---|---|
| A1 Splash | Open the app. | Splash screen appears, followed by role selection. | ☐ Pass ☐ Fail |
| A2 User test login | Select User; enter `9800000001`; continue. | User dashboard opens without device/OTP verification. | ☐ Pass ☐ Fail |
| A3 Driver test login | Log out; select Driver; enter `9800000002`; continue. | Driver dashboard opens without device/OTP verification. | ☐ Pass ☐ Fail |
| A4 New User registration | Select User; enter a real number with no account; complete first name, last name, email, phone, and OTP. | Account is created without manual approval and User dashboard opens. | ☐ Pass ☐ Fail |
| A5 Existing User new device | Use an existing User account on an unverified device; complete OTP. | Device is verified and User dashboard opens. | ☐ Pass ☐ Fail |
| A6 Driver new device | Use a merchant-created Driver account on an unverified device; complete OTP. | Device is verified and Driver dashboard opens. | ☐ Pass ☐ Fail |
| A7 Unknown Driver | Select Driver and enter a number not registered by a merchant. | Login is rejected; Driver registration is not offered. | ☐ Pass ☐ Fail |
| A8 Change role | Log in, log out, then select the other role. | Role changes only after logout; the correct dashboard opens. | ☐ Pass ☐ Fail |

## B. User tests

| Test | Steps | Expected result | Result |
|---|---|---|---|
| U1 Map zoom | Log in as User; open Home; allow location; observe the map while zoomed out, then zoom in. | Ramro Postal house-number markers become visible after zooming in and do not overcrowd the zoomed-out map. | ☐ Pass ☐ Fail |
| U2 House marker | Zoom in; tap a known Ramro house number. | Correct house-number/address details appear. | ☐ Pass ☐ Fail |
| U3 House directions | From the tapped house details, select Get direction. | A polyline connects the current location to the selected house. | ☐ Pass ☐ Fail |
| U3a User direction actions | After Get direction, inspect the User action panel. | Navigate, Save, Generate QR, and Share are available. | ☐ Pass ☐ Fail |
| U4 Ramro long-press | Long-press a point known to have a Ramro Postal address. | Ramro Postal address/house details are returned. | ☐ Pass ☐ Fail |
| U5 Google fallback | Long-press a point without a Ramro Postal address. | Google address is returned as the fallback. | ☐ Pass ☐ Fail |
| U6 Ramro search | Search for a known Ramro Postal house number and select it. | Correct Ramro Postal address and house-number location open. | ☐ Pass ☐ Fail |
| U7 Google search | Search for a known Google address and select it. | Correct Google address/location opens. | ☐ Pass ☐ Fail |
| U8 Navigate | From each address type, start navigation. | Correct route opens inside the app for both Ramro Postal and Google addresses. | ☐ Pass ☐ Fail |
| U9 Scan QR | Open scanner; grant Camera permission; scan a valid location QR. | Exact house number/address appears and can be opened on the map. | ☐ Pass ☐ Fail |
| U10 Invalid QR | Scan an unrelated or damaged QR. | Clear error appears; no incorrect address opens. | ☐ Pass ☐ Fail |
| U11 Save address | Select a location; tap Save; confirm coordinates/address; select Home, Work, or Other; save. | The labelled address is available under Saved Addresses. Other requires a custom label. | ☐ Pass ☐ Fail |
| U12 Delete saved address | Delete one saved address and confirm. | Only the selected address is removed. | ☐ Pass ☐ Fail |
| U13 Subscribe | Open Packages; select a package; subscribe. | Subscription succeeds and tokens are added. No online checkout is expected. | ☐ Pass ☐ Fail |
| U14 Wallet | Open Wallet after subscribing. | Correct available token balance appears. | ☐ Pass ☐ Fail |
| U15 Generate QR | Note token balance; generate one address QR; reopen Wallet/My QR. | QR appears and token balance decreases by one. | ☐ Pass ☐ Fail |
| U15a Home QR checkbox | Generate a QR with **Use “Home” as the label** selected; open scanner → Share Your location. | Label is Home and the generated QR/address appears as the default shared location. | ☐ Pass ☐ Fail |
| U15b Change Home QR from Profile | Edit Profile; change Address using search; save; reopen Share Your location. | Home QR is generated/synchronized for the new address and becomes the displayed default. | ☐ Pass ☐ Fail |
| U15c Invalid Profile address coordinates | Select an address without usable coordinates, if test data permits, and save. | Profile reports that the QR cannot be generated; no incorrect Home QR replaces the existing one. | ☐ Pass ☐ Fail |
| U16 Zero-token QR | Use an account with zero tokens and attempt QR generation. | Generation is blocked and Packages/Subscription is offered. | ☐ Pass ☐ Fail |
| U17 No charge actions | Note balance; scan, save, share, and delete a QR. | Token balance does not change. | ☐ Pass ☐ Fail |
| U18 Missing place | Open Add missing place; enter a missing house number/location; submit approved test data. | Request is submitted successfully. | ☐ Pass ☐ Fail |
| U19 Pending order history | Arrange a merchant-created pending order for the User; open Order History. | The pending delivery for that recipient appears with correct details/status. | ☐ Pass ☐ Fail |
| U20 Received order history | Complete delivery of an order addressed to the User; reopen Order History. | The received/completed order appears with the correct final details/status. | ☐ Pass ☐ Fail |
| U21 Shared features | Test Notifications, Profile update, Privacy Policy, and Terms. | Each feature loads and valid profile changes persist. | ☐ Pass ☐ Fail |

## C. Driver tests

Coordinate merchant-created test orders before executing these production tests.

Before testing the Driver flow, use the merchant web system to calculate the delivery estimate and create an order with the intended User as recipient. Confirm the estimated earning/order information before making the order available to Drivers.

| Test | Steps | Expected result | Result |
|---|---|---|---|
| D1 Available orders | Log in as Driver; open Available Orders. | Pending orders show pickup, destination, and order details. | ☐ Pass ☐ Fail |
| D2 Estimated earning | Open an available order's details. | Estimated earning for that parcel appears. | ☐ Pass ☐ Fail |
| D3 Reject before acceptance | Decline/reject an available order before accepting. | Driver is not assigned and may choose another order. | ☐ Pass ☐ Fail |
| D4 First acceptance wins | Make the same order visible to two test Drivers; accept from one, then try the other. | First Driver receives it; second cannot accept it. | ☐ Pass ☐ Fail |
| D5 One active order | Accept an order, then attempt to accept another. | Second acceptance is blocked until the active order is completed. | ☐ Pass ☐ Fail |
| D6 Pickup navigation | Open accepted order; select navigation to pickup. | Correct pickup route opens inside the app. | ☐ Pass ☐ Fail |
| D6a Driver direction actions | After Get direction, inspect the Driver action panel. | Only Navigate and Share appear; Save and Generate QR are absent. | ☐ Pass ☐ Fail |
| D7 Parcel QR | Scan the physical parcel QR at pickup/delivery. | Correct pickup/destination house number or address appears; status is not changed by scanning alone. | ☐ Pass ☐ Fail |
| D8 Confirm pickup | Confirm pickup for the accepted order. | Status changes from Accepted to Picked Up. | ☐ Pass ☐ Fail |
| D9 Destination navigation | Start navigation after pickup. | Correct destination route opens inside the app. | ☐ Pass ☐ Fail |
| D10 Complete | Mark the delivered parcel as completed. | Status changes to Completed and order enters history. | ☐ Pass ☐ Fail |
| D11 No cancellation | After accepting an order, inspect available actions. | No reject/cancel action is available. | ☐ Pass ☐ Fail |
| D12 Earnings | Open Earning Dashboard after completion. | Today's and monthly earnings reflect backend delivery data. | ☐ Pass ☐ Fail |
| D13 Shared features | Test Notifications, Profile update, Privacy Policy, and Terms. | Each feature loads and valid profile changes persist. | ☐ Pass ☐ Fail |

## D. Permission and reliability tests

| Test | Steps | Expected result | Result |
|---|---|---|---|
| R1 Location denied | Deny Location permission and open Home. | App remains stable and explains/handles unavailable current location. | ☐ Pass ☐ Fail |
| R2 Camera denied | Deny Camera permission and open scanner. | App remains stable and explains that permission is required. | ☐ Pass ☐ Fail |
| R3 Network unavailable | Disable network and open a data-dependent screen. | Clear offline/error state appears; app does not freeze or crash. | ☐ Pass ☐ Fail |
| R4 Duplicate tap | Repeatedly tap Subscribe, Generate QR, Accept, or status update while loading. | Only one action/request is completed. | ☐ Pass ☐ Fail |
| R5 Relaunch | Close and reopen while logged in. | Correct role/session is restored without another account's data. | ☐ Pass ☐ Fail |

## Completion record

- Client tester: ______________________________
- Test date: _________________________________
- App version/build: _________________________
- Android device/OS: _________________________
- Passed: ______  Failed: ______  Blocked: ______
- Overall decision: ☐ Accepted ☐ Accepted with issues ☐ Rejected
- Comments: ______________________________________________________________

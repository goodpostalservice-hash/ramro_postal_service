House-number map research and implementation review — 8 September 2026

Implementation update: the Google Maps improvements described in [house-number rendering implementation](house-number-rendering-implementation.md) are now implemented. The findings below describe the reviewed baseline and architectural options; the native symbol/vector-tile migration remains a separate backend and renderer project.

Updated recommendation after clarification: the user already has a large house-number dataset and requires smooth appearance/disappearance without abrupt popping. For that target, prefer a native symbol layer backed by spatial vector tiles. Improving Google Maps markers remains the incremental option if retaining that basemap is a constraint. Dataset size alone does not force migration; the decisive factors are visible density, transition control, and device profiling. See the follow-up design below.

This review inspected the working-tree implementation, its home/search integration, request/response models, storage, and locked dependencies. It did not call the authenticated address endpoint or run the mobile app. Findings below distinguish code defects and risks from proposed design settings. The browser could not open the interactive US Google Maps view; Google's exact consumer-map thresholds, label selection, and animation were not observed or reverse-engineered.

**What the reference behavior means**

The requested experience needs address coordinates, zoom-dependent visibility, overlap avoidance, stable selection while moving, and readable labels. Google documents zoom-level styling, but says styles only apply where a feature is already visible. Styling therefore cannot supply missing address records. These documents do not establish a universal consumer Google Maps house-number zoom threshold. [Google zoom-level styling](https://developers.google.com/maps/documentation/javascript/cloud-customization/zoom-levels).

Google documents collision priorities for advanced markers on Android and iOS. These are tools for implementing similar behavior with your own addresses, not documentation of the consumer app's internal house-number layer. [Android collision behavior](https://developers.google.com/maps/documentation/android-sdk/advanced-markers/collision-behavior), [iOS collision behavior](https://developers.google.com/maps/documentation/ios-sdk/advanced-markers/collision-behavior).

Reverse geocoding takes a coordinate and returns matching address information. It is not a viewport enumeration endpoint for every house. Repeated coordinate lookups are therefore a poor architecture for this feature. Use a spatial address dataset behind the existing backend. [Google reverse geocoding](https://developers.google.com/maps/documentation/geocoding/guides-v3/requests-reverse-geocoding).

**Current implementation**

`lib/features/home/presentation/pages/home_map_screen.dart:256` creates GoogleMap and combines house markers with location markers. Camera events delegate through HomeController to HouseMarkerController. The house-number behavior belongs primarily in that controller, rather than the page.

Useful foundations already exist: fetch/render separation, a 350 ms idle debounce, a radius buffer, single-flight network fetching with a pending refresh, 30-minute memory/disk cache expiry, caching of valid empty results, icon reuse, bounded concurrent icon generation, stable marker IDs when backend IDs are valid, and tap/highlight integration.

| Area | Evidence in HouseMarkerController | Effect and recommendation |
| --- | --- | --- |
| Visibility | Lines 36–38, 215–225: fetch at 17, display at 20, hide below 20, show after idle work | Abrupt threshold and delayed reveal. Try earlier visibility with density control; use separate show/hide thresholds to avoid flicker. |
| Address identity | Lines 149–177: nearest house within 50 m can receive the search result's forced label | Can put the searched number on a different building. Match a stable address/building ID. If unmatched, preserve a separate search pin at its supplied coordinates. |
| Render races | Lines 387–423: checks before awaiting icons, none before merging | Zoom-out can clear markers while an older batch later restores them. Old viewport or highlight work can also commit late. Snapshot render inputs and check generation, map identity, disposal, and visibility before committing. |
| Old markers | Lines 388–394 and 481–489 return for empty input and merge into the previous set | Empty results do not themselves remove prior labels; obsolete records/highlights can persist. Reconcile a complete current candidate set, including removals and valid empty results. |
| Cleanup | Lines 290–301 return on cache hits; cleanup is scheduled only after network results at 327–335 | Cached-area browsing bypasses new cleanup and can retain offscreen markers. An older delayed cleanup can also operate on a newer cached view. Cull against the latest viewport on every render. |
| Label overlap | Lines 405–419: ordinary bitmap Marker without collision selection | Labels can cover each other. Apply native collision management or select nonoverlapping screen rectangles before rendering. |
| Density | Lines 323 and 628–634: first 30 records at zoom 20 and 20 at 21 | API ordering decides what survives; the cap applies to one response, not the merged set. Select visible candidates first, then prioritize, collide, and apply a measured safety budget. |
| Cache reuse | Lines 614–625: rounded center plus zoom is the key | Small pans create new entries despite overlapping requests. Zoom-17 prefetch does not directly serve zoom-20 entries. Cache complete geographic cells or validated coverage bounds and filter locally. |
| Coverage | Lines 304–325: buffered circular fetch followed by truncation before caching | A cached entry is only a subset, not proof that its geographic area is completely loaded. Preserve completeness, pagination, version, and bounds metadata. |
| Labels | Lines 473–478: subzone plus house number | Longer labels take more space. Use the house number alone if the subzone is contextual; preserve the prefix if it is part of the actual posted identifier. Put full context in the details panel. |
| Bitmap quality | Lines 515–559: 10–11 font size at visible zoom, rasterized without explicit device density | Small text may blur when scaled on dense displays. Render at device pixel ratio with explicit logical dimensions; measure Latin and Devanagari labels on phones. |

Additional implementation details to resolve:

- The screen starts at zoom 17, but HomeController initializes its observable zoom to 15. Synchronize with the actual map zoom before the initial fetch.
- `_houseLimit` reads live zoom after the network wait. Capture request/render inputs rather than mixing an old request with new camera state.
- `onCameraMove` does not cancel an already scheduled idle timer when a new gesture starts. Cancel pending fetch scheduling on movement and reschedule when idle; allow useful in-flight data to finish caching while preventing stale display commits.
- Memory/icon cache hits do not refresh insertion order, so these are not true least-recently-used caches. A 150-icon limit needs measurement once density increases.
- Highlight changes rebuild all current icons and unnecessarily invalidate reusable normal/highlight variants. Update only affected marker states where possible and deduplicate in-flight icon requests.
- Release the Picture and TextPainter as well as the image during bitmap generation. A semaphore limits concurrency; it does not move Dart painting work off the UI isolate.
- In `map_data_response.dart:49`, bounds fields are typed `Null`; a backend returning real bounds would fail parsing. Coordinate and number fields also directly assume strings. Validate finite coordinate ranges, normalize numeric/string input, and require non-null unique IDs before rendering.
- Avoid an error snackbar on every failed pan. Keep valid cached data available with a quiet layer-level retry/connection state.

**Recommended rendering and data flow**

1. Keep validated address records separate from rendered markers. Use stable IDs, original house-number strings, address context, label coordinates, and (where available) entrance coordinates, source, verification status, and update time. A delivery entrance can differ from the best building-label position.
2. On camera movement, update visibility cheaply and invalidate outdated display work. Keep existing valid labels anchored during pans. Do not fetch or regenerate every bitmap on every camera event.
3. Render cached data promptly when the display threshold is crossed. Debounce fetching independently, initially around 200–350 ms after idle. Fetch only missing buffered coverage and coalesce duplicate requests.
4. Query the usable viewport plus a buffer; the usable area must account for the search bar, bottom panel, and controls. Bounds fields already exist in MapDataRequest, but backend support, radius units, ordering, and result completeness need confirmation.
5. Rank candidates consistently: selected destination first, then reliable records, then already visible records, then a stable tie-breaker. Resolve collisions and apply a measured display budget. Never force every number in a dense cluster to be visible.
6. Reconcile by ID, removing obsolete markers. Cache offscreen records separately. Empty complete responses must clear the corresponding area; failed or incomplete responses must not masquerade as complete emptiness.
7. Accept network results into their geographic cache even if the user moved away, but only display results consistent with the latest viewport, selection, map instance, and zoom state.

Suggested starting settings, not verified Google settings:

| State | Proposed behavior |
| --- | --- |
| Zoom below about 17 | Ordinary house labels hidden; selected destination remains identifiable. |
| Around 17–18 | Prefetch nearby coverage without cluttering the map. |
| Around 18.5–19 | Show a collision-filtered subset where there is room. |
| Around 19–21 | Show additional labels as spacing permits; do not guarantee every record. |
| Near the visibility boundary | Example: show at 18.7, hide below 18.4. Tune to density and device. |

Start visual evaluation around 11–13 logical pixels with a subtle halo or compact background and a stronger selected state. Avoid scaling text proportionally with geographic zoom. Preserve original suffixes, separators, and leading zeroes; provide a readable Nepali/Latin presentation according to user preference. Do not make a tiny raster label the only accessible way to select an address: keep search and the details panel available.

**Technology choice**

| Option | Fit | Tradeoff |
| --- | --- | --- |
| Google Maps with current markers and app-managed collision filtering | Small incremental change with existing dependency | App must handle placement, density, stability, and projection carefully. Filtering your own markers cannot fully coordinate with Google's internal basemap labels. |
| Google Maps with advanced markers | Preferred prototype for this app after correctness fixes | Requires compatible Flutter/native SDKs, map IDs and renderer support; verify custom bitmap behavior and both platforms. Still needs geographic filtering, fetching, and caching. |
| Mapbox source plus symbol layer, later backed by vector tiles | Strong architectural fit for a dense address-map product | Larger home-map migration, style/service decisions, and integration testing. Choose based on profiling and desired control. |
| Google Maps raster TileOverlay containing numbers | Possible for mostly static labels | Labels are baked into images; rotation, smooth text scaling, cross-tile placement, and individual hit testing need extra work. Less suitable for this interactive feature. |

The app locks `google_maps_flutter` 2.13.1. Its public map widget does not expose the newer advanced-marker setup. The official changelog says 2.15.0 introduced advanced-marker support and raised the minimum to Flutter 3.38 / Dart 3.10; 2.17.0 fixed missing related re-exports. Select a compatible release after checking the installed SDK and native requirements rather than copying a current example into the existing lockfile. [Flutter plugin changelog](https://pub.dev/packages/google_maps_flutter/changelog).

For the advanced-marker prototype, ordinary houses should use optional collision behavior and the selected destination should receive higher priority. Current Flutter exposes `markerType` and `mapId`. Migrate the full marker collection consistently, including location/route markers, and test selection changes and fallback behavior. Android's native setup requires a map ID and supported renderer; native capability APIs must be checked against what the chosen Flutter release exposes. [Flutter GoogleMap API](https://pub.dev/documentation/google_maps_flutter/latest/google_maps_flutter/GoogleMap-class.html), [Android advanced-marker setup](https://developers.google.com/maps/documentation/android-sdk/advanced-markers/start).

Mapbox supports geographic sources and styled layers directly, including GeoJSON/vector sources and symbol layers. A house-number symbol layer can use a number property for text, zoom-based styling, overlap controls, and a selected feature layer. At scale, fetch spatial tiles rather than loading a national GeoJSON into memory. This is an architectural recommendation, not a measured speed comparison for this app. The existing navigation plugin does not already provide this renderer to HomeMapScreen. [Mapbox Flutter layers](https://docs.mapbox.com/flutter/maps/guides/styles/work-with-layers/), [Mapbox symbol style specification](https://docs.mapbox.com/style-spec/reference/layers/#symbol).

**Nepal address data**

Lalitpur's official municipal website links a “Metric Addressing System” for finding house numbers. A separate LMC house-search interface provides examples including house number and road, and cautions that Google/OSM road names can differ from current LMC metric road names. These are concrete leads for a municipal data partnership; their existence does not establish a public bulk API or permission to redistribute the database. Request an authorized export/API, coverage details, update process, and reuse terms. [Lalitpur municipal website](https://lalitpurmun.gov.np/node/), [LMC house-search interface](https://geonep.com.np/LMC/).

OpenStreetMap provides the `addr:housenumber` tag on mapped address features. Buildings without that tag are not evidence of a known house number. This research did not measure tagged-address completeness in Nepal; inspect actual pilot-area coverage before choosing it as a source. OSM data has attribution and ODbL requirements. [House-number tagging](https://wiki.openstreetmap.org/wiki/Key:addr:housenumber), [OSM copyright and license](https://www.openstreetmap.org/copyright).

If the current backend contains Ramro-assigned postal identifiers, preserve that distinction from municipal house numbers. A good pilot uses verified records from one dense neighborhood and one less dense area, with a correction workflow for missing or misplaced addresses. Unknown numbers should remain unknown rather than being inferred from nearby buildings.

**Information that would resolve the remaining uncertainty**

- Reference: a Google Maps share link to a US residential block, three screenshots at progressively closer zoom, and ideally a 15–30 second zoom-in/zoom-out/pan recording. Include platform, map type, and whether navigation is active. These can be attached in chat or saved in the workspace with their paths supplied.
- Current app: the same sequence in a representative Nepal neighborhood, plus phone model/platform. It would show actual overlap, lag, text size, and label anchoring.
- Backend: a sanitized real request/response for the same area at zoom 17, 19, 20, and 21. Include count, bounds, ordering, limits/pagination, radius units, and whether coordinates represent buildings or entrances. No tokens or resident contact details are needed.
- Semantics: examples of `house_num`, `sub_zone`, and the physically posted identifier, with whether the source is municipal, Ramro-assigned, or user-submitted.

**Validation before rollout**

Test rapid zoom out while icons are generating, an old response arriving after a new pan, empty areas, browsing cached areas repeatedly, selection during refresh, incorrect nearby search matches, invalid records, rotation/tilt, map-type changes, and leaving the screen during loading. These cases directly target the observed implementation risks.

Profile a physical lower-end Android device and a representative iPhone using dense and sparse samples, including 100/500/1,000 candidate records where realistic. These are workload samples, not proposed visible-marker limits. Track missed frames, time from camera idle to stable labels, network calls and bytes per pan, cache hit rate, and retained markers/memory after repeated browsing. Derive the display budget and debounce from those results. No performance measurements or mobile-runtime verification were performed as part of this review.

**Follow-up: large dataset and smooth transitions**

The app already consumes its own address dataset. Additional address collection is not needed for this design. The available source describes the request and expected response; it does not include a live map-response fixture or backend implementation, so backend ordering, completeness, spatial indexes, and actual response sizes remain unverified.

The current authenticated GET endpoint ends in `/map`. HouseMarkerController supplies `zoom_level`, `latitude`, `longitude`, and `radius`; the radius is calculated in kilometres as 1.5 times the center-to-northeast distance. The request model also serializes north/east/west/south, but the caller leaves them null. The response model expects `success`, `zoom_level`, `user_location`, `map_bounds`, `count`, and address records in `data`.

The repository/use case passes the response through. The rendering controller uses `data` without reconciling count/bounds/completeness, then truncates it locally. This happens after network transfer and model parsing, so the cap cannot reduce downloaded bytes or parsing work. It also caches the truncated subset. Changing the cap alone cannot make this a complete, scalable spatial-data pipeline.

The present appearance sequence is camera idle → 350 ms debounce → cache/network → bitmap generation → full-opacity marker update. On zoom-out below 20 it immediately clears markers. Both are explicit discontinuities. Separately, font size changes at integer zooms, delayed cleanup removes markers, and stale asynchronous work can repopulate them. Each cause must be addressed.

The preferred production flow is spatially indexed address storage → bounded vector-tile service/cache → native map source → persistent house-number symbol layer. Use the existing address IDs and numbers. Include only map-essential properties in tiles; retrieve full details on selection through an existing suitable endpoint or a proposed details endpoint. A proposed route is `/map/tiles/{z}/{x}/{y}.mvt`; this route is not implemented in the app. If the backend uses PostgreSQL/PostGIS, ST_AsMVT and ST_TileEnvelope are available building blocks. Other backends can publish prebuilt tiles or use a dedicated tile service. [PostGIS MVT generation](https://postgis.net/docs/manual-3.0/ST_AsMVT.html), [tile envelopes and buffers](https://postgis.net/docs/ST_TileEnvelope.html).

Tile design needs deterministic IDs/positions/label strings across tile levels, sufficient edge buffers, explicit source zoom limits, and no silent truncation of dense tiles. Choose a source maximum zoom based on density and coordinate precision; reuse those tiles at higher display zooms where appropriate. If lower tile levels omit addresses, introduce additional detail consistently rather than replacing each viewport with a differently ordered first-N subset. Cache by dataset version and tile coordinates; preserve authorization boundaries for this currently authenticated data.

Keep the native source and layer alive during camera movement. Do not recreate them on each idle event or map update. For a pilot before tile service work, convert a bounded cached neighborhood response into one persistent GeoJSON source and update it only when coverage changes. Never load the full national dataset as a single GeoJSON. Mapbox documents server tiling as a scaling option for large GeoJSON workloads; its cited guide concerns GL JS, while actual Flutter performance must be measured separately. [Large GeoJSON guidance](https://docs.mapbox.com/help/troubleshooting/working-with-large-geojson-data/).

There are two separate kinds of fading:

- Zoom fade: continuously vary the text's opacity across a zoom interval. Example design: transparent at 19.2, fully opaque at 20.0, following the same curve in reverse when zooming out. Keep the layer eligible below the fade interval so minZoom/visibility does not cut off a nonzero opacity.
- Arrival/placement fade: labels loaded late, or newly allowed by collision placement, must also transition in. A zoom-opacity expression alone cannot prevent a newly loaded label at zoom 20 from appearing at full opacity. Verify the selected native SDK's symbol placement and tile-change fading on Android/iOS; style paint transitions and collision fading are different mechanisms.

Example Mapbox paint expression:

```json
"text-opacity": ["interpolate", ["linear"], ["zoom"], 19.2, 0, 20.0, 1]
```

This is a proposed configuration, not Google's threshold. Mapbox evaluates camera expressions on paint properties at fractional zoom changes, which suits continuous opacity. Its documentation distinguishes this from integer-zoom evaluation of layout expressions. Flutter's SymbolLayer exposes text opacity expressions, text fields, anchors, padding, and overlap controls. [Mapbox expression evaluation](https://docs.mapbox.com/style-spec/reference/expressions/), [Flutter SymbolLayer](https://pub.dev/documentation/mapbox_maps_flutter/latest/mapbox_maps_flutter/SymbolLayer-class.html).

Keep text size approximately constant in logical pixels during the reveal interval. Use stable building anchors and overlap avoidance; frequent re-ranking by distance to the moving camera can make labels alternate. Use a separate selected-address layer or marker so selection does not rebuild all ordinary labels. Test matching across tile edges and zoom levels; stable IDs are necessary for data reconciliation but do not alone guarantee the renderer's cross-tile symbol matching.

For time-based arrival/removal fades, start evaluation around 150–250 ms. Reverse an interrupted transition from its current opacity rather than restarting it at zero or one. These are proposed UX targets, not verified Flutter SDK configuration names. Rapid camera jumps can cross the zoom interval in very few frames; evaluate them independently from slow pinching. A fade cannot show data before it arrives, but late data should enter gently without clearing existing valid labels.

If Google Maps must remain, retain the current geographical marker anchoring but redesign the layer controller: complete bounded coverage cache, stable candidate set, bitmap preparation before reveal, generation guards, collision selection, and explicit entering/visible/exiting states. Reuse icons with a stable text size. Update alpha for affected markers and remove them only after they become invisible; zooming back in must reverse the fade. Flutter opacity around the entire GoogleMap would fade the basemap too. The installed Google Maps plugin sends marker updates over a platform channel, so animating many marker alphas must be benchmarked and updates coalesced. Advanced-marker collision control helps overlap but does not itself provide the complete lifecycle above.

Acceptance criteria: no full-opacity batch insertion; no visible clear-and-repopulate cycle; no resurrection after zoom-out; no repeated disappearance at cached tile boundaries; no integer-zoom icon-size jump; no whole-layer restart when selecting an address. Measure these using frame recordings on physical devices, with slow pinches, rapid reversals, fast pans, delayed network responses, and cached/offline views. A renderer migration is not a guarantee against loading or frame-time artifacts; the acceptance checks establish whether the implementation meets the requested experience.

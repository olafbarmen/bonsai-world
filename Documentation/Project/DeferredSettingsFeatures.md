# Deferred Settings & related UI (hidden)

**Date:** 2026-10-21 (updated same day — Knowledge / Field Home)  
**Decision:** B1 — hide hollow or Mac-unshipped UI until it has real behaviour / ships on Mac. Do not delete models or routes; restore from this list.

Mac is source of truth. Settings hides match on Mac and iPhone. Knowledge Home on iPhone matches the Mac Knowledge sidebar.

## Hidden from Settings

| Item | Was | Why deferred | Restore when |
|------|-----|--------------|--------------|
| **Experience** | Settings → Preferences → Experience (Essentials / Practice / Complete + planning matrix) | Does not gate sidebar/menus; matrix is planning-only and not persisted | Edition actually hides/shows shipped modules (`ExperienceCapability` wired) |
| **Social** | Settings → Preferences → Social | Local prep only; no network sharing | Network share ships, or grower-facing “local only” product is intentional |
| **Language** | User Profile → General | Stored for future localization; does not change UI strings | App localization / `AppLanguage` applied at launch |
| **Date Format** | Regional → Calendar | Written to UserDefaults; formatters ignore it | Date display uses `AppDateFormat` |
| **Time Format** | Regional → Calendar | Same | Time display uses `AppTimeFormat` |
| **First Day of Week** | Regional → Calendar | Same | Calendars use `FirstDayOfWeek` |
| **Care reminders** toggle | Notifications → Care | `@AppStorage` write-only; delivery ignores it | Care notification pipeline reads the key |
| **Task due notices** toggle | Notifications → Care | Same | Same |
| **Weather alerts** toggle | Notifications → Care | Same | Weather alerts implemented + key read |
| **Nursery check reminders** toggle | Notifications → Nursery | Same | Nursery notification pipeline reads the key |

## Hidden outside Settings (same decision)

| Item | Was | Why deferred | Restore when |
|------|-----|--------------|--------------|
| **Tree Social share card** | Tree Overview / detail | Depends on Social Settings; preference-only | Social Settings restored |
| **Sidebar Experience subtitle** | Under app name (“Complete” etc.) | Implies edition changes the product | Experience gating ships |

## Hidden from iPhone Home → Knowledge (Mac sidebar parity)

Mac ships only five Knowledge destinations. iPhone listed extras that are empty shelves or Handbook-only on Mac.

| Item | Was | Why deferred | Restore when |
|------|-----|--------------|--------------|
| **Quick Guides** | Home → Knowledge | Empty resource shelf; Mac route `isShippedInNavigation = false` | Content exists and Mac ships the sidebar row |
| **Video Tutorials** | Home → Knowledge | Same | Same |
| **Courses** | Home → Knowledge | Same | Same |
| **FAQ** | Home → Knowledge | Same | Same |
| **External Links** | Home → Knowledge | Same | Same |
| **Pots & Containers** | Home → Knowledge top-level | Mac opens this only inside Handbook | Grower needs a Mac-parity Knowledge row (unlikely — prefer Handbook) |
| **Soil & Substrate** | Home → Knowledge top-level | Same | Same |

**iPhone Knowledge kept (Mac match):** Bonsai Handbook, Care Calendar, Species Library, Fertilizer Guides, Seed Stratification.

Routes remain: `MobileRoute.knowledgeShelf(…)`, `handbookChapter(.potGuidelines)`, `handbookChapter(.soilGuides)` — only Home list rows are hidden.

## Hidden from iPhone Home (was Field)

Home worlds now mirror Mac modules (Garden / Care / Nursery / Yamadori / Inventory / Media / Knowledge). Places folded into Garden.

| Item | Was | Why deferred | Restore when |
|------|-----|--------------|--------------|
| **Work** | Field → Work | Mac Workshop → Work is not shipped in navigation | Mac ships Work / Workshop |

## Kept visible (works or honest utility)

- Regional: Currency, Measurement System, Temperature Unit  
- Appearance (theme)  
- Notifications: Winter / Spring / Greenhouse dates, frost threshold, fertilizer bag weeks; iPhone also **Today Tasks at 07:00**  
- Reference Data, Pot Brands & Makers, Seed Stratification  
- Library Management, Getting Started  
- User Profile: Name, Email, Photo (Mac), Gardens  

## Code still present (do not delete casually)

Prefs and types remain so library / UserDefaults stay compatible:

- `ExperienceEdition`, `ExperienceEditionSettingsView`, `ExperiencePlanningRow`  
- `SocialSettingsView`, `SocialShareLevel`, `TreeSocialShareCard`, `isSocialEnabled`  
- `AppLanguage`, `AppDateFormat`, `AppTimeFormat`, `FirstDayOfWeek`  
- Notification `@AppStorage` keys `bonsai.notifications.*`  
- Mobile mirrors: `MobileExperienceSettingsView`, `MobileSocialSettingsView`, calendar/language prefs on `MobileRegionalPreferences`  

Routing for `.experience` / `.social` Settings panes may still exist; they are simply not listed in the Settings sidebar/list.

## Care on iPhone (2026-10-21 parity pass)

Mobile Care now mirrors Mac page structure (Watering / Fertilizing / Placement / Winter / Spring + More: Repotting, Health, Seasonal) with month/year due horizons, Recent Work, Add Task / Register, fertilizer bags, Winter/Spring checklists, health Set Status, Water All Due.

Still Mac-only / deferred for a later pass:

| Item | Notes |
|------|--------|
| Care → Today page | Mac hides it (Tasks owns the day); mobile follows Mac picker |

**Shipped 2026-10-22:** Care → Fertilizing **Guidance**; Care → Spring **Greenhouse spring check** (+ Location Setting on Edit Location).

## How to bring an item back

1. Re-add the row in the Mac Settings / sidebar (if applicable) **and** the matching iPhone list (`MobileSettingsView` / `MobileHomeView`).  
2. Wire real behaviour (or ship content) before or in the same change.  
3. Strike the row from this table and note the date in a short changelog line here.

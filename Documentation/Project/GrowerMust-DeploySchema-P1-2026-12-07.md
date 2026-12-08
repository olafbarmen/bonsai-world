# Grower Must — Deploy Schema + P1 proof (7 des 2026)

Agent cannot do these. Same iCloud account on Mac Debug and TestFlight/iPhone.

## 1. Deploy Schema (Production)

1. Open [CloudKit Console](https://icloud.developer.apple.com/dashboard) → container for **Bonsai World**.
2. **Schema** → Development: confirm these record types exist (each with `payload`, `modifiedAt`, `deleted` as used by the app):

| Type | Notes |
|------|--------|
| BWTree | early P1 |
| BWImage / BWImagePreview | early P1 |
| BWGarden / BWLocation | gardens + map |
| BWTreeProject | Projects |
| BWCareTask / BWCareSchedule | Tasks |
| BWWorkRecord | Work |
| BWCollection | Collections |
| BWPot | Pots |
| BWYamadori / BWYamadoriFind | Yamadori |
| BWSeedBatch | Seeds |
| BWNurseryProject | Nursery cuttings / air layers |
| **BWJournalEntry** | Journal (Should overnight) |
| **BWSoilStock** | Soil stock (Should overnight) |

3. **Deploy Schema to Production** (Development → Production). TestFlight uses Production.

## 2. P1 two-device proof

On **Mac** and **iPhone** (same iCloud, sync on):

| Check | Mac does | Confirm on other device |
|-------|----------|-------------------------|
| Tree | Edit nickname or note | Same change appears |
| Pot | Add / edit pot | Same |
| Seed | Edit Seed Batch | Same |
| Journal | Add / edit journal line | Same |
| Soil | Edit soil stock qty | Same |

Optional extras: Garden pin, Project title, Task due date.

**Pass:** change on A within a short wait on B (foreground app / pull).  
**Fail:** note which type + which direction (Mac→Phone or Phone→Mac).

## 3. After proof

Tell the agent pass/fail per row. Sync P2 stays locked until P1 is green.

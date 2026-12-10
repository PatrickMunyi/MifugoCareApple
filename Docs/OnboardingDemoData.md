# MifugoCare v3.4 — Demo Farm Data Report

**Purpose:** seed the onboarding practice ground. A farmer picks species + activity + size band; the app loads a matching, already mid-journey demo farm containing the four mandatory practices.
**Status:** proposal for sign-off. No code written yet.
**Scope:** demo store only (`DemoDataStore`). Nothing here touches real farm data, CloudKit, or badges.

---

## 1. Scenario catalogue

Six onboarding paths (five primary species, chicken split by activity) × three size bands. Commercial bands load a **medium farm fallback**, prefilled with the farmer's chosen species/activity.

| ID | Species | Activity | Small demo | Upcoming demo | Commercial fallback |
|----|---------|----------|------------|---------------|---------------------|
| D | Cattle | Dairy | D1 · 3 cows + 1 calf | D2 · 6 cows + 2 heifers | D3 · 12-cow medium farm |
| B | Chicken | Broiler (meat) | B1 · 6 birds (flock 120) | B2 · 8 birds (flock 400) | B3 · 8 birds (flock 800) |
| L | Chicken | Layer (eggs) | L1 · 6 hens (flock 120) | L2 · 8 hens (flock 400) | L3 · 8 hens (flock 800) |
| P | Pig | Grow-out | P1 · 3 pigs | P2 · 6 pigs | P3 · 8-pig medium farm |
| G | Goat | Dairy or meat | G1 · 4 goats | G2 · 6 goats | G3 · 12-goat medium farm |
| S | Sheep | Meat or wool | S1 · 4 sheep | S2 · 6 sheep | S3 · 12-sheep medium farm |

**Demo start points** (fixed by the plan): cattle day 90/305; broiler day 21/42; layer day 28 of lay; pig day 60/150–180; goat and sheep day 45/150.

**Size-band assumption to confirm:** the plan gives livestock counts only for cattle, chickens and pigs. Proposed goat/sheep bands: small 1–10, upcoming 11–50, commercial 51+.

---

## 2. Canonical seed — D1 (cattle, dairy, small)

### Animals

| Name | Breed | Stage | Location | Age / note | Baseline |
|------|-------|-------|----------|------------|----------|
| Daisy | Friesian | production | Shed A | 4 yrs, day 90 of lactation | 453.5 kg |
| Bella | Jersey | production | Shed A | 3 yrs | 382.0 kg |
| Rose | Ayrshire | production | Shed B | 2 yrs | 401.0 kg |
| Calf 01 | Friesian cross | growth | Calf pen | 3 months | 78.0 kg |

### Tasks (the four practices are guaranteed)

| Task | Type | Animal | When | State |
|------|------|--------|------|-------|
| Morning feeding | feeding · 3 kg dairy meal | Daisy | today 07:30 | pending |
| Fast Check / baseline | weighing · weight + BCS + optional photo | Daisy | today 09:00 | pending |
| Lameness check (1–5) | welfare | Daisy | today 10:00 | pending |
| FMD vaccination | vaccination · 1 dose | Daisy, Bella | +3 days | future |
| AM/PM milking | milking | Daisy, Bella, Rose | today | completed / future |
| Deworming | treatment | Calf 01 | −2 days | completed |

### Supplies (KES, indicative)

| Supply | Category | Stock | Reorder | State | Role |
|--------|----------|-------|---------|-------|------|
| Maize Hay | feed | 200 kg | 50 | green | stable feed |
| Dairy Meal | feed | 28 kg | 25 | yellow | **restock trigger** after 3 kg fed |
| Calf Starter | feed | 6 kg | 10 | red | low-stock card |
| Ivermectin | medicine | 10 doses | 5 | green | non-feed green |
| FMD Vaccine | medicine | 8 doses | 3 | green | deducts during Practice 4 |

### Records

- 30 days of milk: Daisy 12.5 L AM / 9 L PM, Bella 8 / 6, Rose 10 / 7.5, ±1.5 L variance.
- 7 monthly weights per production animal; 7 for Calf 01.
- 30 days of supply usage (dairy meal 9 kg/day, hay 15 kg/day) and one restock of hay.
- One completed welfare note and one completed deworming for history.

---

## 3. Canonical seed — B1 (broiler, small)

**Animals:** 6 named birds representing a 120-bird flock — Rainbow Rooster, day 21, 0.95 kg average, house "Brooder 1". Weekly weights: day 7 0.18 kg, day 14 0.45 kg, day 21 0.95 kg.

**Tasks:** grower feeding (12 kg), Fast Check (weigh 5 birds), footpad dermatitis check, Newcastle vaccination due day 28, daily cleaning.

**Supplies:** Starter mash 40/20 green; **Grower mash 22/25 red → restock during feeding**; Finisher 50/20 green; Newcastle vaccine 10/5 green (dose deducted); vitamins 1 L/2 red.

**Records:** three weekly weight records, 21 days of feed usage, one mortality note.

**Layer L1 differs:** layers mash, beak trimming, feather-cover/vent check, egg-count placeholder is **not represented in the model today** (see gaps).

---

## 4. Compact seeds for the remaining paths

| ID | Animals (seed) | Welfare task | Vaccination | Restock trigger |
|----|----------------|--------------|-------------|-----------------|
| P1 | 1 sow + 2 growers, Large White, day 60 | tail-biting & enrichment | CSF, +5 days | grower meal |
| G1 | 2 does + 2 kids, Galla, day 45 | hoof trim / FAMACHA | PPR, +4 days | mineral block |
| S1 | 4 ewes, Dorper, day 45 | fleece & skin check | PPR, +4 days | acaricide |
| D2 | 6 cows + 2 heifers | lameness | FMD | dairy meal |
| B2/L2 | 8 birds, flock 400 | footpad / feather | Newcastle | grower/layers mash |
| P2 | 6 pigs | tail-biting | CSF | grower meal |
| G2/S2 | 6 animals | hoof / fleece | PPR | mineral block |
| D3/B3/L3/P3/G3/S3 | medium farm, same species/activity, prefill counts from the farmer's earlier answers | one of each | one due | one |

Every seed carries: one green feed, one yellow feed, one red feed, one green non-feed; exactly one restock prompt; four practice tasks; some completed history; no future records.

---

## 5. Data-model gaps this data exposes

1. **No production records except milk.** Broilers, layers, pigs, wool sheep have no egg/meat/wool ledger. Demo reports can only show weight, feed and tasks. **Decision needed:** add production records now, or ship demo with weights only.
2. **No Body Condition Score or Fast Check record.** The baseline practice needs weight + BCS + optional photo; today only `WeightRecord` and `Animal.photoData` exist. **Decision:** add `BodyConditionRecord`, or store BCS/photo in weight notes (fragile).
3. **`AnimalStage` is dairy-centric.** Mapping proposal: broiler/pig/grower → `.growth`, layer/doe/ewe → `.production`, sow → `.breeding`. **Decision:** map, or add species-specific stages.
4. **No `.welfare` task category.** Welfare tasks would be mislabelled `.treatment`. **Decision:** add category now (recommended).
5. **No flock/herd entity.** An 800-bird fallback cannot be seeded as individual `Animal` rows sensibly. Demo seeds a representative sample; copy should say "sample of your flock". **Decision:** accept sample representation, or add flock aggregate.
6. **Milk UI may read "cow"** for dairy goats. Confirm labels.
7. **No vaccination schedule entity.** "Next vaccination" is a future `CareTask`; acceptable for demo.

---

## 6. Sifa Token wallet seed

If "demo funds" also covers the reward wallet:

- Every demo scenario starts with **balance 0** and an empty ledger.
- Practice 2 (baseline) appends exactly **+1 Sifa** (`source: onboarding.baseline`, idempotency key = practice ID).
- No spending path in v1; the demo profile shows the balance and the single ledger entry.
- Commercial fallback starts at 0 and awards nothing — it is an exploration farm, not the practice ground.
- Awards earned during onboarding carry into the real wallet on transition; the demo ledger stays isolated and is never debited.

Checklist additions:
- [ ] Demo wallet starts at 0
- [ ] Baseline awards exactly +1, once
- [ ] Transition copies onboarding awards without duplicating them

---

## 7. Sign-off checklist

**Scope**
- [ ] Five primary species confirmed: cattle, chicken, pig, goat, sheep
- [ ] Chicken split into broiler and layer paths
- [ ] Nine secondary species list confirmed (not seeded in v1)
- [ ] Goat/sheep size-band counts approved (1–10 / 11–50 / 51+)
- [ ] Mixed farms (e.g. 2 cows + 10 chickens) explicitly out of scope

**Data rules**
- [ ] Demo shows representative animals, not full flock counts
- [ ] Deterministic IDs (`demo.<scenario>.<entity>`) and reset-on-scenario-change approved
- [ ] KES prices approved as indicative demo values
- [ ] Exactly one restock prompt per scenario
- [ ] 30-day history for dairy; shorter histories for poultry/pigs approved

**Canonical seeds**
- [ ] D1 dairy small approved
- [ ] B1 broiler small approved
- [ ] P1, G1, S1 compact seeds approved
- [ ] D2/B2/L2/P2/G2/S2 upcoming seeds approved
- [ ] Commercial fallback seeding (D3–S3) approved

**Model decisions**
- [ ] Production records: add now / defer
- [ ] Fast Check: new `BodyConditionRecord` / reuse weight notes
- [ ] Welfare category: add `.welfare` / reuse `.treatment`
- [ ] Stages: map existing / add species-specific
- [ ] Flock representation: sample animals / add flock entity

**Implementation order**
- [ ] Extend `DemoDataStore` with `seed(scenario:)` + reset
- [ ] Add scenario catalogue (`DemoScenario` enum + metadata)
- [ ] Seed D1 end-to-end and verify four practices
- [ ] Seed B1 and verify restock trigger
- [ ] Seed remaining small/upcoming paths
- [ ] Seed commercial fallback from prefill answers
- [ ] QA: every scenario reaches readiness in ≤12 minutes

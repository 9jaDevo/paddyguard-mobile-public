# PaddyGuard – advice verification against DOA Sri Lanka sources

Checked: 25 Nov 2026, against `assets/data/diseases.json` (7 disease entries).
Status: **desk-checked against DOA publications, not yet signed off by an agriculture officer.**
Keep `verified: false` until someone from DOA / the Faculty of Agriculture signs the checklist at the end.

## Sources used

| Code | Source | Covers |
|---|---|---|
| RRDI-BL | RRDI Bathalagoda, *Rice blast* page — https://doa.gov.lk/?p=25287 | rice blast |
| RRDI-BLB | RRDI, *Bacterial Leaf Blight* — https://doa.gov.lk/rrdi_ricediseases_bacterialleafblight | BLB |
| RRDI-BS | RRDI, *Brown Spot* — https://doa.gov.lk/?p=25372 | brown spot |
| RRDI-SR | RRDI, *Sheath Rot* — https://doa.gov.lk/?p=25414 | sheath rot |
| RRDI-PP | RRDI Plant Pathology, BLB resistance screening — https://doa.gov.lk/rrdi_div_plantpathology_research_1 | BLB "no chemical control" |
| HORDI-T | HORDI, *Tomato* crop page — https://doa.gov.lk/?p=36300 | late blight, TYLCV |
| PR-2019 | DOA, *Pesticide Recommendations* 2019 — https://doa.gov.lk/wp-content/uploads/2020/08/Pesticide-recommendations-book-2019.pdf | all chemicals and rates |
| MRL-2023 | Gazette Extraordinary 2345/74 (18 Aug 2023), pesticide residue limits — https://documents.gov.lk/view/egz/2023/8/2345-74_E.pdf | mancozeb / carbendazim still regulated for use in 2023 |

Supporting research (background only, not used as the authority):
- Annals of the SL Dept. of Agriculture 14:77-86 (2012), *Identification and Management of Brown Leaf Spot and Grain Discolouration Diseases of Rice in Sri Lanka* — https://dl-doa.nsf.gov.lk/handle/1/3912
- Annals of the SL Dept. of Agriculture 9:113-118 (2007), *Management of tomato leaf blight with fungicides* — https://dl-doa.nsf.gov.lk/handle/1/2222
- Samarakoon et al. (2014), TYLCV resistance in Sri Lankan tomato varieties, iPURSE — https://ir.lib.pdn.ac.lk/handle/20.500.14444/7075

**Applied 25 Nov 2026:** the ⚠️ rewordings, ❌ removals and most ➕ additions below are now in `diseases.json` (en/si/ta). The original is kept at `docs/diseases.json.bak-2026-11-25`. Lines still in the app that are *not* DOA-sourced and need officer approval: BLB "keep bunds weed-free"; tomato late blight cultural lines; TYLCV sticky traps, nets, tolerant varieties and roguing; all chili anthracnose cultural lines. The new Sinhala/Tamil sentences were machine-written and must be reviewed.

Legend: ✅ matches DOA · ⚠️ partly matches / needs rewording · ❌ not in DOA source (remove or get officer approval) · ➕ DOA advice missing from the app

---

## 1. rice_blast

| App text | DOA says | Verdict |
|---|---|---|
| Stop applying nitrogen (urea) until controlled | Apply urea at the recommended rate, or by leaf colour chart; excess N favours blast (RRDI-BL) | ⚠️ DOA says *don't over-apply*, not *stop*. Reword: "Do not add extra urea. Apply only the recommended dose, or follow the leaf colour chart." |
| Keep the field flooded; do not let it dry out | Not mentioned on RRDI-BL | ❌ Not DOA-sourced. Remove, or ask the officer. |
| Report to Agrarian Service Centre | – | ✅ Safe referral |
| Fungicide e.g. tricyclazole "at the first signs" | Tricyclazole 75% WP is DOA-recommended, along with tebuconazole, isoprothiolane and carbendazim. Spray "if the disease spreads quickly" (RRDI-BL, PR-2019) | ⚠️ The chemical is correct. The timing doesn't match: change it to "if the disease spreads quickly". |
| Resistant varieties + certified seed | Bg 403, Bg 406, Bg 366, Bg 359, Bw 361, Bg 250; certified disease-free seed paddy (RRDI-BL) | ✅ Can name the varieties |
| Nitrogen in split doses | Recommended dose / leaf colour chart | ✅ close enough |
| Remove and **burn** infected straw | "Abstain addition of disease infected straw"; burning not mentioned | ⚠️ Change to "Do not put straw from infected plants back into the field." |
| – | ➕ Add burnt paddy husk, 250 kg/acre, at land preparation (RRDI-BL) | ➕ |
| – | ➕ Weed management (RRDI-BL) | ➕ |

**DOA rates for rice blast (PR-2019, per 16 L tank; 8–10 tanks per acre per RRDI-BL)**

| Active ingredient | Formulation | Per 16 L | Interval | Pre-harvest interval |
|---|---|---|---|---|
| Tricyclazole | 75% WP | 10 g | 10–14 d | 14 d |
| Tebuconazole | 250 g/L EW/EC | 10 ml | 7–10 d | 21 d |
| Isoprothiolane | 400 g/L EC | 20 ml | 7–10 d | 14 d |
| Carbendazim | 50% WP or 500 g/L SC | 11 g / 11 ml | 10–14 d | 14 d |

## 2. rice_bacterial_leaf_blight

| App text | DOA says | Verdict |
|---|---|---|
| No effective chemical cure | "Chemical control is still not possible" (RRDI-PP); management page lists no chemicals (RRDI-BLB) | ✅ Keep `chemical` empty |
| Reduce nitrogen | Urea at recommended rate / leaf colour chart; excess N favours BLB | ⚠️ Same rewording as blast |
| Drain for a few days, **then re-flood** | When the disease appears, stop the water supply and let the field dry; if it can't be emptied, drain via ditches (RRDI-BLB) | ⚠️ "Re-flood" is not in DOA text. Use: "Stop irrigating and let the field dry. If you cannot empty it, drain it through the ditches." |
| Don't let water flow from infected into healthy fields | Same (RRDI-BLB) | ✅ |
| Resistant varieties | Host resistance is the main control strategy (RRDI-PP) | ✅ |
| Keep bunds/channels weed-free | Not on RRDI-BLB | ⚠️ Harmless general practice; ask officer |
| – | ➕ Potassium fertiliser once the disease is seen may help slow spread (RRDI-BLB) | ➕ |

## 3. rice_brown_spot

| App text | DOA says | Verdict |
|---|---|---|
| Poor soil nutrients; "especially potassium" | Favoured by nutrient-poor soil, salinity, iron toxicity, drought. **No potassium advice** on RRDI-BS | ⚠️ The link to poor soil is correct, but "especially potassium" is not from DOA. Remove it, or get the officer to confirm. |
| Keep water steady; avoid drought | Drought favours the disease (RRDI-BS) | ✅ |
| Ask ASC about fungicide / "DOA-recommended fungicide" | RRDI-BS names no fungicide; **PR-2019 has no brown-spot entry** | ❌ There is no DOA-recommended spray to point to. Replace the chemical line with the seed-treatment advice below. |
| Certified seed | ✅ (RRDI-BS) | ✅ |
| Fertiliser by soil test / DOA recommendation | Organic fertiliser to improve soil; urea per recommendation | ✅ |
| Remove infected stubble | Don't add infected straw (RRDI-BS) | ✅ (reword like blast) |
| – | ➕ Hot-water seed treatment: soak seed paddy at 53–54 °C for 10–12 min | ➕ |
| – | ➕ Seed-protectant fungicide (no product named), crop rotation, land levelling, burnt paddy husk 250 kg/acre | ➕ |

## 4. rice_sheath_rot  *(not in current model — lower priority)*

| App text | DOA says | Verdict |
|---|---|---|
| Avoid excess nitrogen | Excess N favours it (RRDI-SR) | ✅ |
| Remove badly affected tillers | Not in RRDI-SR | ❌ ask officer |
| Fungicide at booting | RRDI-SR names none; PR-2019 has no sheath-rot entry (only sheath **blight**) | ❌ Remove the chemical line |
| Control **stem borers** | RRDI-SR says manage **sheath mite** | ⚠️ Change to sheath mite |
| Avoid dense planting | Not in RRDI-SR | ⚠️ ask officer |
| – | ➕ Organic fertiliser, certified seed, burnt paddy husk, don't add infected straw | ➕ |

## 5. tomato_late_blight

| App text | DOA says | Verdict |
|---|---|---|
| Mancozeb-based fungicide "as a protectant" | Mancozeb is DOA-recommended for tomato late blight; "Start spraying after observing first symptoms" (PR-2019); use recommended fungicides at initial stage (HORDI-T) | ⚠️ The chemical is correct. Change the timing to "at the first symptoms". |
| Remove/destroy infected plants; water at base; act fast; spacing/staking; rotation after potato; check in cool wet weather | Not on HORDI-T (standard practice internationally) | ⚠️ Reasonable but not DOA-sourced. Get officer approval. |
| – | ➕ HORDI-T general nursery practice: seed treatment Thiram 80WP 5 g/kg seed; nursery on virgin land / heat sterilised | ➕ optional |

**DOA rates for tomato late blight (PR-2019, per 16 L tank, PHI 14 days)** — main options:

| Active ingredient | Formulation | Per 16 L | Interval |
|---|---|---|---|
| Mancozeb | 75% WG or 80% WP | 32 g | 7–10 d |
| Chlorothalonil | 500 g/L SC | 48 ml | 7–10 d |
| Propineb | 70% WP | 32 g | 7–10 d |
| Metalaxyl + Mancozeb | 8% + 64% WP | 50 g | 12–14 d |
| Dimethomorph + Mancozeb | 9% + 60% WP | 80 g | 12–14 d |
| Azoxystrobin | 250 g/L SC | 16 ml | 10–12 d |

(PR-2019 also lists maneb, metalaxyl-M + mancozeb, propamocarb, metiram + pyraclostrobin, isoprothiolane and fluazinam.)

## 6. tomato_leaf_curl_virus

| App text | DOA says | Verdict |
|---|---|---|
| No cure; pull out infected plants early | Virus, whitefly-transmitted (HORDI-T); HORDI-T lists sanitation, not roguing explicitly | ✅ / ⚠️ |
| Control whitefly with yellow sticky traps | HORDI-T: "Reduce vector population (by insecticides)" — traps not mentioned | ⚠️ Keep the traps line, and add that insecticides are the DOA method. |
| Ask ASC about approved whitefly control | PR-2019 §13 lists whitefly insecticides (e.g. buprofezin, pymetrozine, sulfoxaflor, thiocyclam, azadirachtin) | ✅ Good as a referral. Rates could not be read reliably from the PDF; check the printed book before adding any. |
| Insect-proof net nursery; tolerant varieties | Not on HORDI-T | ⚠️ ask officer |
| Remove weeds | Eliminate weeds, remove old crop debris (HORDI-T) | ✅ |
| – | ➕ Use disease-free seed; keep field sanitised (HORDI-T) | ➕ |

## 7. chili_anthracnose  *(not in current model — lower priority)*

| App text | DOA says | Verdict |
|---|---|---|
| DOA-recommended fungicide "from flowering" | PR-2019 §06 lists thiophanate-methyl, metiram + pyraclostrobin, fluazinam, chlorothalonil, trifloxystrobin + tebuconazole. Timing "from flowering" not confirmed | ⚠️ Chemicals confirmed; timing needs officer |
| Cultural measures (remove fruit, timely harvest, rotation, clean seed) | Not checked against an FCRDI page | ⚠️ ask officer / FCRDI Mahailluppallama |

---

## Things the papers can't settle (need a person)

1. **Current registration.** PR-2019 is the latest edition I could find online, and it is 6 years old. Ask the Registrar of Pesticides (rop@doa.gov.lk, 081-2388135) or an officer whether each named product is still registered and recommended. Mancozeb and carbendazim still had residue limits in the 2023 gazette, which suggests they are still in use. That is not proof of current registration.
2. **Unsourced cultural advice** marked ❌ / ⚠️ above (especially blast "keep flooded" and brown spot "potassium").
3. **Sinhala and Tamil text.** None of this checks the translations. Disease names (e.g. "කොළ පාලුව" for blast) need a native speaker who knows the local farming terms.
4. **Showing doses in the app at all.** The app currently shows no doses, which is the safer design. If you add any, copy them exactly from PR-2019 with the formulation, interval and pre-harvest interval, and tell users to follow the product label.

## Added 2026-11-27: paddy insect damage, maize, beans

These 9 entries were written for the second model (16 classes). Every entry keeps `verified: false`. The app names **no chemical products or doses** for them: each chemical line says "only if an agriculture officer recommends it". Where Sri Lankan DOA pages were missing, the advice uses research and extension material from India, Bangladesh, Nepal and East Africa (similar tropical / South Asian conditions). Chemicals those sources recommend are listed here **for the officer only**.

### Sources (second model)

| Code | Source | Used for |
|---|---|---|
| RRDI-YSB | RRDI, *Yellow Stem Borer* — https://doa.gov.lk/?p=24888 | dead heart symptoms; land preparation; weeds; no resistant varieties; no insecticide named |
| RRDI-PESTS | RRDI, *Pests of Rice* list — https://doa.gov.lk/rrdi_pests | hispa is not listed as a major pest |
| NUG-1989 | Nugaliyadde L. (1989) *Pest status of rice hispa (Dicladispa armigera) in Sri Lanka.* Proc. SAARC Workshop on Rice Hispa, BRRI Publ. 94:43-48 (cited in CABI Compendium, https://www.cabidigitallibrary.org/doi/10.1079/cabicompendium.27270) | hispa is a recorded pest in Sri Lanka — **get the paper from the DOA library to confirm its current status** |
| IRRI-IP | Pathak & Khan (1994) *Insect Pests of Rice*, IRRI/ICIPE — http://books.irri.org/9712200280_content.pdf | hispa: more damage with high N and dense, shaded crops |
| DFID-R7891 | *Ecology and management of rice hispa in Bangladesh*, Final Technical Report (2005) — https://assets.publishing.service.gov.uk/media/57a08c8540f0b64974001288/R7891_FTR.pdf | hispa yield losses 40–50% in Bangladesh |
| PW-HISPA | Plantwise (CABI) farmer factsheet *Management of Rice Hispa* (Nepal, 2014), doi:10.1079/pwkb.20157800050; Plantix library — https://plantix.net/en/library/plant-diseases/600098/rice-hispa/ | hispa symptoms (streaks, mines, spiny beetle); clip shoot tips; sweep net in the morning; remove grasses; larvae seen against light |
| IND-IPM | Indian rice IPM course notes (e.g. ENTO 331 lecture 2; Rama Univ. lecture 4) | pluck mined leaf tips (hispa); clip seedling tips before transplanting (stem borer egg masses); pull out dead hearts |
| CABI-RICE | CABI rice pest factsheet — https://assets.publishing.service.gov.uk/media/57a08b74e5274a31e0000b76/Rice-Pest-FactSheet.pdf | stem borer: harvest at ground level, destroy stubble |
| IIMR-NLB | ICAR-Indian Institute of Maize Research, state recommendations — https://aicrpmaize.icar.gov.in/?p=1172 , https://iimr.icar.gov.in/?p=1212 | northern (turcicum) leaf blight: balanced fertiliser esp. potash, rotation with paddy/sesame, avoid maize monocrop, spray at 40–45 DAS / first appearance |
| TNAU-CR | TNAU Agritech, *Common rust* — https://agritech.tnau.ac.in/crop_protection/maize_disease_new/maize_4.html ; Pacific Pests fact sheet 225 | common rust: remove alternate hosts (Oxalis), bury/destroy crop remains; favoured by cool moist weather 15–25 °C |
| CIMMYT-GLS | Woyengo et al. (2025) Front. Plant Sci. 16:1536981 (CIMMYT); DFID CPP04 *IPM strategies for maize GLS* | GLS favoured by high humidity and long leaf wetness; rotation and burying debris; resistant germplasm |
| CIAT-BEAN | Buruchara, Mukankusi & Ampofo (2010) *Bean disease and pest identification and management*, CIAT/PABRA — https://core.ac.uk/download/132664756.pdf | angular leaf spot and rust: rotation, residue, avoid wet fields, remove volunteers, planting time, scouting at flowering/podding |
| HORDI-BEAN | HORDI bean variety page — https://doa.gov.lk/hordi-variety-bean | varieties moderately resistant to rust and ALS |
| DOA-ANN-2018 | Jayasekara et al. (2018) Annals SL Dept. Agric. 20:36-39 — https://dl-doa.nsf.gov.lk/handle/1/3560 | maize hedge around beans; no resistant cultivars in Sri Lanka |
| FCRDI-PP | FCRDI Plant Pathology Division — https://doa.gov.lk/fcrdi-division-pathology/ | free disease diagnostic service |

### Chemicals named by the foreign sources (for the officer only — not in the app)

| Problem | Source | Chemicals named | Registered in Sri Lanka? |
|---|---|---|---|
| Northern leaf blight | IIMR (Tamil Nadu, Karnataka) | mancozeb 2 g/L (2–4 g/L) at first appearance, repeat at 10 days; also azoxystrobin + difenoconazole etc. | check PR-2019 / Registrar |
| Common rust | TNAU | kresoxim-methyl 1 ml/L, tebuconazole 1 ml/L, chlorothalonil or mancozeb, at 35 and 50 DAS | check |
| Bean rust | CIAT | chlorothalonil, maneb (timely, when rust appears) | check |
| Angular leaf spot | CIAT | seed dressing (e.g. mancozeb, thiabendazole); foliar benzimidazoles, trifloxystrobin, azoxystrobin | check |
| Rice hispa | Indian/Nepal sources | chlorpyrifos at ETL 1 adult/hill (older sources) | check with the Registrar of Pesticides (older insecticide; may not be allowed) |

### What the app now says, and how sure it is

| Entry | Main advice in the app | Basis | Needs |
|---|---|---|---|
| rice_dead_heart | pull out dead hearts; report before spraying; land preparation; weeds; clip seedling tips; harvest low | RRDI-YSB + IND-IPM + CABI-RICE | officer OK for the non-DOA lines |
| rice_hispa | pick off mined leaf tips; sweep net early morning; report before spraying; clip seedling tips; remove grasses; don't over-use urea; weekly checks | PW-HISPA + IRRI-IP + IND-IPM; status NUG-1989 | entomologist: keep the class? |
| maize_gray_leaf_spot | FCRDI diagnosis; check in humid weather; plough in residue; rotate; resistant hybrid | CIMMYT-GLS + FCRDI-PP | FCRDI pathologist |
| maize_common_rust | FCRDI diagnosis; remove Oxalis; bury crop remains; resistant hybrid | TNAU-CR | FCRDI pathologist (rust is a cool-weather disease: how common in the dry zone?) |
| maize_northern_leaf_blight | FCRDI diagnosis; check from 40 days; rotate with paddy or sesame; potash; resistant hybrid | IIMR-NLB | FCRDI pathologist |
| bean_angular_leaf_spot | remove infected leaves; stay out when wet; rotate ≥2 years with maize; remove/plough residue; HORDI varieties; maize hedge | CIAT-BEAN + HORDI-BEAN + DOA-ANN-2018 | HORDI |
| bean_rust | remove infected leaves; scout at flowering/podding; rotate 2–3 years; deep-plough; remove volunteers; plant on time; HORDI varieties | CIAT-BEAN + HORDI-BEAN | HORDI |

**Relevance to Anuradhapura.** Maize is a major dry-zone crop. Beans are grown mostly in the mid-country (HORDI says HORDI Green is most suitable for the mid-country intermediate and wet zones), so bean results may be used less in the pilot district.

**Training data caveat.** Maize images are PlantVillage lab photos (single leaf, plain background); bean images are field photos from Uganda (ibean). Paddy insect classes come from Paddy Doctor (India). None are Sri Lankan, so local photo testing (notebook step 8) matters even more.

### Sign-off checklist (second model)

- [ ] rice_dead_heart — non-DOA lines (pull out, clip tips, harvest low) OK
- [ ] rice_hispa — keep the class? NUG-1989 status still current?
- [ ] maize_gray_leaf_spot
- [ ] maize_common_rust
- [ ] maize_northern_leaf_blight
- [ ] bean_angular_leaf_spot
- [ ] bean_rust
- [ ] Sinhala and Tamil text of the 9 new entries reviewed

## Sign-off checklist (for the officer / lecturer)

- [ ] rice_blast — reworded text approved · chemical list & rates current
- [ ] rice_bacterial_leaf_blight — drainage + potassium wording approved
- [ ] rice_brown_spot — potassium line decision · chemical line removed
- [ ] rice_sheath_rot
- [ ] tomato_late_blight — chemicals current · cultural lines approved
- [ ] tomato_leaf_curl_virus
- [ ] chili_anthracnose
- [ ] Sinhala text reviewed by: ________
- [ ] Tamil text reviewed by: ________

Reviewer name / designation: ____________________  Date: __________

## Spray-weather advice (Weather card)

The app marks each daylight hour (06:00–18:00) as **Good**, **Take care** or
**Don't spray**, using the Open-Meteo hourly forecast:

| Rule | Value used | Source |
|---|---|---|
| Rain-free period after spraying | No rain (≥0.2 mm or ≥50% chance) in the spraying hour and the next 4 hours | Most products need a rain-free period; the label decides (Ontario OMAFRA "How weather conditions affect spray applications"; GRDC spray guides) |
| Wind | Spray at about 2–15 km/h; not above 15 km/h or with gusts above 25 km/h | OMAFRA (spray between 2–15 km/h); Saskatchewan / Health Canada drift guidance (light wind > 1–2 km/h; avoid > 16 km/h) |
| Still air | Under 2 km/h shown as "Take care" (fine droplets hang in the air) | OMAFRA; Health Canada |
| Heat | Not above 30 °C (droplets dry, heat stress for the sprayer) | GRDC "Managing spray drift" (max. 28 °C); WA DPIRD (high temperature increases loss). 30 °C chosen because Anuradhapura mornings are already 25–28 °C |

The app always tells the farmer to follow the product label first.

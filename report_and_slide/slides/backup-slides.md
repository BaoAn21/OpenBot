<!--
Backup slides for questions, moved out of slides.md on 2026-12-25 so they are not in the
exported deck. Not loaded by Slidev; copy a slide back into slides.md to use it.
-->

---
layout: hero
light: true
---

<div class="kicker">Appendix</div>

# Backup slides

<div class="sub">For questions</div>

---
part: Backup
---

# Dataset

| | Recordings | Training frames | Test frames | Duration |
|---|--:|--:|--:|--:|
| Forward | 428 | 29,762 | 6,000 | 19.9 min |
| Backward | 222 | 16,506 | 4,224 | 11.5 min |
| **Total** | **650** | **46,268** | **10,224** | **31.4 min** |

<div class="caption">Two recordings contain both directions and are counted in both rows. 2,297 training frames come from takeovers.</div>

---
part: Backup
---

# PilotNet · predictions on test frames

<img src="/fig/pilotnet_fwd_eval_samples.png" class="photo h-96 mx-auto" />
<div class="caption text-center">The same 20 forward test frames as for CIL-Mobile-Fast. Green: recorded command, orange: prediction.</div>

---
part: Backup
---

# PilotNet (OpenBot's implementation)

<img src="/diagrams/pilotnet-ob-arch.svg" class="diagram h-64" />

<div class="mt-4">

9,572,660 parameters; 9,313,164 (97 %) in the first fully connected layer (8,000 → 1,164).
In OpenBot's paper: 83 % vs 89 % success for CIL-Mobile-Fast, but faster (60 vs 47 FPS).

</div>

---
part: Backup
---

# Confidence intervals (night)

<div class="tight">

| Rate | Successes | 95 % Wilson CI |
|---|:-:|:-:|
| CIL-Mobile-Fast, total | 56/60 | 84.1 – 97.4 % |
| Recurrent, total | 50/60 | 72.0 – 90.7 % |
| CIL-Mobile-Fast, forward | 40/40 | 91.2 – 100 % |
| PilotNet, forward | 36/40 | 76.9 – 96.0 % |
| Recurrent, forward | 34/40 | 70.9 – 92.9 % |
| CIL-Mobile-Fast, backward | 16/20 | 58.4 – 91.9 % |
| Recurrent, backward | 16/20 | 58.4 – 91.9 % |
| PilotNet vs recurrent, forward (Fisher p) | 36 vs 34 / 40 | p = 0.737 |

</div>

---
part: Backup
---

# Offline results, all five models

| Model | Direction | Within 0.1 ↑ | Direction ↑ | Steering MAE ↓ | Throttle MAE ↓ |
|---|---|:-:|:-:|:-:|:-:|
| CIL-Mobile-Fast | forward | 37.6 % | 73.3 % | 0.197 | 0.161 |
| PilotNet | forward | 34.9 % | 71.2 % | 0.208 | 0.155 |
| Recurrent | forward | **42.9 %** | **77.4 %** | **0.183** | **0.150** |
| CIL-Mobile-Fast | backward | 40.9 % | 75.1 % | 0.216 | 0.142 |
| Recurrent | backward | **41.6 %** | **80.2 %** | **0.191** | **0.128** |

<div class="caption">Test split: 6,000 frames forward, 4,224 backward. Checkpoint = lowest validation loss.</div>

---
part: Backup
---

# U-Net segmentation accuracy and speed

<div class="grid grid-cols-2 gap-8">
<div class="tight">

| Data | Frames | Floor | Tape | Mean IoU |
|---|--:|--:|--:|--:|
| Val., obstacle runs | 1,699 | 0.920 | 0.747 | 0.843 |
| Val., driving data | 1,030 | 0.968 | 0.720 | 0.866 |
| Val., all | 2,729 | 0.940 | 0.741 | 0.852 |
| Unseen recording | 31 | 0.961 | 0.472 | 0.784 |

<div class="caption">Against the automatic labels, not hand labels.</div>

</div>
<div class="tight">

| Backend | Median | Frames/s | Skipped |
|---|--:|--:|--:|
| CPU, 4 threads | 35.1 ms | 17.8 | 39 % |
| **GPU** | **14.1 ms** | **27.9** | **7 %** |
| NPU | 19.2 ms | 23.5 | 22 % |

<img src="/diagrams/unet-arch.svg" class="diagram h-36 mt-4" />

</div>
</div>

---
part: Backup
---

# Driver-assistance flow

<img src="/diagrams/adas-flow.svg" class="diagram h-104" />

---
part: Backup
---

# Loss function: two simple models

<div class="lead mb-3">10 frames: <b>9 straight</b> (s = 0) and <b>1 sharp turn</b> (s = 1). Throttle predicted perfectly (Δt = 0).</div>

- **Model U (under-steers):** perfect on every straight (0), steers only 0.5 in the turn
- **Model W (wiggly):** predicts 0.2 on every straight, steers 0.9 in the turn

<div class="tight max-w-3xl mx-auto mt-4">

| | Plain MSE | Turn-weighted |
|---|--:|--:|
| Model U (under-steers) | **0.0125** (wins) | 0.0401 |
| Model W (wiggly, turns well) | 0.0185 | **0.0197** (wins) |

</div>

<div class="bridge">Plain MSE prefers the car that does not turn enough; the turn-weighted loss prefers the one that gets the turn right.</div>

<!--
Plain MSE (mean of 1/2 ds^2):
U: only the turn is wrong, 1/2 x 0.5^2 = 0.125, / 10 = 0.0125.
W: 9 x 1/2 x 0.2^2 = 0.18, turn 1/2 x 0.1^2 = 0.005, total 0.185, / 10 = 0.0185.
Turn-weighted:
U: turn 1.1025 x 0.25 + 0.125 = 0.4006, / 10 = 0.0401.
W: straights 9 x (0.0001 + 0.02) = 0.1809, turn 1.1025 x 0.01 + 0.005 = 0.0160, total 0.1969, / 10 = 0.0197.
Side effect: the loss accepts some wiggle on straights for good turns (the cil wiggle seen on the car).
-->

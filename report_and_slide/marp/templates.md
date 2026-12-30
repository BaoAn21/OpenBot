---
marp: true
theme: hcmut
paginate: true
title: Slide templates
math: mathjax
header: Chapter name
---

<!-- _class: title -->

![h:90](assets/img/hcmut_logo.png)

# Deep Learning Application on Smartphones for Autonomous Vehicles

Student: **Tran Cao Bao An** (2370297)
Supervisor: **PhD Le Trong Nhan**
Reviewer: **PhD Trinh Le Huy**

<!--
Template 1: title.
Speaker notes go in a comment like this one. Press P while presenting to see them.
-->

---

<!-- _class: outline -->

# 2. Outline

1. Chapter title that says something
2. Chapter title that says something
3. Chapter title that says something
4. Chapter title that says something
5. Conclusion

---

# 3. Bullets

- Main point
- Main point with sub-points
  - **Keyword:** short explanation
  - **Keyword:** short explanation
- Main point

---

# 4. Text and picture

<div class="cols wide-right">
<div>

- What it is
- What it does
- What I built

</div>
<div>

![h:460](assets/img/car_side.jpg)

</div>
</div>

---

# 5. Two pictures

<div class="cols">
<div>

![](assets/img/night_ride_1.png)

<p class="label">Night</p>
</div>
<div>

![](assets/img/morning_ride.png)

<p class="label">Morning</p>
</div>
</div>

---

# 6. Three pictures

<div class="cols3">
<div>

![h:270](assets/img/car_front.jpg)

<p class="label">Name</p>
</div>
<div>

![h:270](assets/img/lilygo.jpg)

<p class="label">Name</p>
</div>
<div>

![h:270](assets/img/car_rear.jpg)

<p class="label">Name</p>
</div>
</div>

---

# 7. Full-width diagram

![h:495](assets/img/system-architecture.svg)

---

# 8. Results table

| Model | S1 | S2 | S3 | S4 | S5 | S6 | Total |
|---|:-:|:-:|:-:|:-:|:-:|:-:|:-:|
| CIL-Mobile-Fast | **10** | **10** | **10** | **10** | 8 | 8 | **56/60** |
| PilotNet | **10** | 6 | **10** | **10** | – | – | 36/40 |
| Recurrent | 9 | 9 | 8 | 8 | **9** | 7 | 50/60 |

- The one thing to remember from this table

---

# 9. Difficulties and solutions

| Difficulty | Solution |
|---|---|
| What went wrong | What I did about it |
| What went wrong | What I did about it |
| What went wrong | What I did about it |

---

# 10. Commands or code

<div class="cols top">
<div>

```text
c<steering>,<throttle>
i<left>,<right>,<reverse>
h<timeout ms>
```

</div>
<div>

- `c` drives the servo and the motor
- `i` sets the turn signals
- `h` is the heartbeat

</div>
</div>

---

# 11. Formula

$$
L = w^2 \, \Delta s^2 + \frac{\Delta s^2 + \Delta t^2}{2}, \qquad w = |s| + b
$$

- $s$: steering, $t$: throttle
- $b$: turn floor

---

# 12. One big number

<div class="cols">
<div>

<div class="big">56/60</div>

What the number means

</div>
<div>

![h:460](assets/img/car_front.jpg)

</div>
</div>

---

# 13. Video

<video src="assets/video/full_track.mp4" poster="assets/video/full_track.jpg" height="495" controls muted playsinline></video>

---

# 14. Two videos

<div class="cols">
<div>
<video src="assets/video/full_track.mp4" poster="assets/video/full_track.jpg" controls muted playsinline></video>
<p class="label">Outside view</p>
</div>
<div>
<video src="assets/video/full_track_phoneview.mp4" poster="assets/video/full_track_phoneview.jpg" controls muted playsinline></video>
<p class="label">Phone view</p>
</div>
</div>

---

# 15. Missing picture

<div class="cols">
<div>

- Use the dashed box until the real picture is ready

</div>
<div class="todo">TODO: photo of ...</div>
</div>

---

<!-- _class: small -->

# 16. References

1. Author, *Title*, venue, year.
2. Author, *Title*, venue, year.
3. Author, *Title*, venue, year.

---

<!-- _class: title -->

# Thank you

Questions and answers

<script src="assets/video.js"></script>

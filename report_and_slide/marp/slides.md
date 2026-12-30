---
marp: true
theme: hcmut
paginate: true
title: Deep Learning Application on Smartphones for Autonomous Vehicles
math: mathjax
header: Introduction
---

<!-- _class: title -->

![h:90](assets/img/hcmut_logo.png)

# Deep Learning Application on Smartphones for Autonomous Vehicles

Student: **Tran Cao Bao An** (2370297)
Supervisor: **PhD Le Trong Nhan**
Reviewer: **PhD Trinh Le Huy**

---

<!-- New slides: copy a layout from templates.md.
     A new chapter starts with a line like: header: AI on an edge device (in a comment) -->

# Why a smartphone?

<div class="cols wide-left">
<div>

- **Everywhere:** most people already own one
- **All in one:** camera, computer, battery and screen in a single device
- **Fast enough for AI**
  - Driving model: **4.8 ms** per frame (CPU)
  - Segmentation model: **14.1 ms** per frame (GPU)
- **Useful in a real car:** behind the windshield, the same phone could warn the driver

</div>
<div>

![w:400](assets/img/car_rear.jpg)

<div style="height: 18px"></div>

![w:400](assets/img/app_lane_and_object_warning_crop.jpg)

</div>
</div>

<!--
Mở đầu: xe tự lái thường cần máy tính riêng, camera, cảm biến. Em thay tất cả bằng một chiếc điện thoại.
- Ai cũng có sẵn điện thoại, không phải mua thêm máy tính hay camera cho xe.
- Đủ nhanh: mô hình lái CIL-Mobile-Fast 4.8 ms trên CPU, mạng phân đoạn 14.1 ms trên GPU (Xiaomi 14T).
- Xe thật: đặt điện thoại sau kính lái, nhìn ra đường, để cảnh báo tài xế. Em mới thử ý tưởng này trên xe RC, ở phần mở rộng (hình dưới).
-->

---

<!-- _class: title -->

# Thank you

<!-- Keep this line on the last slide: it starts and stops the videos. -->
<script src="assets/video.js"></script>

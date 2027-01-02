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

<div class="cols wide-left top">
<div>

- 80.3% of people in Vietnam use a smartphone
- Camera, CPU, GPU, IMU, GPS, WiFi and Bluetooth built in
- New models every year, people upgrade about every 4 years
- Fast enough for AI, thanks to a strong CPU and GPU
- Large software ecosystem

</div>
<div class="cols">

![h:210](assets/img/xiaomi14T.jpg)

![h:170](assets/img/smartphone_CPU.jpg)

![h:110](assets/img/wifi_symbol.png)

![h:130](assets/img/bluetooth_symbol.png)

</div>
</div>

<p class="source">Sources: OpenBot (Müller & Koltun, 2021); National Statistics Office, 2025 survey (via Viet Nam News); Counterpoint Research, 2026 (worldwide upgrade cycle)</p>

<!--
Mở đầu: xe tự lái thường cần máy tính riêng, camera, cảm biến. Em thay tất cả bằng một chiếc điện thoại, theo ý tưởng của OpenBot.
- Phổ biến: 80,3% dân số Việt Nam dùng smartphone (khảo sát mức sống 2025), khoảng 82 triệu người (em tự tính, nhân với 102 triệu dân). Thế giới: 7,74 tỷ thuê bao smartphone năm 2026 (Ericsson), là thuê bao chứ không phải số người.
- Có sẵn mọi thứ trong một máy, không phải mua thêm máy tính hay camera cho xe.
- Luôn được làm mới: phần cứng robot tự chế nhanh lỗi thời, còn điện thoại năm nào cũng có đời mới, camera tốt hơn, chip nhanh hơn. Trung bình thế giới khoảng 4 năm đổi máy một lần (Counterpoint). Máy cũ bán rẻ, có thể dùng làm robot.
- Nếu hỏi về Việt Nam: FPT Shop ghi nhận khoảng 3-4 năm, nhưng chỉ là nhóm khách mua iPhone 18 sớm (VTC News). Em chưa tìm thấy khảo sát toàn quốc.
- Đủ nhanh: mô hình lái CIL-Mobile-Fast 5.0 ms trên CPU, mạng phân đoạn 14.1 ms trên GPU (Xiaomi 14T).
- Chi phí: thân xe OpenBot dưới $50, xe của em khoảng $114, chưa tính điện thoại.
- Xe thật: đặt điện thoại sau kính lái, nhìn ra đường, để cảnh báo tài xế. Em mới thử ý tưởng này trên xe RC, ở phần mở rộng.
-->

---

<style scoped>li { margin-bottom: 4px; } .label { font-size: 20px; margin-top: 8px; }</style>

# Contributions

- A small electric car with Ackermann steering, similar to a real car (about $114)
- A software stack based on OpenBot that lets the smartphone control the car
- Three trained driving models: two single-frame models and one sequence model
- Experiments comparing single-frame with sequence models, and large with small models
- Extension: obstacle and lane warnings using only the phone's camera

<div class="cols3" style="margin-top: 14px">
<div>
<img src="assets/img/car_front.jpg" style="width:100%;height:206px;object-fit:cover;border-radius:6px">
<p class="label">The car</p>
</div>
<div>
<img src="assets/img/autopilot_with_inference_crop.jpg" style="width:100%;height:206px;object-fit:cover;border-radius:6px">
<p class="label">Autopilot Session screen</p>
</div>
<div>
<img src="assets/img/night_segment_obstacle_app_crop.jpg" style="width:100%;height:206px;object-fit:cover;border-radius:6px">
<p class="label">Obstacle and lane warnings</p>
</div>
</div>

<!--
- Xe: lái bằng servo và ESC như xe thật, khoảng $114 (2.970.000 VND), chưa tính điện thoại.
- Phần mềm: OpenBot gốc điều khiển hai bánh trái/phải. Em đổi app, giao thức và viết firmware mới cho ESP32-S3 để lái bằng steering và throttle, có xi nhan và chạy lùi. Web app chạy từ bản ghi đến mô hình trên điện thoại.
- Mô hình: CIL-Mobile-Fast và PilotNet nhìn một khung hình; mô hình hồi quy nhìn chuỗi ba khung hình (lấy từ DonkeyCar, em thêm lệnh rẽ). Dữ liệu khoảng 31 phút lái.
- Thí nghiệm: so sánh một khung hình với chuỗi khung hình, và mô hình lớn (PilotNet) với mô hình nhỏ (CIL-Mobile-Fast).
- Mở rộng: U-Net học từ nhãn tạo tự động, không cần cảm biến khác.
-->

---

<!-- _class: outline -->

# Outline

1. Related work
2. System
3. Driving models
4. Evaluation and results
5. Extension: driver assistance
6. Conclusion

---

<!-- _class: title -->
<!-- header: Related work -->

# 1. Related work

---

# OpenBot

<div class="cols top">
<div>

- Fully opensource project
- Uses a smartphone as the brain of a small robot car
- DIY 3D-printed body, about $50 without the phone
- Mobile apps, firmware and training pipeline

</div>
<div>

![](assets/img/openbot_demo_image.jpg)

</div>
</div>

<p class="source">Source: Müller & Koltun, OpenBot: Turning Smartphones into Robots, ICRA 2021</p>

<!--
- OpenBot là dự án em dựa vào: điện thoại là bộ não, thân xe chỉ có bánh, động cơ và vi điều khiển.
- Bánh trái và bánh phải chạy riêng (differential drive), không giống xe thật.
- Em dùng lại: app Android, quy trình huấn luyện, hai mô hình một khung hình (CIL-Mobile-Fast, PilotNet).
- Nếu bị hỏi: firmware OpenBot có chế độ RC_CAR với servo và ESC, nhưng vẫn nhận lệnh trái/phải. Em đổi sang steering và throttle trong cả app, firmware và mô hình.
-->

---

# DonkeyCar

<div class="cols top">
<div>

- Open-source platform for self-driving RC cars
- Raspberry Pi or Jetson Nano with a camera
- About $250 for a complete car
- Many models, including sequence models (RNN, 3D CNN)

</div>
<div>

![h:400](assets/img/donkeycar_demo_image.jpg)

</div>
</div>

<p class="source">Sources: DonkeyCar documentation (donkeycar.com); cost from Müller & Koltun, 2021</p>

<!--
- DonkeyCar dùng xe RC có servo lái như xe của em, nhưng phải mua thêm máy tính nhúng và camera.
- Em lấy từ DonkeyCar: ý tưởng dùng xe RC, và mô hình hồi quy (RNN). Em thêm lệnh rẽ và đổi hàm loss.
-->

---

<!-- _class: small -->

# Comparison

| | OpenBot | DonkeyCar | This thesis |
|---|---|---|---|
| Computer | Smartphone | Raspberry Pi, Jetson | Smartphone |
| Vehicle | Separate left/right wheels | RC car, steering servo | RC car, steering servo |
| Cost | $50, without phone | $250 | $114, without phone |
| Model input | Single frame + turn command | Single frame or sequence | Single frame or **sequence, + turn command** |
| Learned reversing | Not reported | Not reported | **Yes** |
| Obstacle detection | Not reported | With extra LiDAR | **Yes, phone camera** |
| Lane warning | Not reported | Not reported | **Yes, phone camera** |

<!--
- Tóm lại: em kết hợp điện thoại của OpenBot với loại xe của DonkeyCar.
- Điểm mới: chạy lùi bằng mô hình học được, mô hình chuỗi khung hình có lệnh rẽ, và cảnh báo vật cản, lệch làn chỉ bằng camera điện thoại.
- "Not reported" nghĩa là em không thấy trong bài báo hoặc tài liệu của họ, không phải là họ không làm được.
- OpenBot: mô hình lái có học cách tránh vật cản, nhưng không có phần phát hiện và cảnh báo riêng.
- DonkeyCar: có mô hình "behavior" nhận lệnh với một khung hình, nhưng RNN thì không nhận lệnh. Có phần nhận biển báo dừng, dùng thêm Google Coral.
-->

---

<!-- _class: title -->
<!-- header: System -->

# 2. System

---

# System overview

<div class="layers">
<div class="layer">
<h2>Brain</h2>
<div class="ours"><div><img src="assets/img/xiaomi14T.jpg"></div>Android phone</div>
<div class="other">
<div class="alt"><span class="pic"><img src="assets/img/alt_iphone.jpg"></span><span>or iPhone</span></div>
<div class="alt"><span class="pic"><img src="assets/img/alt_orange_pi.jpg"></span><span>or Android board</span></div>
</div>
</div>
<div class="link">
<div class="name">USB serial</div>
<div class="arrow"></div>
<div class="other">or Bluetooth<br>or WiFi, MQTT</div>
</div>
<div class="layer">
<h2>Firmware</h2>
<div class="ours"><div><img src="assets/img/lilygo.jpg"></div>ESP32-S3</div>
<div class="other">
<div class="alt"><span class="pic"><img src="assets/img/alt_arduino_nano.jpg"></span><span>or Arduino</span></div>
<div class="alt"><span class="pic"><img src="assets/img/alt_esp32.jpg"></span><span>or basic ESP32</span></div>
<div class="alt"><span class="pic none"></span><span>or custom board</span></div>
</div>
</div>
<div class="link">
<div class="name">PWM signal</div>
<div class="arrow"></div>
<div class="other">or CAN<br>or WiFi</div>
</div>
<div class="layer">
<h2>Control</h2>
<div class="ours"><div><img src="assets/img/esc.jpg"><img src="assets/img/servo.jpg"></div>ESC, steering servo</div>
<div class="other">
<div class="alt"><span class="pic"><img src="assets/img/alt_h_bridge.jpg"></span><span>or H-bridge</span></div>
<div class="alt"><span class="pic"><img src="assets/img/alt_openbot_body.jpg"></span><span>or OpenBot body</span></div>
<div class="alt"><span class="pic none"></span><span>or robot arm</span></div>
</div>
</div>
</div>

<p class="source">Photos: OpenBot repository; ESP32: Edwiyanto, iPhone: "IPHONE 15", Orange Pi: Profpcde (Wikimedia Commons, CC BY-SA 4.0 / CC0), cropped</p>

<!--
[1:30] Ý chính: mỗi lớp chỉ nói chuyện với lớp kế bên qua một giao tiếp đơn giản, nên thay một lớp thì không phải làm lại cả hệ thống.
- Lớp não: điện thoại nhận ảnh, chạy mô hình, gửi steering và throttle.
- Lớp firmware: nhận lệnh dạng chữ, ví dụ c<steering>,<throttle>, rồi đổi thành xung PWM.
- Lớp điều khiển: ESC và servo.
- Đường nối: em dùng USB serial và xung PWM. Bluetooth, WiFi, MQTT, CAN là các cách khác có thể dùng.
- RTOS không phải là đường nối: đó là hệ điều hành chạy bên trong vi điều khiển, thuộc lớp firmware.
- Nếu hỏi vì sao dùng ESP32-S3: em dùng bo có sẵn, không chọn theo giá rẻ nhất. Phần điều khiển không cần chip mạnh như vậy; màn hình được dùng làm đèn xi nhan và đèn lùi. Đổi sang Arduino Nano, ESP32 thường hoặc bo tự thiết kế thì chỉ viết lại lớp firmware, giữ nguyên lệnh, app và mô hình không đổi.
- Đã có trong code: ESC và H-bridge (đổi một dòng cấu hình). Các lựa chọn khác là thiết kế cho phép, em chưa thử trên xe này.
- iPhone: OpenBot có app iOS, nhưng phải sửa sang lệnh steering/throttle và kết nối tới bo.
- Robot arm: ở Thực tập 2 em đã dùng điện thoại nhận diện vật cho cánh tay Arctos, nhưng qua một máy tính. Cách chia lớp vẫn giữ, nhưng lệnh và mô hình phải khác, vì cánh tay không có steering/throttle.
-->

---

# Mechanical design

<div class="cols3" style="margin-bottom: 28px">
<div>

![h:250](assets/img/assembly_car.jpg)

<p class="label">Chassis, ESC and servo</p>
</div>
<div>

![h:250](assets/img/full_assembly_iso.jpg)

<p class="label">3D-printed mount (CAD)</p>
</div>
<div>

![h:250](assets/img/car_side.jpg)

<p class="label">Finished car</p>
</div>
</div>

- WLtoys 144001 RC car, scale 1:14
- The original receiver board and servo are replaced
- 3D-printed parts hold the phone and the board

<!--
[1:00] Chi phí khoảng $114, chưa tính điện thoại.
- Bo mạch gốc điều khiển trực tiếp servo 5 dây, nên phải thay cả hai bằng ESC rời và servo tiêu chuẩn.
- Phần in 3D em thiết kế bằng build123d, dựa trên thiết kế của DonkeyCar.
-->

---

# Electrical design

![w:1100](assets/img/electrical_design.svg)

<!--
[1:00] Một dây USB-C vừa cấp nguồn cho bo, vừa truyền lệnh.
- Bo chỉ cần hai chân tín hiệu: GPIO 1 cho ESC, GPIO 10 cho servo.
- Pin cấp cho ESC; ESC cấp 6 V cho servo và chạy động cơ. Tất cả nối chung GND.
-->

---

# Software design

![w:1100](assets/img/software_design.svg)

<!--
[2:00] Hai phần, giống cách chia của bài báo OpenBot: app Android và chương trình trên vi điều khiển, nối bằng USB serial. Màu xám là phần có sẵn của OpenBot, màu cam là phần em thêm hoặc sửa.
- App: OpenBot gửi lệnh bánh trái/phải; em đổi sang steering và throttle trong cả app.
- Autopilot Session: hai mô hình, tiến và lùi. Người lái có thể giành quyền điều khiển bằng tay cầm.
- Mô hình chuỗi: app giữ lại các khung hình trước, cách nhau đều.
- Cảnh báo vật cản và làn đường nằm ở app riêng (OpenBot Pilot), nói ở chương 5.
- Chương trình ESP32-S3: em viết mới. Nhận lệnh, xuất xung cho servo và ESC, hiện xi nhan trên màn hình.
- An toàn: mất tín hiệu từ điện thoại 750 ms thì xe tự dừng.
- Đừng nói heartbeat là ý tưởng của em: firmware gốc của OpenBot đã có cơ chế này, em viết lại cho bo mới.
- Nếu hỏi sâu về firmware: có slide dự phòng.
-->

---

<!-- _class: title -->
<!-- header: Driving models -->

# 3. Driving models

---

# Imitation learning

- A person drives the car, and the phone records the camera, steering and throttle
- The model learns to copy the person: image in, steering and throttle out
- No map, no hand-written driving rules
- 1 model for forward, 1 model for reverse

<!--
[1:00] Không nói sâu về thu thập dữ liệu, vì cách làm theo OpenBot. Chi tiết ở slide dự phòng.
- Dữ liệu, noise và recovery nói ở chương 4, sau slide đường chạy.
-->

---

# Turn signal as a command

<div class="cols top">
<div class="signal">

- At a junction, the same image can mean go straight or turn

</div>
<div>

![w:556](assets/img/indicator_explain_1.png)

</div>
</div>

<!--
[1:30] Slide này có 6 bước, bấm next để hiện dần.
- Tới ngã rẽ, chỉ nhìn ảnh thì không biết nên đi thẳng hay rẽ: cùng một ảnh, người lái có thể chọn hướng khác nhau.
-->

---

<!-- _paginate: hold -->

# Turn signal as a command

<div class="cols top">
<div class="signal">

- At a junction, the same image can mean go straight or turn
- The turn signal tells the model which way to go, provided by driver

</div>
<div>

![w:556](assets/img/indicator_explain_1.png)

</div>
</div>

<!--
- Ý tưởng conditional imitation learning (Codevilla et al., 2018), OpenBot cũng dùng.
- Người lái bật xi nhan khi thu dữ liệu, nên mô hình học được xi nhan đi với hướng rẽ nào.
-->

---

<!-- _paginate: hold -->

# Turn signal as a command

<div class="cols top">
<div class="signal">

- At a junction, the same image can mean go straight or turn
- The turn signal tells the model which way to go

| Signal | Command |
|---|:-:|
| Left | -1 |

</div>
<div>

![w:556](assets/img/indicator_explain_left.png)

</div>
</div>

<!--
- Xi nhan trái: lệnh -1, xe rẽ trái.
-->

---

<!-- _paginate: hold -->

# Turn signal as a command

<div class="cols top">
<div class="signal">

- At a junction, the same image can mean go straight or turn
- The turn signal tells the model which way to go

| Signal | Command |
|---|:-:|
| Left | -1 |
| Right | 1 |

</div>
<div>

![w:556](assets/img/indicator_explain_right_aligned.png)

</div>
</div>

<!--
- Xi nhan phải: lệnh 1, xe rẽ phải.
-->

---

<!-- _paginate: hold -->

# Turn signal as a command

<div class="cols top">
<div class="signal">

- At a junction, the same image can mean go straight or turn
- The turn signal tells the model which way to go

| Signal | Command |
|---|:-:|
| Left | -1 |
| Right | 1 |
| Off (straight) | 0 |

</div>
<div>

![w:556](assets/img/indicator_explain_straight_aligned.png)

</div>
</div>

<!--
- Không bật xi nhan: lệnh 0, xe đi thẳng.
- Nếu hỏi về lùi: nút reverse chỉ dùng để chuyển sang mô hình chạy lùi, không phải để chọn hướng ở ngã rẽ. Trong code, lệnh này là 2.
-->

---

<!-- _paginate: hold -->

# Turn signal as a command

<div class="cols top">
<div class="signal">

- At a junction, the same image can mean go straight or turn
- The turn signal tells the model which way to go

| Signal | Command |
|---|:-:|
| Left | -1 |
| Right | 1 |
| Off (straight) | 0 |

- The turn signal is a single number, fed into the model together with the image

</div>
<div>

![w:556](assets/img/indicator_explain_straight_aligned.png)

</div>
</div>

<!--
- Mô hình có hai đầu vào: ảnh và một con số (-1, 0 hoặc 1).
- Con số đi qua một mạng nhỏ riêng, rồi ghép với đặc trưng của ảnh. Hình kiến trúc ở các slide sau.
-->

---

# Loss function

- Many frames are straight, so a model can ignore turns and still get a low error
- OpenBot's idea: errors in turns count more

$$
L = w^2 \, \Delta s^2 + \frac{\Delta s^2 + \Delta t^2}{2}, \qquad w = |s| + 0.05
$$

- $s$: steering, $t$: throttle, $\Delta$: error

<!--
[1:30] Ví dụ: cùng sai steering 0.2. Khi đi thẳng, phần đầu là 0.0001; khi rẽ hết lái là 0.0441, lớn hơn khoảng 440 lần.
- Tính cả phần thứ hai thì tổng loss là 0.0201 và 0.0641, tức khoảng 3 lần. Đừng nói cả loss lớn hơn 440 lần.
- Ý tưởng của OpenBot, em viết lại cho steering và throttle thay vì bánh trái/phải.
- Cả ba mô hình dùng chung loss này.
-->

---

# Models

| | CIL-Mobile-Fast | PilotNet | Recurrent model |
|---|---|---|---|
| Size (parameters) | <b class="small-model">Small</b> (1.3 million) | <b class="large-model">Large</b> (9.6 million) | <b class="small-model">Small</b> (0.5 million) |
| Input | <b class="single">Single frame</b> | <b class="single">Single frame</b> | <b class="sequence">Sequence</b> (3 frames) |
| Architecture from | OpenBot | OpenBot,<br>based on NVIDIA | DonkeyCar |
| Turn signal input | Yes | Yes | **Added in this thesis** |
| Turn-weighted loss | OpenBot's idea | OpenBot's idea | **OpenBot's idea, added** |


<!--
[1:30] Hai cách phân loại, nhìn theo màu: lớn hay nhỏ, một khung hình hay chuỗi khung hình. Hai câu hỏi này được trả lời ở phần kết quả.
- PilotNet là mô hình lớn: nhiều tham số hơn CIL khoảng 7 lần, hơn mô hình hồi quy khoảng 19 lần. "Lớn" ở đây chỉ là so trong ba mô hình này.
- PilotNet ở đây là bản của OpenBot, không phải bản gốc: bản gốc của NVIDIA chỉ khoảng 250 nghìn tham số. Chi tiết ở slide sau.
- Chuỗi: 3 khung hình trong 200 ms.
- Hai mô hình đầu giữ nguyên kiến trúc của OpenBot, chỉ đổi ý nghĩa đầu ra thành steering và throttle.
- Mô hình hồi quy: kiến trúc của DonkeyCar; em thêm xi nhan, lấy khung hình cách nhau 100 ms, và đổi loss.
- Lưu ý: CIL và mô hình hồi quy khác nhau cả kiến trúc, không chỉ số khung hình, nên so sánh là giữa hai mô hình cụ thể.
-->

---

# Single-frame models

CIL-Mobile-Fast

![h:195](assets/img/cil-arch.svg)

PilotNet

![h:195](assets/img/pilotnet-ob-arch.svg)

<!--
[1:00] Hai mô hình cùng cấu trúc: ảnh qua 5 lớp tích chập, xi nhan qua một mạng nhỏ rồi ghép vào.
- Khác nhau chủ yếu ở kích thước: lớp FC 1164 của PilotNet chiếm 97 % số tham số.
- So với PilotNet gốc của NVIDIA, OpenBot giữ nguyên 5 lớp tích chập (24, 36, 48, 64, 64) và các lớp FC 100, 50, 10.
- OpenBot đổi: ảnh vào lớn hơn (96x256 thay vì 66x200), thêm lớp FC 1164, thêm xi nhan, hai đầu ra thay vì một, thêm batch normalisation.
- Vì sao từ 250 nghìn lên 9.6 triệu: trong bài báo NVIDIA, 1164 là kích thước sau khi trải phẳng (flatten), không phải một lớp FC. OpenBot làm nó thành lớp FC thật, nối 8,000 đặc trưng với 1164 nút.
-->

---

# Recurrent model

![h:480](assets/img/rnn-arch.svg)

<!--
[1:00] Ba khung hình: 200 ms trước, 100 ms trước và hiện tại. Mỗi khung qua cùng một mạng tích chập.
- LSTM ghép theo thời gian, nên mô hình có thể nhận ra xe đang di chuyển thế nào.
- Phần màu cam (xi nhan) là phần em thêm vào mô hình của DonkeyCar.
-->

---

<!-- _class: title -->
<!-- header: Evaluation and results -->

# 4. Evaluation and results

---

# Test track

<div class="cols" style="grid-template-columns: 1.15fr 0.8fr 1.1fr; align-items: start">
<div>

- Indoor track, blue tape
- Corridor: 2.5 m x 0.3 m
- Two branches, A and B: 0.5&nbsp;m&nbsp;x&nbsp;0.2&nbsp;m
- Six test segments:
  - 2 straight
  - 1 right turn, 1 left turn
  - 2 reversing

</div>
<div>

![h:480](assets/img/track-dimensions.svg)

</div>
<div class="cols" style="gap: 14px">

![h:360](assets/img/track_01.jpg)

![h:360](assets/img/track_04.jpg)

</div>
</div>

<!--
[1:00] Giống cách OpenBot chia đường thử thành sáu đoạn.
- S1: đi thẳng lên, qua nhánh A. S2: đi thẳng xuống, qua nhánh B.
- S3: rẽ phải vào nhánh A. S4: rẽ trái vào nhánh B.
- S5: lùi ra khỏi nhánh A. S6: lùi ra khỏi nhánh B.
- PilotNet: báo cáo cũ chỉ thử bốn đoạn chạy tới (S1 đến S4); lần thử mới có cả hai đoạn lùi.
-->

---

# Data: Noise and recovery

- A careful driver stays in the centre, so the model never sees how to come back
- Noise: randomly steer a car by small amount, driver's steering is recorded
- Recovery: place a car in other direction, then record recover data

![w:1100](assets/img/noise_recovery.svg)

<p class="source">Noise function: OpenBot (Müller and Koltun, 2021). Idea of adding noise while recording: DART (Laskey et al., 2017)</p>

<!--
[2:00] Nói trước tiên: noise ở đây KHÔNG phải nhiễu thêm vào ảnh hay nhãn. Noise làm lệch xe khi đang thu dữ liệu.
- Vấn đề: người lái giỏi luôn đi giữa đường, nên mô hình không có ví dụ nào về cách quay lại khi lệch. Khi tự lái, lỗi nhỏ cộng dồn và xe đi vào chỗ chưa từng thấy.
- Noise: app tự cộng thêm một độ lệch vào steering gửi xuống xe. Mỗi lần kéo dài 1-2 giây, hướng trái hoặc phải ngẫu nhiên, tăng dần rồi giảm về 0, nghỉ 1 giây rồi lặp lại. Tối đa là một nửa steering.
- Người lái thấy xe lệch thì bẻ lại. App chỉ ghi steering của người lái, tức là động tác sửa.
- Trong hình: noise đẩy xe sang phải (màu cam), người lái bẻ trái để về giữa (màu xanh). Chỉ phần của người lái được ghi lại.
- Nếu hỏi người lái phải bẻ lại bao nhiêu: bẻ ngược đúng bằng noise thì xe chỉ hết bị đẩy, vẫn nằm lệch; phải bẻ nhiều hơn một chút, hoặc giữ đến khi noise hết, thì xe mới về giữa.
- Vì sao không ghi noise: nếu ghi steering gửi xuống xe thì mô hình sẽ học cả phần đẩy lệch.
- Recovery: noise chỉ tạo lệch nhỏ. Để có lệch lớn, em đặt xe sát tường hoặc lệch góc rồi lái về giữa.
- Nếu hỏi ngay lúc xe vừa bị đẩy, người chưa kịp phản ứng thì sao: có một số ít khung hình như vậy, steering ghi lại vẫn là của người lái, không phải noise.
-->

---

# Data: Takeover data

- After recording about 1/3 of the data, we trained a first model
- The model drives the car, and a person takes over when it drives wrong
- Only the frames driven by the person are added to the training set
- 2,297 frames, about 5% of the training set

![w:1100](assets/img/takeover.svg)

<p class="source">Similar idea: DAgger (Ross et al., 2011)</p>

<!--
[1:00] Noise và recovery là lỗi do mình tạo ra. Takeover là lỗi thật của mô hình.
- Thu khoảng 1/3 dữ liệu, huấn luyện mô hình đầu tiên, rồi cho xe tự lái bằng Autopilot Session.
- Khi xe lái sai, em gạt cần lái trên tay cầm để giành quyền và đưa xe về. Thả cần ra thì mô hình lái tiếp.
- Chỉ lấy các khung hình do người lái. Phần mô hình tự lái không dùng, vì có cả những lúc nó lái sai.
- Dữ liệu takeover chỉ đưa vào tập huấn luyện, không đưa vào tập kiểm tra.
- Số liệu: 2,297 trên 46,268 khung hình huấn luyện.
- Hai con số 1/3 khác nhau: 1/3 ở đây là lúc huấn luyện mô hình đầu tiên; 1/3 ở slide sau là phần dữ liệu có bật noise.
- Khác DAgger: DAgger lặp lại nhiều vòng và người chỉ gán nhãn; ở đây người lái trực tiếp.
-->

---

<style scoped>li { margin-bottom: 3px; }</style>

# Dataset

- 650 recordings, 56,492 frames, about 31 minutes (forward 19.9, backward 11.5)
- About 1/3 of the dataset is recorded with noise on
- 2,297 frames with takeover (all in training)
- 80% of the recordings for training, 20% for testing
- Many frames are straight: 43% of the forward frames have a steering of exactly 0

![w:920](assets/img/dataset_steering_hist.png)

<!--
[1:00] Biểu đồ: trục ngang là steering (-1 trái, 1 phải), trục dọc là số khung hình.
- Cột cao ở giữa là đi thẳng; hai cột ở hai đầu là bẻ hết lái.
- Khoảng trống quanh 0 là vùng chết của cần gạt tay cầm: dưới 0.12 thì app gửi 0.
- Dữ liệu lệch về đi thẳng, đó là lý do dùng loss tăng trọng số khi rẽ (đã nói ở chương 3).
- So sánh: bài báo OpenBot dùng khoảng 45,000 khung hình, 30 phút.
- Chia theo bản ghi, không chia theo khung hình, vì hai khung hình liền nhau gần như giống nhau.
-->

---

# Metrics

- Distance (%): how much of the segment is driven
- Success (%): segment completed or not
- Collisions: total number in all runs (hits an obstacle or goes outside the tape)
- Inference speed: time per frame on the phone

<!--
[0:45] Các chỉ số theo OpenBot.
-->

---

<style scoped>table { margin: 0; font-size: 22px; } th, td { padding: 7px 8px; white-space: nowrap; } li { margin-bottom: 6px; }</style>

# Test protocol

<div class="cols" style="grid-template-columns: 430px 690px; gap: 32px; margin-bottom: 22px">
<div>

| Segment | What the car does |
|---|---|
| S1 | Straight up, past branch A |
| S2 | Straight down, past branch B |
| S3 | Turns right into branch A |
| S4 | Turns left into branch B |
| S5 | Reverses out of branch A |
| S6 | Reverses out of branch B |

</div>
<div>

![w:690](assets/img/test_segments.svg)

</div>
</div>

- Same track segments, start positions, end positions, turn signal positions for every model
- Tests recorded with a separate camera
- Each model drives each segment 10 times at night and 10 times in the morning

<!--
[0:45] Chỉ nói có quay camera với những lần chạy đã quay thật. Kiểm tra lại: vị trí xuất phát có giống nhau cho mọi mô hình không.
-->

---

# Failure rules

| What happens | Result | Distance |
|---|---|---|
| Car goes outside the tape | Fail, 1 collision | Up to that point |
| Car hits an obstacle | Fail, 1 collision | Up to that point |
| Car misses a turn | Fail | 50% |


<p class="source">Distance for a missed turn and a collision: same rule as OpenBot (Müller and Koltun, 2021)</p>

<!--
[1:00] Nói rõ thế nào là lỗi trước khi đưa ra kết quả.
- Đè lên vạch không tính là lỗi: khi lái thu dữ liệu, em cũng có lúc đè lên vạch. Mô hình học theo người lái, nên với dự án này đó là cách lái bình thường.
- Ra ngoài vạch hoặc đụng vật cản: tính là lỗi, quãng đường tính đến chỗ đó.
- Bỏ lỡ chỗ rẽ: quãng đường tính 50 %. OpenBot cũng vậy: đoạn dài 10 m, bỏ lỡ ngã rẽ thì tính 5 m.
- Nếu hỏi có phải đặt luật dễ cho mô hình không: luật này giống nhau cho cả ba mô hình, nên so sánh giữa chúng vẫn công bằng.
-->

---

# Results: forward, night

| Model | Distance | Success | Collisions | Time per frame |
|---|:-:|:-:|:-:|:-:|
| CIL-Mobile-Fast | **100%** | **100%** | **0** | **4.2 ms** |
| PilotNet | 90% | 80% | 8 | 10.1 ms |
| Recurrent model | 99.6% | 95% | 2 | 12.7 ms |

- 40 runs per model: 4 segments, 10 runs each
- PilotNet: 8 fails, all turn left into B instead of going straight, then hit the obstacle
- Recurrent model: 2 fails, outside the tape at the end of the straight to B

<!--
[1:00] CIL không lỗi lần nào và cũng nhanh nhất. Chi tiết từng đoạn ở slide dự phòng.
- PilotNet: chỉ lỗi ở đoạn đi thẳng tới B, tự rẽ trái dù xi nhan tắt. Quãng đường đoạn này là 60 %, ba đoạn còn lại 100 %, trung bình 90 %.
- Mô hình hồi quy: 2 lỗi trong 40, đều ở đoạn đi thẳng tới B, ra ngoài vạch ở cuối đoạn. Quãng đường đoạn này 98.4 %, ba đoạn còn lại 100 %, trung bình 99.6 %.
- PilotNet có 8 va chạm: cả 8 lần xe rẽ nhầm vào B rồi đụng vật cản. Quãng đường vẫn tính 50 % vì là rẽ sai.
- Thời gian: trung vị mỗi khung hình, mô hình tiến, trên điện thoại.
-->

---

# Results: forward, morning

| Model | Distance | Success | Collisions | Time per frame |
|---|:-:|:-:|:-:|:-:|
| CIL-Mobile-Fast | **98.7%** | **92.5%** | **3** | **4.4 ms** |
| PilotNet | 97.0% | 77.5% | 9 | 10.6 ms |
| Recurrent model | **98.7%** | **92.5%** | **3** | 12.1 ms |

- The right turn into A is harder in the morning: 3 to 4 fails for every model
- In all these fails, the car hits the obstacle at the turn
- PilotNet also fails 4 times on the straight to B and once on the left turn into B

<!--
[1:00] Số lần thành công lấy từ bảng buổi sáng trong báo cáo. CIL và hồi quy bằng nhau: 37/40. PilotNet 31/40.
- Khác ban đêm rõ nhất ở đoạn rẽ phải vào A (S3): CIL 7/10, PilotNet 6/10, hồi quy 7/10. Ban đêm cả ba đều 10/10.
- Nguyên nhân có thể: ánh sáng từ cửa sổ làm đường thử trông khác đi ở chỗ rẽ này. Đây là suy đoán, chưa kiểm chứng.
- Tất cả lần lỗi ở S3 đều là đụng vật cản ngay chỗ rẽ; phần đi thẳng trước đó vẫn tốt.
- Quãng đường là ước lượng từ sơ đồ đường thử: đụng ở 2.3 m trên 2.8 m (2.3 m hành lang + 0.5 m nhánh) = 82 %. S3: CIL và hồi quy 94.6 %, PilotNet 92.9 %.
- PilotNet, 9 lần lỗi: S2 ra ngoài vạch 3 lần và đụng vật cản 1 lần; S3 đụng 4 lần; S4 đụng 1 lần. Ra ngoài vạch cũng tính là va chạm, nên tổng 9.
- PilotNet, quãng đường: S2 96.8 % (tính lỗi xảy ra ở chỗ rẽ B, 2.3 m trên 2.5 m = 92 %), S3 92.9 %, S4 98.2 %, trung bình 97.0 %.
- Nếu hỏi vì sao ban đêm PilotNet chỉ 90 %: ban đêm xe rẽ nhầm vào B nên mỗi lần tính 50 %; buổi sáng xe không rẽ nhầm.
-->

---

# Results: reverse, night

| Model | Distance | Success | Collisions | Time per frame |
|---|:-:|:-:|:-:|:-:|
| CIL-Mobile-Fast | **91.1%** | **80%** | **4** | **6.0 ms** |
| PilotNet | 88.3% | 65% | 7 | 7.5 ms |
| Recurrent model | **91.1%** | **80%** | **4** | 11.7 ms |

- 20 runs per model: 2 segments, 10 runs each
- CIL-Mobile-Fast and the recurrent model: in all fails, the car hits the obstacle at the start of the turn
- PilotNet: only 3/10 out of B; it finishes the turn, then goes outside the tape

<!--
[0:45] CIL 8 + 8, hồi quy 9 + 7 (theo báo cáo), PilotNet 10 + 3. Không mô hình nào lùi ra khỏi B tốt hơn A.
- PilotNet: log đêm 29/12 có đúng 20 lần chạy lùi.
- Thời gian của CIL và hồi quy: trung vị của mô hình lùi, theo báo cáo.
- CIL và hồi quy: 4 lỗi mỗi mô hình, đều đụng vật cản.
- PilotNet lùi ra khỏi B: xe rẽ xong và đã thẳng hàng với vạch, nhưng khi chuyển từ rẽ sang đi thẳng thì lệch dần ra ngoài vạch.
- Quãng đường (ước lượng): đoạn lùi dài 0.9 m = 0.5 m trong nhánh + khoảng 0.4 m đi thẳng sau khi rẽ. CIL và hồi quy đụng lúc bắt đầu rẽ: 0.5 / 0.9 = 56 % cho mỗi lần lỗi.
- PilotNet đi được xa hơn trong mỗi lần lỗi, khoảng 0.6 m: 0.6 / 0.9 = 67 %. Nhưng lỗi nhiều hơn nên trung bình vẫn thấp hơn: ra khỏi A 100 %, ra khỏi B 76.7 %.
- Ra ngoài vạch cũng tính là va chạm, nên PilotNet có 7 va chạm.
-->

---

# Results: reverse, morning

| Model | Distance | Success | Collisions | Time per frame |
|---|:-:|:-:|:-:|:-:|
| CIL-Mobile-Fast | **93.3%** | **85%** | **3** | **6.5 ms** |
| PilotNet | 86.7% | 60% | 8 | 7.3 ms |
| Recurrent model | **93.3%** | **85%** | **3** | 11.4 ms |

- Same kinds of fails as at night
- PilotNet: 10/10 out of A, but only 2/10 out of B

<!--
[0:45] CIL 8 + 9, hồi quy 8 + 9 (theo báo cáo), PilotNet 10 + 2.
- CIL và hồi quy: 3 lỗi mỗi mô hình, đều đụng vật cản. PilotNet: 8 lỗi, ra ngoài vạch như ban đêm.
- Quãng đường tính như slide ban đêm. PilotNet: ra khỏi A 100 %, ra khỏi B 73.3 %; 8 va chạm đều là ra ngoài vạch.
-->

---

# Results: all tests

| Model | Distance | Success | Collisions | Time per frame |
|---|:-:|:-:|:-:|:-:|
| CIL-Mobile-Fast | **97.0%** | **91.7%** | **10** | **5.0 ms** |
| PilotNet | 91.5% | 73.3% | 32 | 9.4 ms |
| Recurrent model | 96.8% | 90.0% | 12 | 12.1 ms |

- 120 runs per model: forward and reverse, night and morning
- Single frame or sequence: almost the same driving, but the single frame is 2.4 times faster
- Large or small model: the largest model, PilotNet, has the most fails
- Best model for our car: CIL-Mobile-Fast

<!--
[1:30] Slide quan trọng nhất. Trả lời hai câu hỏi so sánh ở phần đóng góp.
- Thành công trên 120 lần chạy: CIL 110, hồi quy 108, PilotNet 88. Quãng đường là trung bình của 120 lần chạy.
- Một khung hình hay chuỗi: CIL và hồi quy chỉ chênh 2 lần trên 120, quá ít để nói mô hình nào lái tốt hơn. Khác biệt rõ là tốc độ: 5.0 so với 12.1 ms (khoảng 2.4 lần).
- Mô hình lớn hay nhỏ: PilotNet 9.6 triệu tham số, lớn gấp 7 lần CIL, nhưng lỗi nhiều nhất (32).
- Ba mô hình khác nhau cả kiến trúc, và mỗi mô hình chỉ huấn luyện một lần, nên kết luận chỉ đúng cho ba mô hình này.
- Nếu hỏi vì sao số va chạm bằng số lần lỗi: lần lỗi nào xe cũng ra ngoài vạch hoặc đụng vật cản. Thành công cho biết lỗi bao nhiêu lần, quãng đường cho biết xe đi được bao xa.
- Thời gian là trung bình của bốn phần thử, tính theo số lần chạy (40, 40, 20, 20).
-->

---

# Offline metrics and real driving

| Forward models | Steering within 0.1 | Steering direction | Success on the track |
|---|:-:|:-:|:-:|
| CIL-Mobile-Fast | 37.6% | 73.3% | **96.3%** |
| PilotNet | 34.9% | 71.2% | 78.8% |
| Recurrent model | **42.9%** | **77.4%** | 93.8% |

- Offline: predictions compared with the driver's steering on 6,000 test frames
- Best offline: the recurrent model, but on the track it is not better than CIL-Mobile-Fast
- PilotNet is the worst in both
- Offline metrics are not enough to choose a model: we must test on the car

<p class="source">Offline metrics: OpenBot (Müller and Koltun, 2021). Same finding: Codevilla et al., 2018</p>

<!--
[1:00] Số offline lấy từ báo cáo. Thành công là của mô hình tiến, đêm và sáng, 80 lần chạy: CIL 77, PilotNet 63, hồi quy 75.
- Steering within 0.1: phần trăm khung hình mà steering dự đoán lệch không quá 0.1 so với người lái. Steering direction: dự đoán đúng hướng trái/phải.
- Hồi quy hơn CIL 5.3 điểm offline, nhưng trên đường thử không hơn (75 so với 77 lần). Chênh 2 lần là nhỏ, nên nói "không tốt hơn", đừng nói "kém hơn".
- PilotNet kém nhất ở cả hai bên, nên offline không phải vô ích, chỉ là không đủ.
- Vì sao: offline chỉ đoán từng khung hình đã ghi; trên xe, lỗi nhỏ cộng dồn và làm thay đổi những gì xe thấy tiếp theo.
- Mô hình lùi: báo cáo chỉ có số offline của CIL và hồi quy, hồi quy cũng tốt hơn (41.6 % so với 40.9 %, hướng 80.2 % so với 75.1 %).
-->

---

# Full track

<video src="assets/video/full_track.mp4" poster="assets/video/full_track.jpg" height="495" controls muted playsinline></video>

<!--
[1:00] Vừa chiếu vừa nói.
-->

---

<!-- _class: title -->
<!-- header: Extension: driver assistance -->

# 5. Extension: driver assistance

---

# Introduction

<div class="cols top">
<div>

- Two extra functions, using only the phone's camera:
  - Obstacle detection: warns or stops the car
  - Lane departure warning: warns left or right
- The car and the firmware stay the same
- Idea from OpenBot paper
</div>
<div>

![](assets/img/app_lane_and_object_warning_crop.jpg)

</div>
</div>

<!--
[0:45] Đây là phần mở rộng, nói ngắn. Ý tưởng: cùng điện thoại này có thể cảnh báo tài xế trên xe thật, em mới thử trên xe RC.
-->

---

# Comparison with OpenBot-Fleet

| | OpenBot-Fleet | This thesis |
|---|---|---|
| Purpose | Drive to a goal | Warn about obstacles and lanes |
| Depth model for labels | MiDaS | Depth Anything V2 |
| Classes | Floor | Floor, **lane tape**, other |
| Network | U-Net, 64 x 32 image | U-Net, 256 x 96 image |
| Images in the dataset | About 1 million | 8,968 |
| Use of the result | Input to a driving policy | Two simple rules |

<p class="source">Source: Müller et al., OpenBot-Fleet, 2024</p>

<!--
[1:00] Ý tưởng lấy từ OpenBot-Fleet: tự tạo nhãn mặt sàn từ ảnh độ sâu, rồi dạy một mạng U-Net nhỏ.
- Điểm khác chính: em thêm lớp băng dính làn đường, và dùng kết quả để cảnh báo thay vì để lái.
- Fleet có nhiều ảnh hơn vì thu từ 72 người ở nhiều nhà khác nhau. Em chỉ có một đường thử.
-->

---

# Automatic labels

<div class="cols" style="grid-template-columns: repeat(4, 1fr); gap: 18px; margin-bottom: 28px">
<div>

![](assets/img/floor_label_steps_frame.png)

<p class="label">1. Image</p>
</div>
<div>

![](assets/img/floor_label_steps_depth.png)

<p class="label">2. Depth</p>
</div>
<div>

![](assets/img/floor_label_steps_ratio.png)

<p class="label">3. Rough floor</p>
</div>
<div>

![](assets/img/floor_label_steps_mask.png)

<p class="label">4. Final floor</p>
</div>
</div>

- Depth Anything V2 estimates the depth of the image
- The floor is where the depth changes evenly
- GrabCut makes the edges of the floor more exact
- Blue pixels on the floor are the lane tape
- No image was labelled by hand

<!--
[1:00] Vật đứng thẳng thì độ sâu gần như không đổi theo chiều dọc, còn mặt sàn thì đổi đều. Nhờ vậy tách được sàn.
- Chạy trên máy tính, chỉ dùng để tạo nhãn. Điện thoại chỉ chạy U-Net.
- Giới hạn: nhãn không được kiểm tra từng ảnh, nên lỗi của nhãn mô hình cũng học theo.
-->

---

# Model architecture

![h:420](assets/img/unet-arch.svg)

- Small U-Net, 0.5 million parameters
- Each pixel is floor, lane tape or other

<!--
[0:30] Dùng cùng ảnh đầu vào 256 x 96 như mô hình lái. 489.443 tham số.
-->

---

# Results

<div class="cols top">
<div>

| Test on the car | Success |
|---|:-:|
| Obstacle, light on | 10/10 |
| Obstacle, light off | 10/10 |
| Lane warning | 10/10 |

- Mean IoU: 0.852 against the automatic labels
- 14.1 ms per frame on the phone's GPU
- Small, low obstacles can be missed

</div>
<div>

![](assets/img/unet_preview_rows.png)

<p class="label">Image, automatic label, prediction</p>
</div>
</div>

<!--
[1:00] IoU đo so với nhãn tự động, không phải nhãn làm tay.
- Vật cản thử là giỏ đồ và túi, đều to. Chạy vừa thì dừng cách khoảng 3 cm; chạy nhanh thì vẫn chạm nhẹ.
- Chạy GPU 14.1 ms, CPU 35.1 ms, NPU 19.2 ms.
-->

---

# Demo

<video src="assets/video/warning_demo.mp4" poster="assets/video/warning_demo.jpg" height="495" controls muted playsinline></video>

<!--
[0:45] Màn hình điện thoại trên xe, video 31 giây. Vừa chiếu vừa nói.
- Hình nhỏ góc trái dưới là kết quả phân đoạn: xanh lá là sàn, xanh dương là băng dính, đỏ là thứ khác.
- "OBSTACLE STOP": phía trước không còn đủ sàn trống, xe phanh. "LANE": băng dính ở ngay trước xe, mũi tên chỉ phía bị lệch.
- "AUTOPILOT OFF" vì ở đây người lái điều khiển xe, hệ thống chỉ cảnh báo và phanh.
-->

---

<!-- _class: title -->
<!-- header: Conclusion -->

# 6. Conclusion

---

# Limitations and future work

<div class="cols top">
<div>

## Limitations

- One indoor track, one car, one phone
- Each model is trained only once
- The camera faces forward, so the car cannot see behind when it reverses

</div>
<div>

## Future work

- Larger tracks, other rooms, outdoors
- Train each model several times, and test without noise, recovery and takeover data
- Add a rear camera for reversing

</div>
</div>

<!--
[1:00] Mỗi hạn chế bên trái đi với một hướng phát triển bên phải.
- Một đường thử: chưa biết mô hình có chạy được ở nơi khác không.
- Huấn luyện một lần: khác biệt nhỏ giữa các mô hình có thể do ngẫu nhiên. Chưa đo riêng tác dụng của noise, recovery, takeover và loss tăng trọng số.
- Khi lùi, camera nhìn về phía trước, ngược hướng xe đi. Đây là khó khăn chung của cả ba mô hình khi lùi.
- Cảnh báo vật cản: thử 20 lần với hai vật cản lớn. Chạy nhanh thì xe vẫn chạm nhẹ trước khi dừng, vì ngưỡng dừng chưa phụ thuộc tốc độ.
- Nếu hỏi thêm: mô hình tự chọn throttle nên các xe chạy tốc độ khác nhau; quãng đường là ước lượng từ sơ đồ đường thử.
-->

---

# Summary

- A smartphone can drive a small car with only its camera, trained on about 31 minutes of driving
- CIL-Mobile-Fast is the best choice: 110 of 120 runs completed, 5.0 ms per frame
- A sequence of frames did not drive better than a single frame, and was slower
- A larger model did not drive better than a smaller one
- Offline metrics are not enough: the model must be tested on the car
- The same camera can also warn about obstacles and lanes: 30 of 30 tests

<!--
[1:00] Quay lại các đóng góp ở đầu bài.
- Xe khoảng $114, chưa tính điện thoại.
- CIL 110/120, hồi quy 108/120, PilotNet 88/120. CIL và hồi quy lái gần như nhau, CIL nhanh hơn 2.4 lần.
- "Không tốt hơn" chỉ đúng cho ba mô hình này, trên đường thử này.
- Cảnh báo: vật cản 20/20, lệch làn 10/10.
-->

---

<!-- _class: title -->

# Thank you

---

<!-- _class: title -->
<!-- header: Backup -->

# Backup slides

---

# System architecture

![h:495](assets/img/system-architecture.svg)

<!--
[1:30] Đi theo một vòng: camera, mô hình trên điện thoại, lệnh steering/throttle, vi điều khiển, servo và ESC.
-->

---

# Firmware design

![w:1100](assets/img/firmware_design.svg)

<!--
Vòng lặp: đọc lệnh, kiểm tra heartbeat, xuất xung.
- Điện thoại gửi heartbeat mỗi 250 ms. Mất tín hiệu 750 ms thì xe dừng.
- Lệnh dạng chữ: c<steering>,<throttle>, giá trị từ -255 đến 255. Xung điều khiển 50 Hz.
- Đổi bo khác thì chỉ viết lại phần này, giữ nguyên lệnh.
-->

---

<!-- _class: small -->

# PilotNet: NVIDIA and OpenBot

| | NVIDIA (original) | OpenBot (used in this thesis) |
|---|---|---|
| Image size | 66 x 200 | 96 x 256 |
| 5 convolutional layers | 24, 36, 48, 64, 64 filters | Same |
| After the convolutional layers | Flatten (about 1,164 values) | Flatten (8,000 values), then **FC 1164** |
| Last FC layers | 100, 50, 10 | Same |
| Turn signal input | No | **Yes** |
| Output | 1: steering | 2: steering and throttle |
| Batch normalisation | Not mentioned | Yes |
| Parameters | About 250 thousand | **9.6 million** |

- The FC 1164 layer has 8,000 x 1,164 = 9.3 million parameters: 97% of the model

<p class="source">Sources: Bojarski et al., End to End Learning for Self-Driving Cars, 2016; OpenBot source code</p>

<!--
Ý chính: OpenBot giữ phần tích chập của NVIDIA, thêm xi nhan và một lớp FC rất lớn.
- Trả lời ngắn: "Em dùng bản của OpenBot. Bản này giữ các lớp tích chập của NVIDIA, thêm đầu vào xi nhan và một lớp fully connected lớn."
- Trải phẳng (flatten): xếp bản đồ đặc trưng thành một danh sách số. Bước này không có tham số nào để học.
- Lớp FC: mỗi số đầu vào nối với mọi nút, mỗi đường nối là một tham số. 8,000 số nối với 1,164 nút nên thành 9.3 triệu.
- NVIDIA ghi "1164 neurons" ở bước flatten, rồi nối thẳng vào lớp FC 100. OpenBot hiểu 1164 là một lớp FC thật.
- Em đếm lại bản gốc không có lớp FC 1164: khoảng 252 nghìn, khớp với 250 nghìn trong bài báo. Tính theo kích thước lớp thì flatten là 64 x 1 x 18 = 1,152, gần với 1,164 ghi trong hình.
- Vì sao flatten của OpenBot lớn hơn (8,000): ảnh vào lớn hơn nên bản đồ đặc trưng cuối là 64 x 5 x 25, thay vì 64 x 1 x 18.
- Hai đầu ra: code gốc của OpenBot là bánh trái/phải; em dùng thành steering và throttle.
- Tốc độ trên điện thoại: PilotNet 9.4 ms, CIL-Mobile-Fast 5.0 ms, mô hình hồi quy 12.1 ms mỗi khung hình (trung bình bốn phần thử).
-->

---

<!-- _class: small -->

# Results per segment: forward, night

| Successful runs | CIL-Mobile-Fast | PilotNet | Recurrent model |
|---|:-:|:-:|:-:|
| Straight to A | 10/10 | 10/10 | 10/10 |
| Straight to B | **10/10** | **2/10** | **8/10** |
| Right turn into A | 10/10 | 10/10 | 10/10 |
| Left turn into B | 10/10 | 10/10 | 10/10 |
| Total | **40/40 (100%)** | 32/40 (80%) | 38/40 (95%) |
| Distance, straight to B | **100%** | 60% | 98% |

- PilotNet: 8 times, it turns left into B instead of going straight
- Recurrent model: 2 times, it goes outside the tape at the end of the straight to B

<!--
CIL không lỗi lần nào. Khác biệt lớn nhất là đoạn đi thẳng tới B.
- PilotNet: 8 lần lỗi đều là tự rẽ trái ở ngã rẽ B, dù xi nhan tắt. Tính 50 % quãng đường mỗi lần: (2 x 100 + 8 x 50) / 10 = 60 %.
- Mô hình hồi quy: 2 lần ra ngoài vạch ở lối ra cuối, sau khi đã đi gần hết đoạn: 2.3 m trên 2.5 m = 92 %. (8 x 100 + 2 x 92) / 10 = 98.4 %.
- Ra ngoài vạch hoặc đụng vật cản đều tính là 1 va chạm: PilotNet 8, hồi quy 2.
-->

---

<!-- _class: small -->

# Results per segment: forward, morning

| Successful runs | CIL-Mobile-Fast | PilotNet | Recurrent model |
|---|:-:|:-:|:-:|
| Straight to A | 10/10 | 10/10 | 10/10 |
| Straight to B | 10/10 | 6/10 | 10/10 |
| Right turn into A | **7/10** | **6/10** | **7/10** |
| Left turn into B | 10/10 | 9/10 | 10/10 |
| Total | **37/40 (92.5%)** | 31/40 (77.5%) | **37/40 (92.5%)** |
| Distance, straight to B | 100% | 97% | 100% |
| Distance, right turn into A | 95% | 93% | 95% |
| Distance, left turn into B | 100% | 98% | 100% |

- All fails at the two turns: the car hits the obstacle
- PilotNet, straight to B: 3 times outside the tape, 1 time hits the obstacle

---

<!-- _class: small -->

# Results per segment: reverse

| Successful runs | CIL-Mobile-Fast | PilotNet | Recurrent model |
|---|:-:|:-:|:-:|
| Night: out of A | 8/10 | **10/10** | 9/10 |
| Night: out of B | **8/10** | 3/10 | 7/10 |
| Night: total | **16/20 (80%)** | 13/20 (65%) | **16/20 (80%)** |
| Morning: out of A | 8/10 | **10/10** | 8/10 |
| Morning: out of B | **9/10** | 2/10 | **9/10** |
| Morning: total | **17/20 (85%)** | 12/20 (60%) | **17/20 (85%)** |

- CIL-Mobile-Fast and the recurrent model: all fails hit the obstacle
- PilotNet, out of B: the car finishes the turn, then goes outside the tape

---

# Data collection

<div class="cols top">
<div>

- 650 recordings, about 31 minutes
- Morning, afternoon and evening light
- Normal, noise, recovery and takeover driving

</div>
<div>

![](assets/img/morning_ride.png)

![](assets/img/night_ride_1.png)

</div>
</div>

<!--
[1:30] Vì sao cần dữ liệu recovery và takeover: để xe biết sửa khi đi lệch.
-->

---

# Obstacle and lane warning

- Obstacle: not enough free floor in front of the car, so it warns or stops
- Lane: the lane tape is right in front of the car, so it warns left or right
- No lane warning while the turn signal is on

<!--
[1:30] Vật cản: ít hơn 30 trong 96 hàng trống trong 100 ms thì dừng. Làn: có ít nhất 30 điểm ảnh băng dính ngay trước xe thì cảnh báo, không tự lái.
-->

<!-- Keep this line on the last slide: it starts and stops the videos. -->
<script src="assets/video.js"></script>

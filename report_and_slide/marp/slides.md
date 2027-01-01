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
- Đủ nhanh: mô hình lái CIL-Mobile-Fast 4.8 ms trên CPU, mạng phân đoạn 14.1 ms trên GPU (Xiaomi 14T).
- Chi phí: thân xe OpenBot dưới $50, xe của em khoảng $114, chưa tính điện thoại.
- Xe thật: đặt điện thoại sau kính lái, nhìn ra đường, để cảnh báo tài xế. Em mới thử ý tưởng này trên xe RC, ở phần mở rộng.
-->

---

# Contributions

- A small electric car with Ackermann steering, similar to a real car (about $114)
- A software stack based on OpenBot that lets the smartphone control the car
- Three trained driving models: two single-frame models and one sequence model
- Experiments comparing single-frame with sequence models, and large with small models
- Extension: obstacle and lane warnings using only the phone's camera
TODO: hinh anh chiec xe, 1 vai anh app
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
| Model input | Single frame + turn command | Single frame or sequence | Single frame or sequence, + turn command |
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
<div class="alt"><span class="pic"><img src="assets/img/alt_orange_pi.jpg"></span><span>or Android based dev board</span></div>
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
<div class="alt"><span class="pic"><img src="assets/img/alt_custom_board.png"></span><span>or custom board</span></div>
</div>
</div>
<div class="link">
<div class="name">Control signal (PWM)</div>
<div class="arrow"></div>
<div class="other">or CAN, WiFi</div>
</div>
<div class="layer">
<h2>Control</h2>
<div class="ours"><div><img src="assets/img/esc.jpg"><img src="assets/img/servo.jpg"></div>ESC, steering servo</div>
<div class="other">
<div class="alt"><span class="pic"><img src="assets/img/alt_h_bridge.jpg"></span><span>or H-bridge</span></div>
<div class="alt"><span class="pic"><img src="assets/img/alt_openbot_body.jpg"></span><span>or OpenBot DIY body</span></div>
<div class="alt"><span class="pic"><span class="noimg">TODO</span></span><span>or robot arm</span></div>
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
- 1 model for foward, 1 model for reverse

<!--
[1:00] Không nói sâu về thu thập dữ liệu, vì cách làm theo OpenBot. Chi tiết ở slide dự phòng.
- Dữ liệu, noise và recovery nói ở chương 4, sau slide đường chạy.
-->

---

# Turn signal as a command

<div class="cols top">
<div>

- At a junction, the same image can mean go straight or turn
- The turn signal tells the model which way to go

| Signal | Command |
|---|:-:|
| Left | -1 |
| Off (straight) | 0 |
| Right | 1 |
| Reverse | 2 |

</div>
<div class="todo">TODO: animation</div>
</div>

<!--
[1:30] Ý tưởng conditional imitation learning (Codevilla et al., 2018), OpenBot cũng dùng.
- Người lái bật xi nhan khi thu dữ liệu, nên mô hình học được xi nhan đi với hướng rẽ nào.
- Lệnh reverse (2) là phần em thêm, dùng cho mô hình chạy lùi.
-->

---

# Loss function

- Many frames are straight, so a model can ignore turns and still get a low error
- OpenBot's idea: errors in turns count more

$$
L = w^2 \, \Delta s^2 + \frac{\Delta s^2 + \Delta t^2}{2}, \qquad w = |s| + 0.05
$$

- $s$: steering, $t$: throttle, $\Delta$: error
- First part: steering error, larger weight in sharp turns
- Second part: normal error on steering and throttle, for every frame

<!--
[1:30] Ví dụ: cùng sai steering 0.2. Khi đi thẳng, phần đầu là 0.0001; khi rẽ hết lái là 0.0441, lớn hơn khoảng 440 lần.
- Tính cả phần thứ hai thì tổng loss là 0.0201 và 0.0641, tức khoảng 3 lần. Đừng nói cả loss lớn hơn 440 lần.
- Ý tưởng của OpenBot, em viết lại cho steering và throttle thay vì bánh trái/phải.
- Cả ba mô hình dùng chung loss này.
-->

---

# Three models

| | CIL-Mobile-Fast | PilotNet | Recurrent model |
|---|---|---|---|
| Architecture from | OpenBot | OpenBot (NVIDIA) | DonkeyCar |
| Input | 1 frame | 1 frame | 3 frames over 200 ms |
| Parameters | 1.3 million | 9.6 million | 0.5 million |
| Turn signal input | Yes | Yes | **Added in this thesis** |
| Turn-weighted loss | OpenBot's idea | OpenBot's idea | **OpenBot's idea, added** |

- Single frame or sequence?
- Large or small model?

<!--
[1:30] Hai câu hỏi này được trả lời ở phần kết quả.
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
- PilotNet: báo cáo cũ chỉ thử bốn đoạn chạy tới (S1 đến S4). Kiểm tra lại với lần thử mới.
-->

---

# Noise and recovery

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

# Takeover data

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

# Dataset

- 650 recordings, 56,492 frames, about 31 minutes (forward 19.9, backward 11.5)
- About 1/3 of the dataset is recorded with noise on
- 80% of the recordings for training, 20% for testing
- Many frames are straight: 43% of the forward frames have a steering of exactly 0

![w:960](assets/img/dataset_steering_hist.png)

<!--
[1:00] Biểu đồ: trục ngang là steering (-1 trái, 1 phải), trục dọc là số khung hình.
- Cột cao ở giữa là đi thẳng; hai cột ở hai đầu là bẻ hết lái.
- Khoảng trống quanh 0 là vùng chết của cần gạt tay cầm: dưới 0.12 thì app gửi 0.
- Dữ liệu lệch về đi thẳng, đó là lý do dùng loss tăng trọng số khi rẽ (đã nói ở chương 3).
- So sánh: bài báo OpenBot dùng khoảng 45,000 khung hình, 30 phút.
- Chia theo bản ghi, không chia theo khung hình, vì hai khung hình liền nhau gần như giống nhau.
-->

---

# Metrics and test protocol

- Distance (%): how much of the segment is driven
- Success (%): segment completed or not
- Collisions: number per segment
- Inference speed: time per frame on the phone
- Same track segments and start positions for every model
- Tests recorded with a separate camera
- TODO: trials per model, collision rule

<!--
[1:30] Các chỉ số theo OpenBot. Chỉ nói có quay camera với những lần chạy đã quay thật. Kiểm tra lại: vị trí xuất phát có giống nhau cho mọi mô hình không.
-->

---

# Full track

<video src="assets/video/full_track.mp4" poster="assets/video/full_track.jpg" height="495" controls muted playsinline></video>

<!--
[1:00] Vừa chiếu vừa nói.
-->

---

# Results

| Model | Distance | Success | Collisions | Time per frame |
|---|:-:|:-:|:-:|:-:|
| CIL-Mobile-Fast | TODO | TODO | TODO | TODO |
| PilotNet | TODO | TODO | TODO | TODO |
| Recurrent model | TODO | TODO | TODO | TODO |

- TODO: single frame or sequence?
- TODO: large or small model?

<!--
[2:30] Slide quan trọng nhất. Trả lời hai câu hỏi so sánh ở phần đóng góp.
-->

---

# Offline metrics and real driving

- TODO: which model is best offline
- TODO: which model is best on the track
- TODO: do they agree?

<!--
[1:00] Theo báo cáo cũ thì hai bên không khớp. Kiểm tra lại với kết quả mới.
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

<video src="assets/video/object_demo.mp4" poster="assets/video/object_demo.jpg" height="495" controls muted playsinline></video>

<!--
[0:45] Vừa chiếu vừa nói.
-->

---

<!-- _class: title -->
<!-- header: Conclusion -->

# 6. Conclusion

---

# Limitations and future work

- One indoor track, one car, one phone
- Each model trained only once
- Future: rear camera for reversing
- Future: larger tracks and outdoor driving

<!--
[1:00]
-->

---

# Summary

- A smartphone can drive a small car with only its camera
- TODO: main result of the model comparison
- The same camera can also warn about obstacles and lanes

<!--
[1:00] Quay lại các đóng góp ở đầu bài.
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

// Listings here may be longer than a page.
#show figure.where(kind: raw): set block(breakable: true)

= Selected Source Code <ch:appendix-code>

This appendix lists longer parts of the source code that the chapters describe. The
listings are taken from the project's repository; comments were shortened and some long
lines were wrapped to fit the page, and parts not discussed in the text are marked as
omitted.

== Firmware: serial messages <sec:app-code-serial>
The board collects the characters of a message until the newline, then dispatches it by its
first character (@sec:fw-protocol). The drive values are clipped to $plus.minus 255$, and
the third field of the indicator message is optional.

#figure(
  ```cpp
  void on_serial_rx() {
    char c = Serial.read();
    if (c == '\r') return;
    if (c == '\n') {
      msg_buf[msg_idx] = '\0';
      parse_msg();
    } else if (header == 0) {
      header = c;                       // first character: message type
    } else if (msg_idx < (int)sizeof(msg_buf) - 1) {
      msg_buf[msg_idx++] = c;
    }
  }

  void parse_msg() {
    switch (header) {
      case 'c': process_ctrl_msg(); break;
      case 'h': process_heartbeat_msg(); break;
      case 'i': process_indicator_msg(); break;
      case 'f': process_feature_msg(); break;
    }                                   // unknown messages are ignored
    msg_idx = 0;
    header = 0;
  }

  void process_ctrl_msg() {             // c<steering>,<throttle>
    char *tmp = strtok(msg_buf, ",:");
    if (tmp == NULL) return;
    int steering = atoi(tmp);
    tmp = strtok(NULL, ",:");
    if (tmp == NULL) return;
    int throttle = atoi(tmp);
    ctrl_steering = constrain(steering, -CTRL_MAX, CTRL_MAX);
    ctrl_throttle = constrain(throttle, -CTRL_MAX, CTRL_MAX);
  }

  void process_heartbeat_msg() {        // h<ms>
    heartbeat_interval = atol(msg_buf);
    heartbeat_time = millis();
  }

  void process_indicator_msg() {        // i<left>,<right>[,<reverse>]
    char *tmp = strtok(msg_buf, ",:");
    if (tmp == NULL) return;
    indicator_left = atoi(tmp);
    tmp = strtok(NULL, ",:");
    if (tmp == NULL) return;
    indicator_right = atoi(tmp);
    tmp = strtok(NULL, ",:");           // optional: reverse light
    indicator_reverse = tmp == NULL ? 0 : atoi(tmp);
  }
  ```,
  caption: [Reception and parsing of the serial messages in the firmware.],
) <lst:fw-serial>

== Firmware: main loop and steering <sec:app-code-loop>
On every pass of the main loop, the board reads the pending serial characters, stops the
car if the heartbeat has timed out, and writes the steering and throttle pulses. The
steering command is converted separately on each side of the centre, so that zero always
gives straight wheels (@sec:fw-actuators).

#figure(
  ```cpp
  #define SERVO_LEFT_US 1550    // wheels at the left stop
  #define SERVO_CENTER_US 1320  // wheels straight
  #define SERVO_RIGHT_US 1080   // wheels at the right stop

  void write_steering(int steering) {
    int us = steering >= 0
        ? map(steering, 0, CTRL_MAX, SERVO_CENTER_US, SERVO_RIGHT_US)
        : map(steering, -CTRL_MAX, 0, SERVO_LEFT_US, SERVO_CENTER_US);
    write_pulse_us(PIN_STEERING_SERVO, us);
  }

  void loop() {
    while (Serial.available()) on_serial_rx();

    if (heartbeat_time != 0
        && millis() - heartbeat_time <= heartbeat_interval) {
      if (source != SRC_PHONE) {        // drop what the gamepad left on
        indicator_left = 0;
        indicator_right = 0;
        indicator_reverse = 0;
      }
      source = SRC_PHONE;
    // (optional gamepad fallback omitted)
    } else {                            // heartbeat timed out: stop
      source = SRC_NONE;
      ctrl_steering = 0;
      ctrl_throttle = 0;
      indicator_left = 0;
      indicator_right = 0;
      indicator_reverse = 0;
    }

    write_steering(ctrl_steering);
    write_throttle(ctrl_throttle);

    static unsigned long display_time = 0;
    if (millis() - display_time >= 20) {
      update_display();
      display_time = millis();
    }
  }
  ```,
  caption: [Steering conversion and main loop of the firmware.],
) <lst:fw-loop>

== Android: driving step of the Autopilot Session screen <sec:app-code-drive>
For every processed camera frame, the Autopilot Session screen decides who drives: the
person during a takeover (@lst:takeover), nobody during the pause after a change of
direction, or the active model (@sec:app-session). The throttle sent with the model's
steering depends on the throttle mode, and its sign on the direction.

#figure(
  ```java
  if (isTakenOver()) {
    source = "human";                   // the person drives
    sent = humanControl;
    handleDriveCommand(sent);
  } else if (SystemClock.elapsedRealtime() < switchUntilMs) {
    source = "pause";                   // stop before the other model
    sent = new Control(0, 0);
    handleDriveCommand(sent);
  } else if (net == null) {
    source = "none";                    // no model for this direction
    sent = new Control(0, 0);
    handleDriveCommand(sent);
  } else {
    source = "model";
    prediction = predict(net, input, seq);
    sent = new Control(prediction.getSteering(),
                       throttleFor(prediction, reverse));
    handleDriveCommand(sent);
  }
  // (logging omitted)

  private float throttleFor(Control prediction, boolean reverse) {
    final float throttle;
    switch (throttleMode) {
      case FIXED:
        throttle = reverse ? -fixedThrottle : fixedThrottle;
        break;
      case MANUAL:
        throttle = humanControl.getThrottle();
        break;
      default:                          // MODEL
        throttle = prediction.getThrottle();
    }
    // The indicator decides the direction, the throttle only the speed.
    return reverse ? Math.min(throttle, 0) : Math.max(throttle, 0);
  }
  ```,
  caption: [Driving step and throttle selection of the Autopilot Session screen
    (`AutopilotSessionFragment`, abridged).],
) <lst:drive>

== Recurrent model <sec:app-code-rnn>
The recurrent model of @sec:rnn, defined with Keras. The input stack of three frames
is split into a sequence inside the model, the same convolutional network is applied to
every frame, and two LSTM layers combine the per-frame features. The command enters
through its own small network and again before each later layer, as in CIL-Mobile-Fast.

#figure(
  ```python
  def donkey_rnn(img_width, img_height, bn=False, policy="autopilot",
                 seq_len=3):
      drop = 0.3
      drop2 = 0.1
      td = tf.keras.layers.TimeDistributed

      img_in = tf.keras.Input(
          shape=(img_height, img_width, 3 * seq_len), name="img_input")
      x = tf.keras.layers.Reshape(
          (img_height, img_width, seq_len, 3))(img_in)
      x = tf.keras.layers.Permute((3, 1, 2, 4))(x)   # -> (seq, h, w, 3)
      for filters, kernel, stride in ((24, 5, 2), (32, 5, 2),
                                      (32, 3, 2), (32, 3, 1)):
          x = td(tf.keras.layers.Conv2D(
              filters, (kernel, kernel), strides=(stride, stride),
              activation="relu"))(x)
          x = td(tf.keras.layers.Dropout(drop))(x)
      x = td(tf.keras.layers.MaxPooling2D(pool_size=(2, 2)))(x)
      x = td(tf.keras.layers.Flatten())(x)
      x = td(tf.keras.layers.Dense(100, activation="relu"))(x)
      x = td(tf.keras.layers.Dropout(drop))(x)

      x = tf.keras.layers.LSTM(128, return_sequences=True,
                               name="LSTM_seq")(x)
      x = tf.keras.layers.Dropout(drop2)(x)
      x = tf.keras.layers.LSTM(128, return_sequences=False,
                               name="LSTM_fin")(x)
      x = tf.keras.layers.Dropout(drop2)(x)

      cmd_in = tf.keras.Input(shape=(1,), name="cmd_input")
      cmd = create_mlp(1, 16, 16, name="cmd")(cmd_in)
      x = tf.keras.layers.concatenate([cmd, x])

      x = tf.keras.layers.Dense(128, activation="relu")(x)
      x = tf.keras.layers.Dropout(drop2)(x)
      x = tf.keras.layers.concatenate([cmd_in, x])
      x = tf.keras.layers.Dense(64, activation="relu")(x)
      x = tf.keras.layers.concatenate([cmd_in, x])
      x = tf.keras.layers.Dense(10, activation="relu")(x)
      x = tf.keras.layers.concatenate([cmd_in, x])
      x = tf.keras.layers.Dense(2, activation="linear")(x)

      return tf.keras.Model(name="donkey_rnn", inputs=(img_in, cmd_in),
                            outputs=x)
  ```,
  caption: [Definition of the recurrent model (`policy/openbot/models.py`).],
) <lst:rnn>

== Offline evaluation metrics <sec:app-code-metrics>
The metrics of @sec:offline-eval. `angle_metric` and `direction_metric` return one value per
frame, which Keras averages over the frames when it reports them after each epoch; the
values of @tab:offline are computed over the whole test split by `summary`, which also
computes the mean absolute error of the steering and of the throttle. The labels and
predictions hold the normalised steering in column 0 and the throttle in column 1.

#figure(
  ```python
  # policy/openbot/metrics.py
  def angle_metric(y_true, y_pred):       # steering within 0.1
      angle_true = y_true[:, 0]
      angle_pred = y_pred[:, 0]
      return tf.abs(angle_true - angle_pred) < 0.1

  def direction_metric(y_true, y_pred):   # steering direction
      angle_true = y_true[:, 0]
      angle_pred = y_pred[:, 0]
      return tf.math.logical_or(
          tf.math.sign(angle_pred) == tf.math.sign(angle_true),
          tf.abs(angle_pred) < 0.1)

  # policy/openbot/eval_preview.py
  def summary(labels, preds):
      y_true, y_pred = tf.constant(labels), tf.constant(preds)

      def pct(metric):    # percentage of frames that pass
          return 100.0 * float(tf.reduce_mean(
              tf.cast(metric(y_true, y_pred), tf.float32)))

      err = np.abs(labels - preds)
      return {
          "steering": {
              "MAE": err[:, 0].mean(),
              "within 0.1": pct(metrics.angle_metric),
              "direction": pct(metrics.direction_metric),
          },
          "throttle": {"MAE": err[:, 1].mean()},
      }
  ```,
  caption: [Computation of the offline evaluation metrics (`policy/openbot/metrics.py`
    and `policy/openbot/eval_preview.py`).],
) <lst:metrics>

== Automatic floor and lane-tape labels <sec:app-code-labels>
The automatic labels of @sec:ext-labels. `inverse_depth` runs Depth Anything V2 on a frame
scaled to 640 pixels wide, `rough_floor` marks the pixels whose depth gradient is at least
half of the value of a flat floor at their row, `grabcut` snaps the border of this mask to
the image, and `label` adds the blue lane tape on the floor and returns the three classes.

#figure(
  ```python
  MODEL = "depth-anything/Depth-Anything-V2-Large-hf"
  WIDTH = 640          # frames are labelled at 640 px wide
  STEP = 4             # rows between the two depth values of the gradient
  HORIZON = 70 / 360   # horizon row as share of the frame height
  ALPHA = 0.5          # floor if gradient > ALPHA * flat-floor value
  BAND = 6             # px either side of the rough border GrabCut may move
  TAPE_LO, TAPE_HI = (100, 80, 30), (130, 255, 255)  # OpenCV HSV of the tape
  OTHER, FLOOR, TAPE = 0, 1, 2

  @torch.no_grad()
  def inverse_depth(img, proc, model):
      inputs = proc(images=img, return_tensors="pt").to("cuda")
      d = model(**inputs).predicted_depth[None]
      d = torch.nn.functional.interpolate(d, size=img.size[::-1],
                                          mode="bilinear")
      return d[0, 0].cpu().numpy()

  def rough_floor(d, horizon=HORIZON):
      """On a flat floor gradient / depth = STEP / (row - horizon);
      upright surfaces give about 0."""
      d = cv2.GaussianBlur(d, (5, 5), 0)
      g = np.zeros_like(d)
      g[STEP:] = d[STEP:] - d[:-STEP]          # grows downwards on the floor
      v = np.arange(len(d))[:, None]
      vh = horizon * len(d)
      floor_like = np.where(v > vh + 1, STEP / np.maximum(v - vh, 1), np.inf)
      ratio = g / np.maximum(d, 1e-6) / floor_like
      return ratio > ALPHA, ratio

  def grabcut(img, rough):
      if not 0.01 < rough.mean() < 0.99:       # needs floor and non-floor
          return rough
      k = np.ones((2 * BAND + 1, 2 * BAND + 1), np.uint8)
      r = rough.astype(np.uint8)
      mask = np.full(rough.shape, cv2.GC_BGD, np.uint8)
      mask[cv2.dilate(r, k) > 0] = cv2.GC_PR_BGD
      mask[rough] = cv2.GC_PR_FGD
      mask[cv2.erode(r, k) > 0] = cv2.GC_FGD
      bgd, fgd = np.zeros((1, 65)), np.zeros((1, 65))
      bgr = cv2.cvtColor(np.array(img), cv2.COLOR_RGB2BGR)
      cv2.grabCut(bgr, mask, None, bgd, fgd, 3, cv2.GC_INIT_WITH_MASK)
      return (mask == cv2.GC_FGD) | (mask == cv2.GC_PR_FGD)

  def label(img, proc, model, horizon=HORIZON):
      floor = grabcut(img, rough_floor(inverse_depth(img, proc, model),
                                       horizon)[0])
      hsv = cv2.cvtColor(np.array(img), cv2.COLOR_RGB2HSV)
      blue = cv2.inRange(hsv, TAPE_LO, TAPE_HI) > 0
      mask = np.full(floor.shape, OTHER, np.uint8)
      mask[floor] = FLOOR
      mask[floor & blue] = TAPE   # tape lies on the floor
      return mask
  ```,
  caption: [Automatic labels (`policy/pushpush/floor_mask_preview.py` and
    `policy/pushpush/make_labels.py`).],
) <lst:labels>

== Floor and lane-tape U-Net <sec:app-code-unet>
The U-Net of @sec:unet and its training. Every stage is two $3 times 3$ convolutions with
batch normalisation and ReLU; the encoder keeps the output of each stage for the skip
connection before pooling it, and the decoder concatenates it after upsampling. The loss is
the per-pixel cross-entropy, with each pixel weighted by the weight of its class.

#figure(
  ```python
  H, W, CLASSES = 96, 256, 3
  WIDTHS = (16, 32, 64, 128)
  CLASS_WEIGHTS = (1.0, 1.0, 5.0)   # other, floor, tape (~2 % of pixels)

  def block(x, n):
      for _ in range(2):
          x = tf.keras.layers.Conv2D(n, 3, padding="same", use_bias=False)(x)
          x = tf.keras.layers.BatchNormalization()(x)
          x = tf.keras.layers.ReLU()(x)
      return x

  def unet():
      inp = tf.keras.Input((H, W, 3))
      x, skips = inp, []
      for n in WIDTHS[:-1]:                    # encoder
          x = block(x, n)
          skips.append(x)
          x = tf.keras.layers.MaxPooling2D()(x)
      x = block(x, WIDTHS[-1])                 # bottleneck
      for n, s in zip(WIDTHS[-2::-1], skips[::-1]):   # decoder
          x = tf.keras.layers.UpSampling2D()(x)
          x = block(tf.keras.layers.Concatenate()([x, s]), n)
      out = tf.keras.layers.Conv2D(CLASSES, 1, activation="softmax")(x)
      return tf.keras.Model(inp, out)

  def augment(img, mask):
      img = tf.cast(img, tf.float32) / 255
      if tf.random.uniform(()) < 0.5:          # flip image and mask together
          img, mask = img[:, ::-1], mask[:, ::-1]
      img = tf.image.random_brightness(img, 0.25)
      img = tf.image.random_contrast(img, 0.7, 1.3)
      img = tf.image.random_saturation(img, 0.7, 1.3)
      img = tf.image.random_hue(img, 0.03)     # small, so the tape stays blue
      return tf.clip_by_value(img, 0, 1), mask

  # training (from main)
  weights = tf.constant(CLASS_WEIGHTS)
  train = (tf.data.Dataset.from_tensor_slices((xt, yt)).shuffle(len(xt))
           .map(augment, num_parallel_calls=tf.data.AUTOTUNE)
           .map(lambda x, y: (x, y, tf.gather(weights, tf.cast(y, tf.int32))))
           .batch(32).prefetch(tf.data.AUTOTUNE))
  model = unet()
  model.compile(tf.keras.optimizers.Adam(1e-3),
                "sparse_categorical_crossentropy",
                weighted_metrics=["accuracy"])
  model.fit(train, validation_data=val, epochs=60, callbacks=[
      tf.keras.callbacks.ModelCheckpoint("best.h5", save_best_only=True),
      tf.keras.callbacks.ReduceLROnPlateau(patience=5),
      tf.keras.callbacks.EarlyStopping(patience=15)])
  ```,
  caption: [Definition and training of the U-Net (`policy/pushpush/train_unet.py`).],
) <lst:unet>

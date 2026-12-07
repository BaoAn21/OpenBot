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
    prediction = predict(net, input, memory, seq);
    sent = new Control(prediction.getSteering(),
                       throttleFor(prediction, reverse));
    handleDriveCommand(sent);
  }
  // (logging and memory updates omitted)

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

= Test Predictions <ch:appendix-eval>

This appendix gives the remaining figures of the offline evaluation of @sec:offline-eval:
the predictions of the two backward models on 20 random frames of the backward test split.

#figure(
  image("../figures/cil_bwd_eval_samples.png", width: 100%),
  caption: [Predictions of the backward CIL-Mobile-Fast model on 20 random frames of the
    backward test split, drawn as in @fig:samples-cil-fwd. The throttle is negative, so the
    arrows point down.],
) <fig:samples-cil-bwd>

#figure(
  image("../figures/rnn_bwd_eval_samples.png", width: 100%),
  caption: [Predictions of the backward recurrent model on the same 20 frames as
    @fig:samples-cil-bwd.],
) <fig:samples-rnn-bwd>

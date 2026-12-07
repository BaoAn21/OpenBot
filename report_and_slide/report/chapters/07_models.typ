#import "../figures/architectures.typ": cil-arch, rnn-arch

= Driving Policy Models <ch:training>

This chapter describes the three driving models studied in this thesis and how they are
trained. The first, CIL-Mobile-Fast, is the fastest conditional model provided by OpenBot
and serves as the single-frame baseline. The second, PilotNet, is OpenBot's implementation
of NVIDIA's network (@sec:e2e), a single-frame model with the same kind of command input
but about seven times as many parameters; as in OpenBot @muller2021openbot, it serves as a
second baseline. The third is a recurrent model adapted from DonkeyCar's RNN pilot, which
sees a short sequence of frames instead of a single image; it was extended in this work
with a high-level command input and trained with OpenBot's turn-weighted loss.
CIL-Mobile-Fast and the recurrent model are trained separately for forward and for
backward driving, on the corresponding parts of the dataset described in @ch:dataset.
PilotNet is trained for forward driving only.

== Single-frame model: CIL-Mobile-Fast <sec:cil>
CIL-Mobile-Fast is OpenBot's lightweight variant of conditional imitation learning
@codevilla2018cil, designed to run in real time on a phone @muller2021openbot. Its
architecture is shown in @fig:cil-arch and its layers are listed in @tab:cil-layers. The image passes through five
convolutional layers with 32, 32, 64, 64 and 128 filters, each with a stride of 2 and
followed by batch normalisation and dropout with a rate of 0.2. The resulting
$2 times 7 times 128$ feature map is flattened into 1,792 features and reduced by two
fully connected layers of 512 units.

The command is processed by a small separate network of two fully connected layers with
16 units each. Its output is concatenated with the image features and passed through two
fully connected layers of 64 units. The raw command value is concatenated again before
each of these layers, so that the command can directly influence the decision until the
output. The output layer has two linear units for the steering and the throttle. Because
the output is linear rather than bounded, the throttle can take negative values, which
allows the same architecture to be used as the backward model.

The architecture is used as provided by OpenBot. The only difference is the meaning of the
two outputs: in OpenBot they are the left and right wheel speeds of a differential-drive
robot, while here they are the steering and the throttle (@sec:app-control). The model has
1,324,564 parameters.

#figure(
  table(
    columns: (auto, auto, auto),
    align: (left, left, right),
    table.header([*Layer*], [*Output shape*], [*Parameters*]),
    [Image input], [$96 times 256 times 3$], [--],
    [Conv $5 times 5$, 32, stride 2], [$46 times 126 times 32$], [2,432],
    [Conv $3 times 3$, 32, stride 2], [$22 times 62 times 32$], [9,248],
    [Conv $3 times 3$, 64, stride 2], [$10 times 30 times 64$], [18,496],
    [Conv $3 times 3$, 64, stride 2], [$4 times 14 times 64$], [36,928],
    [Conv $2 times 2$, 128, stride 2], [$2 times 7 times 128$], [32,896],
    [Flatten, FC 512, FC 512], [512], [1,180,672],
    [Command MLP (16, 16)], [16], [304],
    [Concatenate, FC 64], [64], [33,856],
    [Concatenate command, FC 64], [64], [4,224],
    [Concatenate command, FC 2 (linear)], [2], [132],
  ),
  caption: [Layers of CIL-Mobile-Fast. Every convolutional and 512-unit layer is followed
    by batch normalisation and dropout; the batch normalisation parameters are included
    in the totals.],
) <tab:cil-layers>

#figure(
  cil-arch,
  caption: [Architecture of CIL-Mobile-Fast. The command network's output is concatenated
    with the image features, and the raw command $c$ is concatenated with the input of each
    later layer.],
  placement: auto,
) <fig:cil-arch>

== Single-frame model: PilotNet <sec:pilotnet>
OpenBot's code includes an implementation of PilotNet @bojarski2016pilotnet, which the
OpenBot paper uses as a baseline for its own network: on the same data and the same phone,
PilotNet reached the goal less often than CIL-Mobile-Fast (83 % against 89 % success), but
ran faster (60 against 47 frames per second) @muller2021openbot. It is included in this
work in the same role, as a second single-frame model that differs from CIL-Mobile-Fast
mainly in its size. Its layers are listed in @tab:pilotnet-layers.

The convolutional part is that of PilotNet (@fig:pilotnet): three convolutional layers with
$5 times 5$ kernels, a stride of 2 and 24, 36 and 48 filters, followed by two layers with
$3 times 3$ kernels, no stride and 64 filters each. Each convolutional layer is followed by
batch normalisation. Because the last two layers do not reduce the resolution, the
$96 times 256$ input image leaves a $5 times 25 times 64$ feature map, which is flattened
into 8,000 features. Two fully connected layers of 1,164 and 100 units, each followed by
batch normalisation, reduce these to 100 image features.

The command is handled as in CIL-Mobile-Fast, but with a smaller command network: two
fully connected layers of one unit each. Their output is concatenated with the image
features and passed through a fully connected layer of 50 units; the raw command value is
concatenated again before the following layer of 10 units and before the linear output
layer with two units for the steering and the throttle. Unlike CIL-Mobile-Fast, the model
uses no dropout.

The implementation differs from the original PilotNet (@sec:e2e) in the command input, the
two outputs, the batch normalisation and the additional fully connected layer of 1,164
units. The architecture is used as provided by OpenBot, and its two outputs are
interpreted as the steering and the throttle, as for CIL-Mobile-Fast. The model has
9,572,660 parameters, in agreement with the 9.6 million reported by OpenBot
@muller2021openbot. Of these, 9,313,164, or 97 %, belong to the first fully connected
layer, which connects the 8,000 image features to 1,164 units.

#figure(
  table(
    columns: (auto, auto, auto),
    align: (left, left, right),
    table.header([*Layer*], [*Output shape*], [*Parameters*]),
    [Image input], [$96 times 256 times 3$], [--],
    [Conv $5 times 5$, 24, stride 2], [$46 times 126 times 24$], [1,824],
    [Conv $5 times 5$, 36, stride 2], [$21 times 61 times 36$], [21,636],
    [Conv $5 times 5$, 48, stride 2], [$9 times 29 times 48$], [43,248],
    [Conv $3 times 3$, 64, stride 1], [$7 times 27 times 64$], [27,712],
    [Conv $3 times 3$, 64, stride 1], [$5 times 25 times 64$], [36,928],
    [Flatten, FC 1164], [1164], [9,313,164],
    [FC 100], [100], [116,500],
    [Command MLP (1, 1)], [1], [4],
    [Concatenate, FC 50], [50], [5,100],
    [Concatenate command, FC 10], [10], [520],
    [Concatenate command, FC 2 (linear)], [2], [24],
  ),
  caption: [Layers of PilotNet as implemented by OpenBot. Every convolutional layer and
    the 1,164- and 100-unit layers are followed by batch normalisation; the batch
    normalisation parameters (6,000) are included in the total of 9,572,660.],
) <tab:pilotnet-layers>

== Recurrent model <sec:rnn>
A single image shows where the car is relative to the track, but not how it is moving: it
does not show the car's speed, or whether it is already turning. The recurrent model gives
the policy this information by processing a short sequence of frames. It is based on the
RNN pilot of DonkeyCar @donkeycar, which applies the same small convolutional network to
every frame and combines the per-frame features with recurrent layers.

Its architecture is shown in @fig:rnn-arch and its layers are listed in @tab:rnn-layers.
Each of the three frames passes through the same convolutional network, applied to each
frame with shared weights: four convolutional layers with 24, 32, 32 and 32 filters, each
followed by dropout with a rate of 0.3, a $2 times 2$ max-pooling layer, and a fully
connected layer that reduces each frame to 100 features. The three feature vectors are
then processed in order, oldest first, by two LSTM layers @hochreiter1997lstm of 128
units, each followed by dropout with a rate of 0.1. Because the motion is read from features of whole frames, the
model can relate the position of the track in one frame to its position in the next.

This work makes three changes to DonkeyCar's RNN pilot:

+ *Command input.* DonkeyCar's pilot has no command input and cannot be told which way to
  go at a junction. A command branch identical to that of CIL-Mobile-Fast was added: a
  16-16 network whose output is concatenated with the LSTM output, and the raw command
  value concatenated again before each of the following fully connected layers of 128, 64
  and 10 units and the linear output layer.
+ *Frame spacing.* Instead of consecutive frames, the sequence uses every third frame, so
  that three frames cover about 200 ms. Over a span of only 66 ms the car moves too little
  for the difference between frames to be informative.
+ *Loss function.* DonkeyCar trains its pilots with the mean squared error. The model in
  this work is trained with the turn-weighted loss (@sec:loss), so that the rare
  frames in turns are not outweighed by the many frames on straight sections.

The model has 495,552 parameters, fewer than CIL-Mobile-Fast even though it processes
three frames, because each frame is reduced to only 100 features before the recurrent
layers. It does not use batch normalisation. The three frames are given to the model as one
$96 times 256 times 9$ tensor, with the frames stacked along the colour channels, and are
separated inside the model, so that the same input format is used in training and on the
phone.

#figure(
  table(
    columns: (auto, auto, auto),
    align: (left, left, right),
    table.header([*Layer*], [*Output shape*], [*Parameters*]),
    [Image input (3 stacked frames)], [$96 times 256 times 9$], [--],
    [Separate into frames], [$3 times 96 times 256 times 3$], [--],
    [Conv $5 times 5$, 24, stride 2 #super[a]], [$3 times 46 times 126 times 24$], [1,824],
    [Conv $5 times 5$, 32, stride 2 #super[a]], [$3 times 21 times 61 times 32$], [19,232],
    [Conv $3 times 3$, 32, stride 2 #super[a]], [$3 times 10 times 30 times 32$], [9,248],
    [Conv $3 times 3$, 32, stride 1 #super[a]], [$3 times 8 times 28 times 32$], [9,248],
    [Max pool $2 times 2$, flatten #super[a]], [$3 times 1792$], [--],
    [FC 100 #super[a]], [$3 times 100$], [179,300],
    [LSTM 128 (sequence)], [$3 times 128$], [117,248],
    [LSTM 128 (last step)], [128], [131,584],
    [Command MLP (16, 16)], [16], [304],
    [Concatenate, FC 128], [128], [18,560],
    [Concatenate command, FC 64], [64], [8,320],
    [Concatenate command, FC 10], [10], [660],
    [Concatenate command, FC 2 (linear)], [2], [24],
  ),
  caption: [Layers of the recurrent model. #super[a] Applied to each of the three frames
    with shared weights.],
) <tab:rnn-layers>

#figure(
  rnn-arch,
  caption: [Architecture of the recurrent model. The same convolutional network (dashed box)
    processes each of the three frames, two LSTM layers combine the per-frame features in
    time order, and the command enters as in CIL-Mobile-Fast.],
  placement: auto,
) <fig:rnn-arch>

@tab:model-compare summarises the differences between the three models.

#figure(
  {
  set par(justify: false)
  table(
    columns: (auto, 1fr, 1fr, 1fr),
    align: left,
    table.header([], [*CIL-Mobile-Fast*], [*PilotNet*], [*Recurrent model*]),
    [Origin], [OpenBot, used unchanged], [OpenBot's implementation of PilotNet, used
      unchanged], [DonkeyCar's RNN pilot, extended in this work],
    [Image input], [1 frame], [1 frame], [3 frames, about 200 ms],
    [Temporal processing], [None], [None], [Two LSTM layers],
    [Command input], [16-16 MLP, raw command before later layers], [1-1 MLP, raw command
      before later layers], [Same as CIL-Mobile-Fast],
    [Normalisation], [Batch normalisation], [Batch normalisation], [None],
    [Dropout], [0.2 after every convolutional and 512-unit layer], [None], [0.3 after every
      convolutional layer and the 100-unit layer, 0.1 after each LSTM layer and the
      128-unit layer],
    [Loss], [Turn-weighted (@sec:loss)], [Turn-weighted (@sec:loss)],
      [Turn-weighted (@sec:loss)],
    [Driving directions], [Forward and backward], [Forward only], [Forward and backward],
    [Parameters], [1,324,564], [9,572,660], [495,552],
  )
  },
  caption: [Comparison of the three driving models.],
) <tab:model-compare>

== Loss function <sec:loss>
On the track used in this work, as on most tracks, the car drives straight far more often
than it turns. Under a plain mean squared error, the frames in turns contribute little to
the total loss, and a model can achieve a low loss while steering too little in turns.
All three models are therefore trained with a turn-weighted loss, which gives each frame a weight
that grows with the sharpness of its turn, following the idea of @muller2021openbot. The
loss is written directly for the two outputs of the models, the steering $s$ and the
throttle $t$. For a frame with target steering $s$, steering error $Delta s$ and throttle
error $Delta t$, it is

$ cal(L) = w^2 Delta s^2 + 1 / 2 (Delta s^2 + Delta t^2), quad w = |s| + b, $ <eq:loss>

with $b = 0.05$, and the loss of a batch is the mean over its frames. The loss consists of
two terms:

- *Turn-weighted steering term.* The squared steering error is multiplied by $w^2$. The
  weight depends only on how far the target steering is from straight, so a left turn and
  a right turn of the same sharpness count equally. A frame at full steering lock
  ($|s| = 1$) has $w^2 = 1.10$, while a frame driving straight has $w^2 = 0.0025$, so a
  steering error in a sharp turn counts about 440 times as much as the same error on a
  straight. The constant $b$ keeps the weight of straight frames above zero.
- *Plain term.* The mean squared error of the steering and the throttle, without weight.
  It keeps the throttle trained on every frame, including the many straight frames, and
  gives every steering error a minimum weight.

@lst:loss shows the implementation.

#figure(
  ```python
  TURN_FLOOR = 0.05   # b

  def turn_weighted(floor=TURN_FLOOR):
      def loss(y_true, y_pred):
          ds = angle(y_true) - angle(y_pred)        # steering error
          dt = throttle(y_true) - throttle(y_pred)  # throttle error
          w = tf.math.abs(angle(y_true)) + floor
          return tf.math.square(w) * tf.math.square(ds) + 0.5 * (
              tf.math.square(ds) + tf.math.square(dt)
          )
      return loss
  ```,
  caption: [The turn-weighted loss (`policy/openbot/losses.py`, comments shortened).
    `angle(y)` and `throttle(y)` return the steering and the throttle column.],
) <lst:loss>

== Training <sec:training-setup>
All three models are trained with the same settings:
- *Optimiser.* Adam @kingma2015adam with a learning rate of $3 times 10^(-4)$.
- *Batches and epochs.* Batches of 128 samples, for at most 100 epochs.
- *Validation set.* The test recordings of the selected sessions (@ch:dataset).
- *Early stopping.* Training stops when the validation loss has not improved for
  20 epochs.
- *Checkpoint.* The checkpoint with the lowest validation loss is kept for deployment.
- *Hardware.* Training was performed on an NVIDIA RTX 3050 GPU.

The training images are augmented to make the models less sensitive to lighting and to
small changes of the camera's position, and to balance left and right turns:

- *Colour jitter.* Random changes of hue (up to $plus.minus 0.08$), saturation (factor 0.6
  to 1.6), brightness (up to $plus.minus 0.05$) and contrast (factor 0.7 to 1.3). For the
  recurrent model, one random change is applied to all three frames of a sequence;
  changing each frame independently would introduce differences between the frames that
  resemble motion.
- *Horizontal flip.* With a probability of 0.5, the image is mirrored, the steering label
  is negated and a left command is exchanged for a right command and vice versa. This
  doubles the variety of turns and balances left and right steering. All three models are
  trained with this augmentation; for the recurrent model, all three frames of a sequence
  are mirrored together.
- *Rotation.* Every training image is rotated about its centre by a random angle between
  −5° and 5°, as if the camera were rolled slightly, for example when the car leans in a
  turn or the phone sits slightly crooked in its mount. Since a roll of the camera does not
  change where the car should drive, the labels are left unchanged. The corners uncovered
  by the rotation are filled by reflecting the image rather than with black areas. All
  three models are trained with this augmentation; for the recurrent model, the three
  frames of a sequence are rotated by the same angle, so that the motion between them is
  kept.

== Deployment on the phone <sec:deployment>
The trained models are converted to TensorFlow Lite and run on the phone's CPU. For the
recurrent model, TensorFlow Lite's LSTM operator keeps its state from one call to the next,
whereas the model expects every stack of three frames to start from a zero state. The model
is therefore exported with its LSTM layers unrolled, which keeps no state between calls
(@lst:unroll), and every exported model is checked against the trained model on test
frames fed one after another, as on the phone.

#figure(
  ```python
  model = tf.keras.models.load_model(os.path.join(path, filename),
                                     compile=False)
  if any(isinstance(layer, tf.keras.layers.LSTM) for layer in model.layers):
      config = model.get_config()
      for layer in config["layers"]:
          if layer["class_name"] == "LSTM":
              layer["config"]["unroll"] = True
      unrolled = tf.keras.Model.from_config(config)
      unrolled.set_weights(model.get_weights())
      converter = tf.lite.TFLiteConverter.from_keras_model(unrolled)
  ```,
  caption: [Export of a model with LSTM layers to TensorFlow Lite: the same architecture
    is rebuilt with unrolled LSTM layers and given the trained weights
    (`policy/openbot/utils.py`).],
) <lst:unroll>

On the phone, the three frames are taken from a history of recent camera frames at the ages
used in training, independently of the inference rate (@sec:app-seq).

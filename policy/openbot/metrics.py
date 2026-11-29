# Created by Matthias Mueller - Intel Intelligent Systems Lab - 2020

import tensorflow as tf


# Steering tolerance of both metrics, on our steering label ([-1, 1]): the paper's 0.1
# (Appendix X-E), applied to the Ackermann steering directly. --steer_tol changes it.
# The metrics don't train anything: they pick best.tflite and drive early stopping.
STEER_TOL = 0.1


def steering_metrics(tol=STEER_TOL):
    """(angle_metric, direction_metric, paper_metric) at steering tolerance tol."""

    def angle_metric(y_true, y_pred):
        # Ackermann-style labels: column 0 is the steering value itself, not a
        # left/right wheel-speed difference.
        return tf.abs(y_true[:, 0] - y_pred[:, 0]) < tol

    def direction_metric(y_true, y_pred):
        angle_true = y_true[:, 0]
        angle_pred = y_pred[:, 0]
        return tf.math.logical_or(
            tf.math.sign(angle_pred) == tf.math.sign(angle_true), tf.abs(angle_pred) < tol
        )

    def paper_metric(y_true, y_pred):
        # The paper's checkpoint choice: "the average of these two metrics on a
        # validation set" (per frame here; its mean is the average of the two means).
        return (
            tf.cast(angle_metric(y_true, y_pred), tf.float32)
            + tf.cast(direction_metric(y_true, y_pred), tf.float32)
        ) / 2

    return angle_metric, direction_metric, paper_metric


angle_metric, direction_metric, paper_metric = steering_metrics()


def mean_absolute_error(y_true, y_pred):
    # Keras's, over (steering, throttle) only: cil_mobile_fast_cat appends its steering
    # bin probabilities to its output. Same name, so the history key stays the same.
    return tf.reduce_mean(tf.abs(y_true - y_pred[:, :2]), axis=-1)

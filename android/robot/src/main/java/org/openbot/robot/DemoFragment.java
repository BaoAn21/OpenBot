package org.openbot.robot;

import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;
import androidx.annotation.Nullable;
import java.util.ArrayList;
import java.util.List;
import org.jetbrains.annotations.NotNull;
import org.openbot.common.ControlsFragment;
import org.openbot.databinding.FragmentDemoBinding;
import org.openbot.vehicle.Control;

/**
 * Plays a fixed sequence on the car (forward, back, turn signals, steering) so it can be filmed
 * without holding the gamepad.
 */
public class DemoFragment extends ControlsFragment {
  private static final float THROTTLE = 150;
  private static final float STEER = 0.6f * Control.MAX;
  private static final int COUNTDOWN_S = 3;

  private FragmentDemoBinding binding;
  private final Handler handler = new Handler(Looper.getMainLooper());

  /** One step: what to send, what to show, and how long to hold it. */
  private static class Step {
    final String label;
    final float steering;
    final float throttle;
    final int indicator;
    final long durationMs;

    Step(String label, float steering, float throttle, int indicator, long durationMs) {
      this.label = label;
      this.steering = steering;
      this.throttle = throttle;
      this.indicator = indicator;
      this.durationMs = durationMs;
    }
  }

  @Override
  public View onCreateView(
      @NotNull LayoutInflater inflater, ViewGroup container, Bundle savedInstanceState) {
    binding = FragmentDemoBinding.inflate(inflater, container, false);
    return binding.getRoot();
  }

  @Override
  public void onViewCreated(@NotNull View view, @Nullable Bundle savedInstanceState) {
    super.onViewCreated(view, savedInstanceState);
    if (vehicle == null) {
      mViewModel
          .getVehicle()
          .observe(
              getViewLifecycleOwner(),
              v -> {
                if (v != null && vehicle == null) vehicle = v;
              });
    }
    binding.demoButton.setOnClickListener(v -> start());
    binding.stopButton.setOnClickListener(v -> stop("Stopped"));
  }

  private List<Step> sequence() {
    List<Step> steps = new ArrayList<>();
    for (int i = COUNTDOWN_S; i > 0; i--) steps.add(new Step("Starting in " + i, 0, 0, 0, 1000));
    steps.add(new Step("Forward", 0, THROTTLE, 0, 800));
    steps.add(new Step("Pause", 0, 0, 0, 500));
    steps.add(new Step("Backward", 0, -THROTTLE, 2, 800));
    steps.add(new Step("Pause", 0, 0, 0, 500));
    steps.add(new Step("Right signal", 0, 0, 1, 3000));
    steps.add(new Step("Left signal", 0, 0, -1, 3000));
    steps.add(new Step("Steer right", STEER, 0, 0, 1000));
    steps.add(new Step("Steer left", -STEER, 0, 0, 1000));
    return steps;
  }

  private void start() {
    if (vehicle == null) {
      binding.statusText.setText("No vehicle");
      return;
    }
    handler.removeCallbacksAndMessages(null);
    binding.demoButton.setEnabled(false);
    List<Step> steps = sequence();
    long at = 0;
    for (Step step : steps) {
      handler.postDelayed(() -> apply(step), at);
      at += step.durationMs;
    }
    handler.postDelayed(() -> stop("Done"), at);
  }

  private void apply(Step step) {
    if (vehicle == null || binding == null) return;
    binding.statusText.setText(step.label);
    if (vehicle.getIndicator() != step.indicator) vehicle.setIndicator(step.indicator);
    vehicle.setControl(step.steering, step.throttle);
  }

  private void stop(String label) {
    handler.removeCallbacksAndMessages(null);
    if (vehicle != null) {
      vehicle.setControl(0, 0);
      vehicle.setIndicator(0);
    }
    if (binding != null) {
      binding.statusText.setText(label);
      binding.demoButton.setEnabled(true);
    }
  }

  @Override
  protected void processControllerKeyData(String command) {
    // Do nothing
  }

  @Override
  protected void processUSBData(String data) {
    // Do nothing
  }

  @Override
  public synchronized void onPause() {
    stop("Stopped");
    super.onPause();
  }

  @Override
  public void onDestroyView() {
    handler.removeCallbacksAndMessages(null);
    binding = null;
    super.onDestroyView();
  }
}

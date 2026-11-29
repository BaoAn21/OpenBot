package org.openbot.server;

import java.util.Set;

public interface ServerListener {
  void onAddModel(String model);

  /** A model download from the training server has started. */
  void onModelDownloadStarted(String model);

  /** Bytes of the model received so far; total is -1 when the server didn't say. */
  void onModelDownloadProgress(String model, long written, long total);

  /** The download failed; the next model check (10 s) tries again. */
  void onModelDownloadFailed(String model, String error);

  void onRemoveModel(String model);

  void onConnectionEstablished(String ipAddress);

  void onServerListChange(Set<String> servers);
}

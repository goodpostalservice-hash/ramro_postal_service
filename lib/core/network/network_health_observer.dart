abstract interface class NetworkHealthObserver {
  void onRequestSucceeded(Duration elapsed);
  void onRequestFailed(Object error);
}

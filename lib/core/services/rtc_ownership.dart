/// Agora's native engine is shared by all callers in this process.
class RtcOwnership {
  static Object? _owner;
  static bool owns(Object caller) => identical(_owner, caller);
  static bool acquire(Object caller) {
    _owner ??= caller;
    return identical(_owner, caller);
  }

  static void release(Object caller) {
    if (identical(_owner, caller)) _owner = null;
  }
}

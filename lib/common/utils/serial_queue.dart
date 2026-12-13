import 'dart:async';

/// 同一存储区的读改写按调用顺序执行。异常仅交给本次调用方。
class SerialQueue {
  Future<void>? _tail;

  Future<T> run<T>(Future<T> Function() action) async {
    final previous = _tail;
    final done = Completer<void>();
    _tail = done.future;
    try {
      if (previous != null) await previous;
      return await action();
    } finally {
      if (identical(_tail, done.future)) _tail = null;
      done.complete();
    }
  }
}

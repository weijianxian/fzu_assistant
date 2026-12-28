import 'package:material_ui/material_ui.dart';

/// 北京时间 (UTC+8) 显示格式，供设置与通知页共享。
extension BeijingTime on DateTime {
  DateTime toBeijing() => toUtc().add(const Duration(hours: 8));

  String formatBeijing(BuildContext context) {
    final time = toBeijing();
    return '${MaterialLocalizations.of(context).formatMediumDate(time)} '
        '${TimeOfDay.fromDateTime(time).format(context)}';
  }
}

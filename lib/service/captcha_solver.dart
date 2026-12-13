import 'dart:typed_data';

import 'package:image/image.dart' as img;

class CaptchaSolver {
  static const _charWidth = 6;
  static const _charHeight = 10;
  static const _minImageWidth = 48;

  /// 四个数字的左边界，验证码图尺寸为 72×10 或 50×10。
  static const _sites = [2, 12, 32, 42];

  /// 灰度低于该值的像素视为字符前景，背景灰度约为 255。
  static const _inkThreshold = 140;

  /// 最佳匹配得分低于该值时视为无法识别，交由用户手动输入。
  static const _minScore = 0.55;

  /// 抖动匹配的偏移量，覆盖验证码字符整体平移 1 像素的情况。
  static const _jitter = [
    (dx: 0, dy: 0),
    (dx: -1, dy: 0),
    (dx: 1, dy: 0),
    (dx: 0, dy: -1),
    (dx: 0, dy: 1),
    (dx: -1, dy: -1),
    (dx: -1, dy: 1),
    (dx: 1, dy: -1),
    (dx: 1, dy: 1),
  ];

  /// 识别验证码图片，返回计算结果（如 "12+34" 返回 46）
  static int? solve(Uint8List imageBytes) {
    final image = img.decodeImage(imageBytes);
    if (image == null) return null;
    if (image.width < _minImageWidth || image.height < _charHeight) return null;

    final digits = <int>[];
    for (var i = 0; i < _sites.length; i++) {
      final digit = _recognizeDigit(image, _sites[i]);
      if (digit == null) return null;
      digits.add(digit);
    }

    return digits[0] * 10 + digits[1] + digits[2] * 10 + digits[3];
  }

  /// 把单个 6×10 区域转为行位掩码，越界像素按背景处理
  static List<int> _extractMask(img.Image image, int startX, int startY) {
    final mask = <int>[];
    for (var y = 0; y < _charHeight; y++) {
      var row = 0;
      for (var x = 0; x < _charWidth; x++) {
        row <<= 1;
        if (_isInk(image, startX + x, startY + y)) row |= 1;
      }
      mask.add(row);
    }
    return mask;
  }

  static bool _isInk(img.Image image, int x, int y) {
    if (x < 0 || x >= image.width || y < 0 || y >= image.height) return false;
    final pixel = image.getPixel(x, y);
    final gray = 0.299 * pixel.r + 0.587 * pixel.g + 0.114 * pixel.b;
    return gray < _inkThreshold;
  }

  /// 模板匹配：在所有偏移和模板中取 Jaccard 相似度最高者。
  ///
  /// 比"完全重合率"更抗噪点，比"超集命中"更宽容笔画断裂：
  /// 噪点只会增加交集以外的像素，轻微断笔只会减少少量交集。
  static int? _recognizeDigit(img.Image image, int startX) {
    int? bestDigit;
    var bestScore = 0.0;

    for (final offset in _jitter) {
      final mask = _extractMask(image, startX + offset.dx, offset.dy);

      for (final template in _templates) {
        var intersection = 0;
        var union = 0;
        for (var y = 0; y < _charHeight; y++) {
          intersection += _popCount(mask[y] & template.mask[y]);
          union += _popCount(mask[y] | template.mask[y]);
        }

        final score = union == 0 ? 0.0 : intersection / union;
        if (score > bestScore) {
          bestScore = score;
          bestDigit = template.digit;
        }
      }
    }

    return bestScore >= _minScore ? bestDigit : null;
  }

  static int _popCount(int value) => _DigitTemplate.bitCount(value);

  // 数字模板 (0-8)，每行是一个 6 位掩码，1 表示该像素为前景
  //
  // 注意：这里没有 9，是**预期行为**，不要"补全"成 0-9。
  // 教务处验证码的随机数只取 0-8，9 从未出现过；凭空补一个 9 的模板
  // 反而会与真实字形不符，拉低原本正确的数字的匹配率。
  static const _templates = [
    _DigitTemplate(0, [30, 33, 33, 45, 45, 45, 45, 33, 33, 30]),
    _DigitTemplate(8, [30, 33, 33, 33, 30, 18, 33, 33, 33, 30]),
    _DigitTemplate(5, [63, 32, 32, 46, 49, 1, 1, 33, 33, 30]),
    _DigitTemplate(6, [14, 17, 32, 32, 46, 49, 33, 33, 33, 30]),
    _DigitTemplate(4, [4, 4, 12, 20, 36, 36, 63, 4, 4, 15]),
    _DigitTemplate(2, [30, 33, 33, 1, 2, 4, 8, 16, 33, 63]),
    _DigitTemplate(3, [30, 33, 33, 2, 12, 2, 1, 33, 33, 30]),
    _DigitTemplate(7, [63, 34, 34, 4, 4, 8, 8, 8, 8, 8]),
    _DigitTemplate(1, [8, 56, 8, 8, 8, 8, 8, 8, 8, 62]),
  ];
}

class _DigitTemplate {
  const _DigitTemplate(this.digit, this.mask);

  final int digit;
  final List<int> mask;

  static int bitCount(int value) {
    var count = 0;
    while (value != 0) {
      count += value & 1;
      value >>= 1;
    }
    return count;
  }
}

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:fzu_assistant/service/captcha_solver.dart';
import 'package:image/image.dart' as img;

/// 教务处真实验证码样本，期望值为人工核对后的计算结果。
const _expected = {
  'c1.gif': 107,
  'c2.gif': 124,
  'c3.gif': 85,
  'c4.gif': 62,
  'c5.gif': 84,
  'c6.gif': 29,
  'c7.gif': 75,
  'c8.gif': 107,
  'c9.gif': 109,
  'c10.gif': 101,
  'c11.gif': 70,
  'c12.gif': 110,
  'c13.gif': 149,
  'c14.gif': 109,
  'c15.gif': 148,
  'c16.gif': 175,
  'c17.gif': 112,
  'c18.gif': 134,
  'c19.gif': 111,
  'c20.gif': 136,
  'c21.gif': 87,
  'c22.gif': 110,
  'c23.gif': 151,
  'c24.gif': 120,
};

const _backgroundColor = (r: 255, g: 250, b: 250);
const _inkColors = [
  (r: 120, g: 40, b: 150),
  (r: 150, g: 0, b: 0),
  (r: 150, g: 50, b: 0),
  (r: 100, g: 100, b: 100),
  (r: 250, g: 0, b: 150),
  (r: 0, g: 0, b: 150),
  (r: 0, g: 50, b: 150),
];

void main() {
  final fixtures = Directory('test/fixtures/captcha');

  test('识别真实教务处验证码样本', () {
    for (final entry in _expected.entries) {
      final bytes = File('${fixtures.path}/${entry.key}').readAsBytesSync();
      expect(
        CaptchaSolver.solve(Uint8List.fromList(bytes)),
        entry.value,
        reason: entry.key,
      );
    }
  });

  test('字符整体右移 1 像素仍能识别', () {
    for (final entry in _expected.entries) {
      final image = _load(entry.key);
      final shifted = _shift(image, dx: 1);
      expect(
        CaptchaSolver.solve(_encode(shifted)),
        entry.value,
        reason: entry.key,
      );
    }
  });

  test('字符整体下移 1 像素仍能识别', () {
    for (final entry in _expected.entries) {
      final image = _load(entry.key);
      final shifted = _shift(image, dy: 1);
      expect(
        CaptchaSolver.solve(_encode(shifted)),
        entry.value,
        reason: entry.key,
      );
    }
  });

  test('随机噪点不改变识别结果', () {
    var seed = 20261208;
    int nextInt(int max) {
      seed = (seed * 1103515245 + 12345) & 0x7fffffff;
      return seed % max;
    }

    for (final entry in _expected.entries) {
      final image = _load(entry.key);
      for (var i = 0; i < 30; i++) {
        final color = _inkColors[nextInt(_inkColors.length)];
        image.setPixelRgba(
          nextInt(image.width),
          nextInt(image.height),
          color.r,
          color.g,
          color.b,
          255,
        );
      }
      expect(
        CaptchaSolver.solve(_encode(image)),
        entry.value,
        reason: entry.key,
      );
    }
  });

  test('图片过小或无内容时返回 null', () {
    expect(CaptchaSolver.solve(Uint8List(0)), isNull);

    final blank = img.Image(width: 72, height: 10, numChannels: 4);
    img.fill(
      blank,
      color: img.ColorRgba8(
        _backgroundColor.r,
        _backgroundColor.g,
        _backgroundColor.b,
        255,
      ),
    );
    expect(CaptchaSolver.solve(_encode(blank)), isNull);

    final narrow = img.Image(width: 40, height: 10, numChannels: 4);
    expect(CaptchaSolver.solve(_encode(narrow)), isNull);
  });
}

img.Image _load(String name) {
  return img.decodeImage(
    File('test/fixtures/captcha/$name').readAsBytesSync(),
  )!;
}

Uint8List _encode(img.Image image) {
  return Uint8List.fromList(img.encodePng(image));
}

img.Image _shift(img.Image source, {int dx = 0, int dy = 0}) {
  final width = source.width + (dx > 0 ? dx : 0);
  final height = source.height + (dy > 0 ? dy : 0);
  final shifted = img.Image(width: width, height: height, numChannels: 4);
  img.fill(
    shifted,
    color: img.ColorRgba8(
      _backgroundColor.r,
      _backgroundColor.g,
      _backgroundColor.b,
      255,
    ),
  );
  for (var y = 0; y < source.height; y++) {
    for (var x = 0; x < source.width; x++) {
      final targetX = x + dx;
      final targetY = y + dy;
      if (targetX < 0 || targetX >= width || targetY < 0 || targetY >= height) {
        continue;
      }
      final pixel = source.getPixel(x, y);
      shifted.setPixelRgba(
        targetX,
        targetY,
        pixel.r.toInt(),
        pixel.g.toInt(),
        pixel.b.toInt(),
        255,
      );
    }
  }
  return shifted;
}

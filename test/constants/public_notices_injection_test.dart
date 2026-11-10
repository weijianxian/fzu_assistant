import 'package:flutter_test/flutter_test.dart';
import 'package:fzu_assistant/constants/injections/public_notices.dart';

void main() {
  final articlePath = RegExp(kPublicNoticePattern);

  test('matches the public notice list URL and linked article pages', () {
    expect(
      articlePath.hasMatch(
        'https://jwch.fzu.edu.cn/content.jsp?'
        'urltype=news.NewsContentUrl&wbtreeid=1038&wbnewsid=14898',
      ),
      isTrue,
    );
    expect(
      articlePath.hasMatch('https://jwch.fzu.edu.cn/info/1038/14898.htm'),
      isTrue,
    );
    expect(
      articlePath.hasMatch('https://jwch.fzu.edu.cn/info/1040/14885.htm#files'),
      isTrue,
    );
  });

  test('excludes other hosts, listings and attachment downloads', () {
    for (final url in [
      'http://jwch.fzu.edu.cn/info/1038/14898.htm',
      'https://jwch.fzu.edu.cn.evil.example/info/1038/14898.htm',
      'https://jwcjwxt2.fzu.edu.cn/info/1038/14898.htm',
      'https://jwch.fzu.edu.cn/jxtz.htm',
      'https://jwch.fzu.edu.cn/system/_content/download.jsp',
      'https://jwch.fzu.edu.cn/info/1038/14898.htm/other',
    ]) {
      expect(articlePath.hasMatch(url), isFalse, reason: url);
    }
  });
}

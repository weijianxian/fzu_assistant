import 'package:dio/dio.dart';
import 'package:fzu_assistant/model/notice.dart';
import 'package:html/dom.dart';
import 'package:html/parser.dart' as html;

abstract final class NoticeDetailService {
  static bool isArticle(Uri uri) =>
      uri.origin == 'https://jwch.fzu.edu.cn' &&
      (RegExp(r'^/info/\d+/\d+\.htm$').hasMatch(uri.path) ||
          uri.path == '/content.jsp');

  static Future<NoticeDetail?> fetch(
    String source, {
    HttpClientAdapter? adapter,
  }) async {
    var uri = noticeWebLink(source);
    if (uri == null || !isArticle(uri)) return null;
    final client = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 12),
        receiveTimeout: const Duration(seconds: 20),
        followRedirects: false,
        responseType: ResponseType.plain,
        validateStatus: (code) => code != null && code >= 200 && code < 400,
      ),
    );
    if (adapter != null) client.httpClientAdapter = adapter;
    try {
      final visited = <Uri>{};
      while (uri != null &&
          isArticle(uri) &&
          visited.add(uri) &&
          visited.length <= 5) {
        final response = await client.getUri<String>(uri);
        if (response.statusCode == 200) {
          return parse(html.parse(response.data), uri);
        }
        final location = response.headers.value('location');
        uri = location == null ? null : noticeWebLink(location, base: uri);
      }
      return null;
    } finally {
      client.close();
    }
  }

  static NoticeDetail? parse(Document document, Uri source) {
    final article = document.querySelector('.xl_main');
    final body = article?.querySelector('#vsb_content .v_news_content');
    if (article == null || body == null) return null;
    final title = article.querySelector('.xl_tit h4')?.text.trim() ?? '';
    final links = <Uri, NoticeLink>{};
    void addLink(Element anchor, {required bool attachment}) {
      final url = noticeWebLink(anchor.attributes['href'] ?? '', base: source);
      if (url == null) return;
      final name = anchor.text.trim();
      links[url] = (
        url: url,
        label: name.isEmpty ? url.toString() : name,
        attachment: attachment,
      );
    }

    for (final node in article.querySelectorAll(
      'script, style, noscript, [hidden]',
    )) {
      node.remove();
    }
    for (final anchor in body.querySelectorAll('a[href]')) {
      addLink(
        anchor,
        attachment: anchor.attributes['href']!.contains('download.jsp'),
      );
    }
    for (final anchor in article.querySelectorAll(
      'li a[href*="download.jsp"]',
    )) {
      addLink(anchor, attachment: true);
    }
    final media = body.querySelectorAll(
      'img, table, iframe, object, embed, video, audio, svg',
    );
    for (final element in media) {
      element.remove();
    }
    final paragraphs = _paragraphs(body);
    if (paragraphs.isEmpty && links.isEmpty) return null;
    return NoticeDetail(
      title,
      paragraphs,
      links.values.toList(),
      media.isNotEmpty,
    );
  }

  static List<String> _paragraphs(Element body) {
    final paragraphs = <String>[];
    final buffer = StringBuffer();
    final numbers = <Element, int>{};
    var marker = '';
    void flush() {
      final text = buffer.toString().trim();
      buffer.clear();
      if (text.isEmpty) return;
      paragraphs.add('$marker$text');
      marker = '';
    }

    void visit(Node node) {
      if (node is Text) {
        buffer.write(node.data.replaceAll(RegExp(r'\s+'), ' '));
      } else if (node is Element) {
        final tag = node.localName;
        final block = const {
          'p',
          'div',
          'li',
          'br',
          'h1',
          'h2',
          'h3',
          'h4',
          'h5',
          'h6',
        }.contains(tag);
        if (block) flush();
        if (tag == 'li') {
          marker = numbers[node] == null ? '• ' : '${numbers[node]}. ';
        }
        for (final child in node.nodes) {
          visit(child);
        }
        if (block) flush();
        if (tag == 'li') marker = '';
      }
    }

    for (final list in body.querySelectorAll('ol')) {
      var index = int.tryParse(list.attributes['start'] ?? '') ?? 1;
      for (final item in list.children.where(
        (child) => child.localName == 'li',
      )) {
        index = int.tryParse(item.attributes['value'] ?? '') ?? index;
        numbers[item] = index++;
      }
    }
    visit(body);
    return paragraphs;
  }
}

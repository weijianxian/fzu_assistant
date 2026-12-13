class NoticeInfo {
  final String title; // 通知标题
  final String url; // 通知链接
  final String date; // 通知日期
  final String department; // 所属部门
  final String wbTreeId; // 部门ID
  final String wbNewsId; // 新闻ID

  const NoticeInfo({
    required this.title,
    required this.url,
    required this.date,
    required this.department,
    required this.wbTreeId,
    required this.wbNewsId,
  });

  static NoticeInfo? fromListLink({
    required Uri page,
    required String href,
    required String title,
    required String date,
    required String department,
  }) {
    final uri = noticeWebLink(href, base: page);
    if (uri == null) return null;
    final official = uri.host == 'jwch.fzu.edu.cn';
    final pathIds = official
        ? RegExp(r'^/info/(\d+)/(\d+)\.htm$').firstMatch(uri.path)
        : null;
    final query = official && uri.path == '/content.jsp'
        ? uri.queryParameters
        : const <String, String>{};
    return NoticeInfo(
      title: title,
      url: uri.toString(),
      date: date,
      department: department,
      wbTreeId: pathIds?[1] ?? query['wbtreeid'] ?? '',
      wbNewsId: pathIds?[2] ?? query['wbnewsid'] ?? '',
    );
  }
}

typedef NoticeLink = ({Uri url, String label, bool attachment});

class NoticeDetail {
  const NoticeDetail(this.title, this.paragraphs, this.links, this.hasMedia);

  final String title;
  final List<String> paragraphs;
  final List<NoticeLink> links;
  final bool hasMedia;
}

Uri? noticeWebLink(String value, {Uri? base}) {
  final raw = value.trim();
  if (raw.isEmpty || raw.startsWith('#')) return null;
  final parsed = Uri.tryParse(raw);
  if (parsed == null) return null;
  final uri = base?.resolveUri(parsed) ?? parsed;
  return (uri.isScheme('https') || uri.isScheme('http')) &&
          uri.host.isNotEmpty &&
          uri.userInfo.isEmpty
      ? uri
      : null;
}

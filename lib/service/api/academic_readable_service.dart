import 'package:fzu_assistant/model/academic_readable_page.dart';
import 'package:fzu_assistant/service/api/api_client.dart';
import 'package:fzu_assistant/service/api/academic_readable_parser.dart';
import 'package:fzu_assistant/service/api/html_helper.dart';

/// Read-only snapshot of the academic shortcut pages. Actions stay on the
/// original site, opened separately through the existing authenticated WebView.
class AcademicReadableService {
  static const _origin = 'https://jwcjwxt2.fzu.edu.cn:81/student/';
  static const allowedPaths = {
    'glxk/xqxk/xqxk_cszt.aspx',
    'glxk/xxk/xxk_cszt.aspx',
    'glxk/cxxk/cxxk_cszt.aspx',
    'glxk/erzyxk/erzyxk_cszt.aspx',
    'glsq/zzysq/zzyapplication.aspx',
    'glsq/hksq/hkapplication.aspx',
    'glsq/mxsq/mxapplication.aspx',
    'glsq/fxsq/fxapplication.aspx',
    'glsq/jssq/classroomapplication.aspx',
    'glsq/xftd/xftd_cszt.aspx',
    'glsq/majordistribution/major_cszt.aspx',
    'glsq/xxzcy/xxzcy_cszt.aspx',
    'xszfk/xsz_bk.aspx',
    'xszfk/xsz_bfk.aspx',
    'xszfk/xsz_gg.aspx',
    'bylw/bylw_list.aspx',
  };

  static String originalUrl(String path) {
    if (!allowedPaths.contains(path)) {
      throw ArgumentError.value(path, 'path', 'Unknown academic shortcut');
    }
    return '$_origin$path';
  }

  Future<AcademicReadablePage> fetch(String path) async {
    final url = originalUrl(path);
    final session = ApiClient.instance.captureSession();
    final query = {'id': session.identifier};
    var document = await HtmlHelper.fetchHtml(url, queryParameters: query);
    session.check();
    // A few old ASPX endpoints still send GBK without declaring the charset.
    if (document.body?.text.contains('\uFFFD') ?? false) {
      (document, _) = await HtmlHelper.fetchHtmlGbk(
        url,
        queryParameters: query,
      );
      session.check();
    }
    return AcademicReadableParser.parse(document);
  }
}

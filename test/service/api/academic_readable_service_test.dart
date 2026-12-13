import 'package:flutter_test/flutter_test.dart';
import 'package:fzu_assistant/service/api/academic_readable_service.dart';

void main() {
  const paths = {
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

  test('16 个快捷入口各自对应的官方地址', () {
    expect(AcademicReadableService.allowedPaths, paths);
    for (final path in paths) {
      expect(
        AcademicReadableService.originalUrl(path),
        'https://jwcjwxt2.fzu.edu.cn:81/student/$path',
      );
    }
  });

  test('拒绝清单外的地址和路径穿越', () {
    for (final path in [
      '',
      '../admin.aspx',
      'glxk/xqxk/other.aspx',
      'glbm/lecture/jxjt_cszt.aspx',
    ]) {
      expect(
        () => AcademicReadableService.originalUrl(path),
        throwsArgumentError,
      );
    }
  });
}

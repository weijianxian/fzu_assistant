/// CSS for the official academic portal inside the app's WebView.
///
/// The caller selects the URL and injects a mobile viewport for legacy pages.
/// These rules affect phone-sized screens only; they do not change form actions,
/// link behavior, or the desktop layout.
const kAcademicPortalCss = '''
@media screen and (max-width: 600px), screen and (max-device-width: 600px) {
  html {
    -webkit-text-size-adjust: 100%;
  }

  body {
    margin: 8px;
    padding-bottom: 8px;
    font-size: 16px;
    line-height: 1.5;
    overflow-x: auto;
    overflow-wrap: anywhere;
  }

  td, th {
    font-size: 16px;
    line-height: 1.5;
    overflow-wrap: anywhere;
  }

  form {
    max-width: 100%;
  }

  input, select, textarea, button {
    box-sizing: border-box;
    max-width: 100%;
  }

  input[type="text"], input[type="password"], textarea, select {
    font-size: 16px;
  }
}
''';

/// Four /student/glxk/... selection entry pages. Their wide 100% tables keep
/// readable columns and scroll horizontally on a phone instead of squeezing
/// the selection controls and course rows.
const kAcademicPortalSelectionCss = '''
@media screen and (max-width: 600px), screen and (max-device-width: 600px) {
  form table[width="100%"] {
    min-width: 680px;
  }
}
''';

/// /jcxx/xsxx/StudentInformation.aspx. The observed 600px information table
/// sits inside an outer 100% table in form#form1.
const kAcademicPortalStudentInformationCss = '''
@media screen and (max-width: 600px), screen and (max-device-width: 600px) {
  form#form1 table[width="600"],
  form#form1 table[width="600px"],
  form#form1 table[style*="width:600px"],
  form#form1 table[style*="width: 600px"] {
    width: 100% !important;
    max-width: 600px;
    min-width: 0;
    table-layout: auto;
  }

  form#form1 table[width="100%"] {
    max-width: 100%;
  }
}
''';

/// /pyfa/pyjh/pyjh_list.aspx and pyfa_bzy.aspx. Keep result tables intact
/// while allowing long labels and select filters to fit the phone viewport.
const kAcademicPortalCultivatePlanCss = '''
@media screen and (max-width: 600px), screen and (max-device-width: 600px) {
  select[id\$="dpl"],
  select[id\$="DDL_syxw"] {
    max-width: calc(100vw - 24px);
  }
}
''';

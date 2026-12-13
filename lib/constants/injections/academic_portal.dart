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

/// Course-selection entry pages and the student application pages exposed by
/// the academic shortcuts. The WebView receives this narrow rule in addition
/// to [kAcademicPortalCss].
const kAcademicPortalFormsPattern =
    r'^https://jwcjwxt2\.fzu\.edu\.cn:81/student/(?:'
    r'glxk/(?:xqxk|xxk|cxxk|erzyxk)/[^?#]*_cszt\.aspx'
    r'|glsq/(?:'
    r'zzysq/zzyapplication|hksq/hkapplication|mxsq/mxapplication|'
    r'fxsq/fxapplication|jssq/classroomapplication|xftd/xftd_cszt|'
    r'majordistribution/major_cszt|xxzcy/xxzcy_cszt'
    r')\.aspx'
    r')(?:[?#]|$)';

/// Only the WebForms result tables are wrapped. Header and layout tables stay
/// untouched, and the wrapper does not change form controls or form actions.
const kAcademicPortalDataTableSelector =
    "form#form1 table[id^='ContentPlaceHolder1_DataList_']";

/// Wraps each known DataList result table in its own horizontal scroller.
/// The marker makes repeated WebView evaluations idempotent; the media query
/// check keeps desktop layout free of wrappers.
const kAcademicPortalFormsJs =
    '''
(() => {
  if (!window.matchMedia(
    "(max-width: 600px), (max-device-width: 600px)"
  ).matches) return;

  const marker = "data-fzu-academic-table-scroll";
  const cellMarker = "data-fzu-academic-table-cell";
  const tables = document.querySelectorAll("$kAcademicPortalDataTableSelector");
  for (const table of tables) {
    if (table.closest("[" + marker + "]")) continue;
    const cell = table.closest("td, th");
    if (cell) cell.setAttribute(cellMarker, "1");
    const parent = table.parentNode;
    if (!parent) continue;
    const scroller = document.createElement("div");
    scroller.setAttribute(marker, "1");
    scroller.className = "fzu-academic-table-scroll";
    parent.insertBefore(scroller, table);
    scroller.appendChild(table);
  }

  const filter = document.querySelector("#ContentPlaceHolder1_DDL_xy");
  const filterTable = filter ? filter.closest("table") : null;
  if (filterTable) filterTable.setAttribute("data-fzu-academic-filter", "1");
})();
''';

/// Mobile-only form and result-table treatment for the selection and
/// application pages. Each result table scrolls independently, while native
/// inputs, selects, textareas and submit controls remain in their original
/// form and keep their original actions.
const kAcademicPortalFormsCss = r'''
@media screen and (max-width: 600px), screen and (max-device-width: 600px) {
  [data-fzu-academic-table-cell] {
    box-sizing: border-box;
    width: 100%;
    max-width: 100vw;
    min-width: 0;
  }

  [data-fzu-academic-table-scroll] {
    display: block;
    box-sizing: border-box;
    width: 100%;
    max-width: 100%;
    min-width: 0;
    contain: inline-size;
    overflow-x: auto;
    overflow-y: hidden;
    -webkit-overflow-scrolling: touch;
    overscroll-behavior-x: contain;
  }

  [data-fzu-academic-table-scroll] > table {
    width: max-content;
    min-width: 100%;
    max-width: none;
    table-layout: auto;
  }

  [data-fzu-academic-table-scroll] > table td,
  [data-fzu-academic-table-scroll] > table th {
    white-space: normal;
    overflow-wrap: anywhere;
  }

  [data-fzu-academic-filter] {
    display: block;
    box-sizing: border-box;
    width: 100%;
    max-width: 100%;
  }

  [data-fzu-academic-filter] > tbody,
  [data-fzu-academic-filter] > tbody > tr,
  [data-fzu-academic-filter] > tbody > tr > td {
    display: block;
    box-sizing: border-box;
    width: auto !important;
    max-width: 100%;
  }

  form#form1 input[type="text"],
  form#form1 input[type="password"],
  form#form1 select,
  form#form1 textarea {
    box-sizing: border-box;
    max-width: 100%;
    font-size: 16px;
  }

  form#form1 select {
    max-width: calc(100vw - 16px);
  }

  form#form1 textarea {
    width: 100%;
    min-height: 5em;
  }

  form#form1 input[type="submit"],
  form#form1 input[type="button"],
  form#form1 button {
    min-height: 44px;
    padding: 8px 14px;
    font-size: 16px;
  }
}
''';

/// The official empty-classroom query page is outside the /student/ rules.
/// It has known query/result selects (#jslxdpl, #jsdpl), but no table layout is
/// assumed here; only the form controls are made phone-usable.
const kAcademicPortalEmptyRoomPattern =
    r'^https://jwcjwxt2\.fzu\.edu\.cn:81/kkgl/kbcx/kbcx_kjs\.aspx(?:[?#]|$)';

const kAcademicPortalEmptyRoomCss = r'''
@media screen and (max-width: 600px), screen and (max-device-width: 600px) {
  html {
    -webkit-text-size-adjust: 100%;
  }

  body {
    margin: 8px;
    padding-bottom: 8px;
    font-size: 16px;
    line-height: 1.5;
    overflow-wrap: anywhere;
  }

  form#form1 {
    max-width: 100%;
  }

  form#form1 td,
  form#form1 th {
    font-size: 16px;
    line-height: 1.5;
    overflow-wrap: anywhere;
  }

  form#form1 input[type="text"],
  form#form1 input[type="password"],
  form#form1 select,
  form#form1 textarea {
    box-sizing: border-box;
    max-width: 100%;
    font-size: 16px;
  }

  form#form1 select {
    max-width: calc(100vw - 16px);
  }

  #jslxdpl,
  #jsdpl {
    width: auto;
    max-width: 100%;
  }

  form#form1 input[type="submit"],
  form#form1 input[type="button"],
  form#form1 button {
    min-height: 44px;
    padding: 8px 14px;
    font-size: 16px;
  }
}
''';

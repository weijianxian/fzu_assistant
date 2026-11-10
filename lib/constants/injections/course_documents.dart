// CSS and URI rules for the two course document pages opened in WebView.
// site_injections.dart owns registration; keep this module independent of it.
const kTeachingProgramPattern =
    r'^https://jwcjwxt2\.fzu\.edu\.cn:\d+/pyfa/jxdg/TeachingProgram_view\.aspx(?:[?#]|$)';
const kTeachingPlanPattern =
    r'^https://jwcjwxt2\.fzu\.edu\.cn:\d+/pyfa/skjh/TeachingPlan_view\.aspx(?:[?#]|$)';

const kCourseDocumentViewportJs = '''
  (() => {
    if (document.querySelector('meta[name="viewport"]')) return;
    var viewport = document.createElement("meta");
    viewport.name = "viewport";
    viewport.content = "width=device-width, initial-scale=1";
    document.head.appendChild(viewport);
  })();
''';

const kTeachingProgramMainTableSelector = 'table[width="600px"]';
const kTeachingPlanMainTableSelector = 'table[width="800"]';

// The 600px document should fit a phone. Limit cell rules to the main
// table's own rows so nested tables retain their original layout.
const kTeachingProgramCss =
    '''
  @media screen and (max-width: 600px) and (pointer: coarse) {
    html { -webkit-text-size-adjust: 100%; }
    body {
      box-sizing: border-box;
      margin: 0;
      padding: 8px;
      font-size: 16px;
      line-height: 1.5;
      overflow-wrap: anywhere;
    }
    $kTeachingProgramMainTableSelector {
      box-sizing: border-box;
      width: 100% !important;
      max-width: 600px;
      table-layout: auto !important;
      margin-inline: auto;
    }
    $kTeachingProgramMainTableSelector > tbody > tr > td {
      padding: 6px;
      vertical-align: top;
      overflow-wrap: anywhere;
    }
    $kTeachingProgramMainTableSelector table {
      max-width: 100%;
    }
    font[size="4"] { font-size: 20px !important; }
    font[size="+1"] { font-size: 16px !important; }
  }
''';

// This document has many columns. Keep its original 800px width and let the
// phone viewport pan across the table instead of squeezing the columns.
const kTeachingPlanCss =
    '''
  @media screen and (max-width: 600px) and (pointer: coarse) {
    html { -webkit-text-size-adjust: 100%; }
    body {
      margin: 0;
      padding: 8px;
      font-size: 14px;
      line-height: 1.5;
      overflow-x: auto;
    }
    $kTeachingPlanMainTableSelector {
      width: 800px !important;
      table-layout: auto !important;
    }
    $kTeachingPlanMainTableSelector > tbody > tr > td {
      padding: 6px 8px;
      vertical-align: top;
      overflow-wrap: anywhere;
    }
  }
''';

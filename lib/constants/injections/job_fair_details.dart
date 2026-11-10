/// Official recruiting event details opened from the native job fair list.
const kJobFairDetailPattern =
    r'^https?://fjrclh\.fzu\.edu\.cn/cms/(?:zphdetail|xjhdetail)\.html(?:[?#]|$)';

// Both official templates comment out their viewport tag.
const kJobFairDetailViewportJs = '''
  (() => {
    if (document.querySelector('meta[name="viewport"]')) return;
    const viewport = document.createElement('meta');
    viewport.name = 'viewport';
    viewport.content = 'width=device-width, initial-scale=1';
    document.head.appendChild(viewport);
  })();
''';

/// Make the fixed-width detail columns readable on a phone while preserving
/// the official navigation, tabs, links and wide event timeline.
const kJobFairDetailCss = '''
  @media screen and (max-width: 767px) {
    html { -webkit-text-size-adjust: 100%; }
    body { min-width: 0; overflow-x: hidden; }

    .cmstopnav { height: auto; }
    .cmstopnav .home-top {
      box-sizing: border-box;
      width: 100%;
      padding: 12px;
    }
    .cmstopnav .home-logo {
      display: block;
      width: 100%;
      max-width: 600px;
      max-height: none;
      height: auto;
      margin: 0;
    }
    .cmstopnav .home-login {
      float: none;
      width: 100%;
      line-height: normal;
    }
    .cmstopnav .serach {
      display: flex;
      align-items: center;
      width: 100%;
      height: 52px;
    }
    .cmstopnav .select {
      position: relative;
      flex: 0 0 74px;
      float: none;
      margin: 0;
    }
    .cmstopnav .serach-text {
      display: flex;
      flex: 1;
      min-width: 0;
      float: none;
      height: auto;
      margin: 0;
    }
    .cmstopnav .googletext {
      flex: 1;
      min-width: 0;
      width: auto;
    }
    .cmstopnav .serachimg {
      flex: 0 0 auto;
      float: none;
      height: 40px;
      margin: 0;
      padding: 0 12px;
    }

    .cmstopnav, .cmsnav {
      max-width: 100%;
      overflow-x: auto;
      -webkit-overflow-scrolling: touch;
    }
    .cmsnav .nav-top { max-width: none; }

    .doc-main {
      box-sizing: border-box;
      width: 100%;
      max-width: 100%;
      padding: 0 12px;
      overflow-wrap: anywhere;
    }
    .doc-main * { box-sizing: border-box; }
    .doc-main img, .doc-main video, .doc-main iframe {
      max-width: 100%;
      height: auto;
    }

    /* The career talk has a 280px side column and a 900px article column. */
    .doc-main > div[style*="max-width: 1200px"] {
      width: 100%;
      max-width: 100% !important;
      margin-top: 12px !important;
    }
    .doc-main > div[style*="max-width: 1200px"] > div[style*="width: 280px"],
    .doc-main > div[style*="max-width: 1200px"] > div[style*="width: 900px"] {
      box-sizing: border-box;
      float: none !important;
      width: 100% !important;
      margin-left: 0 !important;
    }
    .doc-main .cms-left-nav {
      width: 100% !important;
      min-height: 0 !important;
      margin: 0 0 12px !important;
    }
    .doc-main .cms-left-nav > div:first-child {
      margin: 12px 0 !important;
    }
    .doc-main .cms-left-nav ul {
      display: flex;
      gap: 12px;
      margin: 0 12px !important;
      padding: 0;
      overflow-x: auto;
    }
    .doc-main .cms-left-nav li {
      flex: 0 0 auto;
      float: none !important;
      width: auto !important;
      padding: 0 8px;
      white-space: nowrap;
    }
    .doc-main [style*="margin-left: 34px"] {
      margin-left: 12px !important;
      margin-right: 12px !important;
    }
    .doc-main [style*="width: 725px"],
    .doc-main [style*="width: 716px"] {
      width: 100% !important;
      max-width: 100% !important;
    }

    /* The job fair has a 1200px main panel and a 1120px event header. */
    .doc-main .main {
      display: block;
      width: 100%;
      max-width: 100%;
      margin-top: 12px;
    }
    .doc-main .am-tabs { margin: 12px !important; }
    .doc-main .main > div[style*="margin: 30px 40px"] {
      margin: 12px !important;
      min-width: 0;
      overflow-x: auto;
    }
    .doc-main .top_titleinfo {
      display: block;
      width: 100% !important;
    }
    .doc-main .top_titleinfo > div[style*="width: 950px"] {
      width: 100% !important;
    }
    .doc-main .item-state-box {
      max-width: 100%;
      overflow-x: auto;
      -webkit-overflow-scrolling: touch;
    }
    .doc-main .item-state-box > div { min-width: 900px; }
    .doc-main .dian_a1 {
      overflow-x: auto;
      white-space: nowrap;
    }

    .doc-main pre {
      box-sizing: border-box;
      width: 100% !important;
      max-width: 100%;
      max-height: none !important;
      overflow-x: auto;
      overflow-y: visible !important;
      white-space: pre-wrap;
      overflow-wrap: anywhere;
      word-break: break-word;
      font-size: 16px !important;
      line-height: 1.5;
    }
  }
''';

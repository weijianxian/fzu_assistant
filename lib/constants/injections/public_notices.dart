/// Public jwch article documents opened by the notice list or article links.
///
/// Match only the HTTPS host and article path. The notice list opens
/// /content.jsp with query parameters, while links inside articles use
/// /info/{tree}/{news}.htm.
const kPublicNoticePattern =
    r'^https://jwch\.fzu\.edu\.cn/(?:content\.jsp|info/\d+/\d+\.htm)(?:[?#]|$)';

/// Add a phone viewport and an independent scrollport around each article
/// table. Wrapping preserves the site's table, thead and tbody column layout.
const kPublicNoticeDocumentJs = '''
  (() => {
    if (!document.querySelector('meta[name="viewport"]')) {
      const viewport = document.createElement('meta');
      viewport.name = 'viewport';
      viewport.content = 'width=device-width, initial-scale=1';
      document.head.appendChild(viewport);
    }
    if (!window.matchMedia('(max-width: 767px)').matches) return;
    for (const table of document.querySelectorAll('.w-main .v_news_content table')) {
      if (table.closest('.fzu-notice-table-scroll') || table.parentElement.closest('table')) {
        continue;
      }
      const scrollport = document.createElement('div');
      scrollport.className = 'fzu-notice-table-scroll';
      table.before(scrollport);
      scrollport.appendChild(table);
    }
  })();
''';

/// Keep the official article, header links and font controls; constrain only
/// the phone layout and give wide tables/attachments their own scroll area.
const kPublicNoticeCss = '''
  @media screen and (max-width: 767px) {
    /* The fixed 66px next/previous arrows cover article text on a phone.
       The same links remain available in .nav-single below the article. */
    .nav-links {
      display: none !important;
    }

    /* The site's body uses min-width: max-content; it otherwise grows to the
       1294px header even when the article itself is made responsive. */
    body,
    .page {
      box-sizing: border-box;
      min-width: 0 !important;
      width: 100% !important;
      max-width: 100%;
    }

    .w-top,
    .w-footer {
      width: 100%;
      max-width: 100%;
      overflow-x: auto;
      -webkit-overflow-scrolling: touch;
    }

    .w-main-dh,
    .w-main .wapper {
      box-sizing: border-box;
      width: 100% !important;
      max-width: 100%;
    }

    .w-main-dh {
      overflow-wrap: anywhere;
    }

    .w-main .xl_main {
      box-sizing: border-box;
      min-width: 0;
      padding: 16px 12px;
    }

    .w-main .xl_tit h4 {
      font-size: 22px;
      line-height: 1.4;
      overflow-wrap: anywhere;
    }

    .w-main .xl_sj span {
      display: inline-block;
      padding-left: 29px;
      padding-right: 12px;
    }

    .w-main .xl_sj,
    .w-main .bdsharebuttonbox {
      float: none;
      max-width: 100%;
    }

    .w-main .bdsharebuttonbox {
      overflow-x: auto;
      white-space: nowrap;
    }

    .w-main #detailCon,
    .w-main .TRS_Editor,
    .w-main .articelMain,
    .w-main #vsb_content,
    .w-main .v_news_content {
      box-sizing: border-box;
      min-width: 0;
      width: 100% !important;
      max-width: 100% !important;
    }

    .w-main #detailCon {
      overflow-x: hidden;
      overflow-x: clip;
    }

    .w-main .v_news_content {
      overflow-wrap: break-word;
    }

    .w-main .v_news_content img,
    .w-main .v_news_content video {
      max-width: 100% !important;
      height: auto !important;
    }

    .w-main .v_news_content iframe,
    .w-main .v_news_content embed {
      max-width: 100% !important;
    }

    .w-main .v_news_content .fzu-notice-table-scroll {
      box-sizing: border-box;
      width: 100% !important;
      max-width: 100% !important;
      overflow-x: auto;
      -webkit-overflow-scrolling: touch;
    }

    .w-main .v_news_content .fzu-notice-table-scroll > table {
      width: max-content !important;
      min-width: 100%;
      max-width: none !important;
    }

    /* Visual SiteBuilder puts download links in a direct child list. */
    .w-main .xl_main > ul {
      max-width: 100%;
      overflow-x: auto;
      -webkit-overflow-scrolling: touch;
    }

    .w-main .xl_main > ul > li {
      width: max-content;
      min-width: 100%;
      white-space: nowrap;
    }
  }
''';

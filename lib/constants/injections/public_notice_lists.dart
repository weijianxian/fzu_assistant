/// Public jwch list pages opened from the native notice and toolbox entries.
///
/// Verified against the live Visual SiteBuilder templates for the five root
/// lists and their numeric pagination pages. Category pages such as
/// /jxtz/zhk.htm and article pages are intentionally excluded.
const kPublicNoticeListPattern =
    r'^https://jwch\.fzu\.edu\.cn/(?:jxtz|gsgg|jxwj|bszn|xzzq)(?:\.htm|/\d+\.htm)(?:[?#]|$)';

/// Fit the fixed-width list template into a phone viewport.
///
/// The official page already has a viewport meta tag. The shared 1294px
/// header, breadcrumb, list panel and footer are made fluid; the search form
/// and horizontal section navigation remain available, list rows wrap instead
/// of truncating titles, and every pagination control remains visible.
const kPublicNoticeListCss = '''
  @media screen and (max-width: 767px) {
    html {
      width: 100%;
      max-width: 100%;
      overflow-x: hidden;
      -webkit-text-size-adjust: 100%;
    }

    body {
      box-sizing: border-box;
      width: 100% !important;
      max-width: 100%;
      min-width: 0 !important;
      margin: 0 auto;
      overflow-x: hidden;
    }

    .page {
      box-sizing: border-box;
      width: 100% !important;
      max-width: 100%;
      min-width: 0;
      overflow-x: hidden;
    }

    .w-header,
    .w-main-dh,
    .wapper,
    .w-footer .footer {
      box-sizing: border-box;
      width: 100% !important;
      max-width: 100%;
      min-width: 0;
    }

    .w-header {
      height: auto !important;
      padding: 12px;
    }

    .w-header .w-right {
      position: static !important;
      float: none !important;
      width: 100%;
      height: auto !important;
      line-height: normal !important;
    }

    .w-header .w-right .box {
      float: none !important;
      width: 100%;
      margin: 0 !important;
    }

    .w-header form {
      display: flex !important;
      width: 100%;
      gap: 8px;
    }

    .top_inptext {
      flex: 1 1 auto;
      width: auto !important;
      min-width: 0;
      margin: 0 !important;
      box-sizing: border-box;
    }

    .top_inpbtn {
      flex: 0 0 88px;
      width: 88px !important;
      box-sizing: border-box;
    }

    .w-header .logo {
      position: static !important;
      display: block;
      width: auto !important;
      max-width: 100%;
      height: auto !important;
      margin-top: 12px;
      transform: none !important;
    }

    .jwczc {
      padding-top: 0 !important;
      margin-top: 8px;
    }

    .w-header .list {
      position: static !important;
      right: auto !important;
      bottom: auto !important;
      width: 100%;
      max-width: 100%;
      height: auto !important;
      margin-top: 8px;
      overflow-x: auto;
      -webkit-overflow-scrolling: touch;
    }

    .w-header .list ul {
      display: flex !important;
      width: max-content;
      min-width: 100%;
      height: auto !important;
    }

    .w-header .list li {
      flex: 0 0 auto;
      float: none !important;
      height: auto !important;
      margin: 0 14px 0 0;
      white-space: nowrap;
    }

    .w-main-dh {
      margin: 12px auto !important;
      padding: 0 12px;
    }

    .w-main-dh-text {
      padding-left: 36px;
      overflow-wrap: anywhere;
    }

    .wapper {
      margin: 0 auto 20px !important;
      padding: 0 12px;
    }

    .ny_box {
      box-sizing: border-box;
      width: 100%;
      max-width: 100%;
    }

    .gl-bk {
      box-sizing: border-box;
      padding: 16px 12px;
    }

    .gl-tit {
      display: flex;
      flex-wrap: wrap;
      align-items: center;
      gap: 8px;
    }

    .gl-tit h4 {
      float: none;
    }

    .gl-tit .xl_cx_box-img {
      position: relative;
      float: none !important;
      margin-left: auto;
    }

    .gl-tit .xl_cx_box {
      right: 0;
      left: auto;
      top: 100%;
    }

    .top-filter {
      box-sizing: border-box;
      width: 100%;
      max-width: 100%;
      margin-top: 12px !important;
      padding: 12px !important;
    }

    .top-filter .fbnf001,
    .top-filter .rt-pt,
    .top-filter ul,
    .top-filter li {
      float: none !important;
      width: auto !important;
      max-width: 100%;
    }

    .top-filter .rt-pt li {
      display: flex;
      flex-wrap: wrap;
      align-items: center;
      gap: 4px;
    }

    .top-filter .rv-pt span {
      float: none;
    }

    .top-filter .rt-pt li > a {
      float: none !important;
      box-sizing: border-box;
      height: auto !important;
      min-height: 40px;
      margin: 2px 4px 2px 0;
      padding: 8px;
      line-height: 24px;
    }

    .box-gl {
      margin-top: 12px;
    }

    .list-gl li {
      box-sizing: border-box;
      height: auto !important;
      min-height: 44px;
      padding: 8px 0 8px 12px;
      line-height: 1.5;
      white-space: normal;
      overflow: visible !important;
      text-overflow: clip;
      overflow-wrap: anywhere;
    }

    .list-gl li .doclist_time {
      float: none;
      display: block;
      margin-bottom: 2px;
    }

    .list-gl li > a {
      overflow-wrap: anywhere;
    }

    .ecms_pag,
    .ecms_pagination,
    .pb_sys_common {
      box-sizing: border-box;
      width: 100%;
      max-width: 100%;
    }

    .pb_sys_common {
      display: flex;
      flex-wrap: wrap;
      align-items: center;
      gap: 6px;
      margin-top: 12px !important;
      text-align: left !important;
    }

    .pb_sys_common .p_pages {
      display: flex;
      flex-wrap: wrap;
      align-items: center;
      gap: 6px;
      width: 100%;
      margin-left: 0 !important;
    }

    .pb_sys_common .p_pages > span {
      margin-left: 0 !important;
    }

    .pb_sys_common .p_fun_d,
    .pb_sys_common .p_no_d,
    .pb_sys_common .p_no_o,
    .pb_sys_common .p_fun a,
    .pb_sys_common .p_no a,
    .pb_sys_common .p_prev a,
    .pb_sys_common .p_next a {
      display: inline-flex;
      align-items: center;
      justify-content: center;
      box-sizing: border-box;
      min-width: 30px;
      height: 40px;
      margin: 0;
      padding: 0 8px;
      line-height: 1;
    }

    .pb_sys_common .p_dot {
      margin: 0 2px !important;
    }

    .pb_sys_common .p_t,
    .pb_sys_common .p_goto {
      display: inline-flex;
      align-items: center;
      gap: 4px;
      margin-top: 6px;
    }

    .w-footer {
      width: 100% !important;
      height: auto !important;
      padding-bottom: 16px;
    }

    .w-footer .footer {
      height: auto !important;
      padding: 20px 12px;
    }

    .w-footer .footer .mobile,
    .w-footer .footer .message,
    .w-footer .footer .erm {
      float: none !important;
      box-sizing: border-box;
      width: 100% !important;
      max-width: 100%;
      margin: 0 !important;
      padding: 12px 0 !important;
      border-left: 0 !important;
    }

    .w-footer .footer .mobile {
      padding-top: 0 !important;
    }

    .w-footer .footer .message {
      display: flex;
      flex-wrap: wrap;
      gap: 16px;
    }

    .w-footer .footer .message .box {
      margin: 0 !important;
    }

    .w-footer .footer .erm .box {
      margin-right: 16px;
    }

    .w-footer .bottom-text {
      position: static !important;
      margin-top: 12px;
      text-align: left;
    }
  }
''';

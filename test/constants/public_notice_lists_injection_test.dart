import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:fzu_assistant/constants/injections/public_notice_lists.dart';
import 'package:html/parser.dart' as html;

void main() {
  final listPath = RegExp(kPublicNoticeListPattern);

  test('matches the five public root lists and numeric pagination pages', () {
    for (final path in [
      '/jxtz.htm',
      '/jxtz/1.htm',
      '/jxtz/216.htm',
      '/gsgg.htm',
      '/gsgg/10.htm',
      '/jxwj.htm',
      '/jxwj/8.htm',
      '/bszn.htm',
      '/bszn/1.htm',
      '/xzzq.htm',
      '/xzzq/3.htm',
    ]) {
      expect(
        listPath.hasMatch('https://jwch.fzu.edu.cn$path'),
        isTrue,
        reason: path,
      );
    }
    expect(
      listPath.hasMatch('https://jwch.fzu.edu.cn/jxtz.htm?from=app'),
      isTrue,
    );
    expect(
      listPath.hasMatch('https://jwch.fzu.edu.cn/gsgg/10.htm#page'),
      isTrue,
    );
  });

  test('excludes category, article, download and unrelated URLs', () {
    for (final url in [
      'http://jwch.fzu.edu.cn/jxtz.htm',
      'https://jwch.fzu.edu.cn.evil.example/jxtz.htm',
      'https://another.fzu.edu.cn/jxtz.htm',
      'https://jwch.fzu.edu.cn/jxtz',
      'https://jwch.fzu.edu.cn/jxtz/',
      'https://jwch.fzu.edu.cn/jxtz/zhk.htm',
      'https://jwch.fzu.edu.cn/jxtz/1.html',
      'https://jwch.fzu.edu.cn/jxtz/1.htm/other',
      'https://jwch.fzu.edu.cn/jxtz/1.htm.bak',
      'https://jwch.fzu.edu.cn/info/1036/14947.htm',
      'https://jwch.fzu.edu.cn/content.jsp?wbnewsid=14945',
      'https://jwch.fzu.edu.cn/system/_content/download.jsp',
      'https://jwch.fzu.edu.cn/zjjz.htm',
      'https://jwch.fzu.edu.cn/djzq.htm',
    ]) {
      expect(listPath.hasMatch(url), isFalse, reason: url);
    }
  });

  test('CSS is phone-only and keeps the page fluid', () {
    expect(
      kPublicNoticeListCss,
      contains('@media screen and (max-width: 767px)'),
    );
    expect(kPublicNoticeListCss, contains('min-width: 0 !important'));
    expect(kPublicNoticeListCss, contains('width: 100% !important'));
    expect(kPublicNoticeListCss, contains('overflow-x: hidden'));
    expect(kPublicNoticeListCss, contains('overflow-wrap: anywhere'));
  });

  test('CSS preserves search, filters, list rows and explicit pagination', () {
    expect(kPublicNoticeListCss, contains('.w-header form'));
    expect(kPublicNoticeListCss, contains('display: flex !important'));
    expect(kPublicNoticeListCss, contains('.top-filter .rt-pt li'));
    expect(kPublicNoticeListCss, contains('.list-gl li'));
    expect(kPublicNoticeListCss, contains('white-space: normal'));
    expect(kPublicNoticeListCss, contains('.pb_sys_common .p_pages'));
    expect(kPublicNoticeListCss, contains('.pb_sys_common .p_fun a'));
    expect(kPublicNoticeListCss, contains('.pb_sys_common .p_next'));
    expect(kPublicNoticeListCss, contains('.top-filter .rt-pt li > a'));
    expect(kPublicNoticeListCss, contains('min-height: 40px'));
    expect(kPublicNoticeListCss, contains('height: 40px'));
    expect(kPublicNoticeListCss, isNot(contains('display: none')));
  });

  test('selectors match sanitized live root and pagination fixtures', () {
    final fixtures = {
      'test/fixtures/jwch_public/jxtz_root.html': 'search.jsp?wbtreeid=1012',
      'test/fixtures/jwch_public/jxtz_page_1.html':
          '../search.jsp?wbtreeid=1012',
    };

    for (final entry in fixtures.entries) {
      final source = File(entry.key).readAsStringSync();
      final document = html.parse(source);

      expect(document.querySelector('script'), isNull, reason: entry.key);
      expect(document.querySelector('style'), isNull, reason: entry.key);
      expect(document.querySelector('link'), isNull, reason: entry.key);
      expect(document.querySelector('img'), isNull, reason: entry.key);
      expect(source, isNot(contains('https://')), reason: entry.key);
      expect(source, isNot(contains('http://')), reason: entry.key);
      expect(source, isNot(contains('javascript:')), reason: entry.key);

      expect(document.querySelector('.w-main form'), isNull, reason: entry.key);
      final form = document.querySelector('.w-header form');
      expect(form, isNotNull, reason: entry.key);
      expect(form!.attributes['action'], entry.value, reason: entry.key);
      expect(form.querySelector('.top_inptext'), isNotNull, reason: entry.key);
      expect(form.querySelector('.top_inpbtn'), isNotNull, reason: entry.key);

      expect(
        document.querySelector('.w-main-dh .w-main-dh-text'),
        isNotNull,
        reason: entry.key,
      );
      expect(
        document.querySelector('.wapper .ny_box'),
        isNotNull,
        reason: entry.key,
      );
      expect(document.querySelector('.gl-bk'), isNotNull, reason: entry.key);
      expect(
        document.querySelector('.gl-tit h4'),
        isNotNull,
        reason: entry.key,
      );

      final filters = document.querySelectorAll('.top-filter .rt-pt li a');
      expect(filters.length, greaterThanOrEqualTo(8), reason: entry.key);

      final rows = document.querySelectorAll('.list-gl li');
      expect(rows.length, greaterThanOrEqualTo(7), reason: entry.key);
      expect(
        rows.first.querySelector('.doclist_time'),
        isNotNull,
        reason: entry.key,
      );
      expect(rows.first.querySelector('a[href]'), isNotNull, reason: entry.key);

      final pager = document.querySelector('.pb_sys_common .p_pages');
      expect(pager, isNotNull, reason: entry.key);
      expect(
        pager!.querySelector('.p_prev a, .p_prev_d'),
        isNotNull,
        reason: entry.key,
      );
      expect(
        pager.querySelector('.p_next a, .p_next_d'),
        isNotNull,
        reason: entry.key,
      );
    }
  });

  test('CSS selectors resolve in both sanitized fixtures', () {
    final selectors = [
      '.w-header form',
      '.top_inptext',
      '.top_inpbtn',
      '.w-main-dh',
      '.w-main-dh-text',
      '.wapper',
      '.ny_box',
      '.gl-bk',
      '.gl-tit h4',
      '.top-filter',
      '.top-filter .rt-pt li a',
      '.box-gl',
      '.list-gl li',
      '.list-gl li .doclist_time',
      '.pb_sys_common',
      '.pb_sys_common .p_pages',
      '.pb_sys_common .p_fun',
      '.pb_sys_common .p_fun_d',
      '.pb_sys_common .p_no',
      '.pb_sys_common .p_goto',
    ];

    for (final path in [
      'test/fixtures/jwch_public/jxtz_root.html',
      'test/fixtures/jwch_public/jxtz_page_1.html',
    ]) {
      final document = html.parse(File(path).readAsStringSync());
      for (final selector in selectors) {
        expect(
          document.querySelector(selector),
          isNotNull,
          reason: '$path: $selector',
        );
      }
    }
  });
}

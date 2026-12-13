import 'package:fzu_assistant/common/utils/cache_helper.dart';
import 'package:fzu_assistant/constants/sp_keys.dart';
import 'package:fzu_assistant/model/course.dart';
import 'package:fzu_assistant/model/exam_room.dart';
import 'package:fzu_assistant/service/academic_changes_service.dart';
import 'package:fzu_assistant/service/api/api_client.dart';
import 'package:fzu_assistant/service/api/course_service.dart';

typedef CachedExamRooms = ({
  String term,
  List<ExamRoomInfo> rooms,
  int? updatedAt,
});

mixin class ExamRoomService {
  List<String> _cachedExamTerms = [];

  /// 最近一次 getExamRooms 内部获取的学期列表。
  List<String> get cachedExamTerms => _cachedExamTerms;

  Future<(String, List<ExamRoomInfo>)> getExamRoomsForPreferredTerm(
    String preferredTerm, {
    bool useCache = true,
  }) async {
    final session = ApiClient.instance.captureSession();
    final observation = AcademicChangesService.instance.begin(
      session.account ?? '',
    );
    if (ApiClient.instance.usingCachedSession.value) {
      final cached = await loadCachedExamRooms(preferredTerm);
      session.check();
      if (cached == null) throw Exception('当前为缓存模式，该学期暂无考场缓存');
      return (cached.term, cached.rooms);
    }
    final termInfo = await _fetchExamTermInfo();
    session.check();
    final targetTerm = preferredTerm.isNotEmpty
        ? preferredTerm
        : termInfo.terms.firstOrNull ?? '';

    if (targetTerm.isEmpty) throw StateError('教务处未返回可查询的学期，请稍后重试');

    if (useCache) {
      final cached = await _loadCachedExamRooms(targetTerm, session);
      if (cached != null) return (targetTerm, cached.rooms);
    }

    final rooms = await _fetchExamRooms(
      targetTerm,
      termInfo,
      observation,
      session,
    );
    return (targetTerm, rooms);
  }

  Future<CachedExamRooms?> loadCachedExamRooms(String preferredTerm) =>
      _loadCachedExamRooms(
        preferredTerm,
        ApiClient.instance.captureSession(),
        listTerms: true,
      );

  Future<CachedExamRooms?> _loadCachedExamRooms(
    String term,
    AcademicSessionGuard session, {
    bool listTerms = false,
  }) async {
    final maps = await CacheHelper.loadMaps([
      SpKeys.cacheExamRoomsMap,
      SpKeys.cacheCoursesMap,
    ]);
    final exams = maps[SpKeys.cacheExamRoomsMap]!;
    final courses = maps[SpKeys.cacheCoursesMap]!;
    session.check();
    if (listTerms) {
      _cachedExamTerms = {...exams.keys, ...courses.keys}.toList()
        ..sort((a, b) => b.compareTo(a));
    }
    // 自动选择跳过损坏的学期，手动选择只显示指定学期的数据。
    for (final key in term.isEmpty ? _cachedExamTerms : [term]) {
      final cached = Course.cachedTerm(courses[key]);
      final data = ExamRoomInfo.cachedTermData(
        exams[key],
        courses: cached?.courses,
        coursesUpdatedAt: cached?.updatedAt,
      );
      if (data != null) {
        return (term: key, rooms: data.rooms, updatedAt: data.updatedAt);
      }
    }
    return null;
  }

  /// 首页的课程与考场来自同一次选课查询。离线时旧版课表可能没有独立考场缓存。
  Future<({List<Course> courses, List<ExamRoomInfo> exams, bool fromCache})>
  getSchedule(
    CourseService service,
    String term, {
    required bool useCache,
    required bool west2AdjustmentsEnabled,
  }) async {
    final session = ApiClient.instance.captureSession();
    final observation = AcademicChangesService.instance.begin(
      session.account ?? '',
    );
    final result = await service.loadCourses(
      term,
      useCache: useCache,
      west2AdjustmentsEnabled: west2AdjustmentsEnabled,
    );
    session.check();
    final courses = result.courses;
    final List<ExamRoomInfo> exams;
    if (result.fromCache) {
      final map = await CacheHelper.loadMap(SpKeys.cacheExamRoomsMap);
      exams = ExamRoomInfo.cachedTerm(
        map[term],
        courses: courses,
        coursesUpdatedAt: result.updatedAt,
      )!;
    } else {
      exams = await _saveExamRooms(
        term,
        courses,
        observation,
        session,
        updatedAt: result.updatedAt,
      );
    }
    session.check();
    return (courses: courses, exams: exams, fromCache: result.fromCache);
  }

  Future<TermInfo> _fetchExamTermInfo() async {
    final id = ApiClient.instance.userId;
    if (id == null) throw Exception('未登录');

    final termInfo = await CourseService().getTerms();
    _cachedExamTerms = termInfo.terms;
    return termInfo;
  }

  Future<List<ExamRoomInfo>> getExamRooms(
    String term, {
    bool useCache = true,
  }) async {
    if (term.isEmpty) return [];
    final session = ApiClient.instance.captureSession();
    final observation = AcademicChangesService.instance.begin(
      session.account ?? '',
    );

    // 先尝试缓存
    if (useCache || ApiClient.instance.usingCachedSession.value) {
      final cached = await _loadCachedExamRooms(term, session);
      if (cached != null) return cached.rooms;
    }
    if (ApiClient.instance.usingCachedSession.value) {
      throw Exception('当前为缓存模式，该学期暂无考场缓存');
    }

    final termInfo = await _fetchExamTermInfo();
    session.check();
    return _fetchExamRooms(term, termInfo, observation, session);
  }

  Future<List<ExamRoomInfo>> _fetchExamRooms(
    String term,
    TermInfo termInfo,
    AcademicObservation observation,
    AcademicSessionGuard session,
  ) async {
    final courses = await CourseService().getCourses(
      term,
      useCache: false,
      persistCache: false,
      termInfo: termInfo,
    );
    return _saveExamRooms(term, courses, observation, session);
  }

  Future<List<ExamRoomInfo>> _saveExamRooms(
    String term,
    List<Course> courses,
    AcademicObservation observation,
    AcademicSessionGuard session, {
    int? updatedAt,
  }) async {
    session.check();
    final changes = AcademicChangesService.instance;
    final rooms = courses.map(ExamRoomInfo.fromCourse).toList();
    final timestamp = updatedAt ?? DateTime.now().millisecondsSinceEpoch;
    final saved = await changes.saveIfCurrent(
      observation,
      'exams:$term',
      () => CacheHelper.saveForKey(SpKeys.cacheExamRoomsMap, term, {
        'rooms': rooms.map((r) => r.toJson()).toList(),
        'updatedAt': timestamp,
      }, guard: session.check),
    );
    session.check();
    if (!saved) {
      // 同一会话下其他页面已经保存了更新的考场，直接使用最新结果。
      final latest = await _loadCachedExamRooms(term, session);
      if (latest != null) return latest.rooms;
      throw StateError('考场缓存已清除，请重新查询');
    }
    try {
      await changes.observeExams(observation, term, rooms);
    } catch (_) {
      // Retain the successful official data if local history cannot be saved.
    }

    session.check();
    return rooms;
  }
}

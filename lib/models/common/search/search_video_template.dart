import 'dart:convert';

import 'package:PiliPlus/models/common/search/video_search_type.dart';
import 'package:PiliPlus/utils/date_utils.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:PiliPlus/utils/storage_key.dart';
import 'package:get/get.dart';

final DateTime kBiliFirstDate = DateTime(2009, 6, 26);

DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

DateTime _clampBiliDate(DateTime date, DateTime today) {
  final d = _dateOnly(date);
  if (d.isBefore(kBiliFirstDate)) return kBiliFirstDate;
  if (d.isAfter(today)) return today;
  return d;
}

int _startOfDaySeconds(DateTime d) =>
    DateTime(d.year, d.month, d.day, 0, 0, 0).millisecondsSinceEpoch ~/ 1000;

int _endOfDaySeconds(DateTime d) =>
    DateTime(d.year, d.month, d.day, 23, 59, 59).millisecondsSinceEpoch ~/ 1000;

DateTime? _parseIsoDate(String raw) {
  final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(raw);
  if (m == null) return null;
  final y = int.parse(m.group(1)!);
  final mo = int.parse(m.group(2)!);
  final d = int.parse(m.group(3)!);
  if (mo < 1 || mo > 12 || d < 1 || d > 31) return null;
  final dt = DateTime(y, mo, d);
  if (dt.year != y || dt.month != mo || dt.day != d) return null;
  return dt;
}

enum SearchTemplateTimeMode {
  all,
  preset,
  beforeYear,
  customRange,
}

class ResolvedSearchTime {
  const ResolvedSearchTime({
    required this.pubTimeType,
    required this.beginDate,
    required this.endDate,
    required this.customBegin,
    required this.customEnd,
    required this.pubBegin,
    required this.pubEnd,
  });

  final VideoPubTimeType? pubTimeType;
  final DateTime beginDate;
  final DateTime endDate;
  final bool customBegin;
  final bool customEnd;
  final int? pubBegin;
  final int? pubEnd;
}

class SearchVideoTemplate {
  const SearchVideoTemplate({
    required this.id,
    required this.name,
    this.order = ArchiveFilterType.totalrank,
    this.timeMode = SearchTemplateTimeMode.all,
    this.pubTimeType,
    this.beforeYear,
    this.customBeginDate,
    this.customEndDate,
    this.duration = VideoDurationType.all,
    this.zone = VideoZoneType.all,
  });

  final String id;
  final String name;
  final ArchiveFilterType order;
  final SearchTemplateTimeMode timeMode;
  final VideoPubTimeType? pubTimeType;
  final int? beforeYear;
  final DateTime? customBeginDate;
  final DateTime? customEndDate;
  final VideoDurationType duration;
  final VideoZoneType zone;

  SearchVideoTemplate copyWith({
    String? id,
    String? name,
    ArchiveFilterType? order,
    SearchTemplateTimeMode? timeMode,
    VideoPubTimeType? pubTimeType,
    int? beforeYear,
    DateTime? customBeginDate,
    DateTime? customEndDate,
    VideoDurationType? duration,
    VideoZoneType? zone,
    bool clearPubTimeType = false,
    bool clearBeforeYear = false,
    bool clearCustomDates = false,
  }) {
    return SearchVideoTemplate(
      id: id ?? this.id,
      name: name ?? this.name,
      order: order ?? this.order,
      timeMode: timeMode ?? this.timeMode,
      pubTimeType: clearPubTimeType ? null : (pubTimeType ?? this.pubTimeType),
      beforeYear: clearBeforeYear ? null : (beforeYear ?? this.beforeYear),
      customBeginDate: clearCustomDates
          ? null
          : (customBeginDate ?? this.customBeginDate),
      customEndDate: clearCustomDates
          ? null
          : (customEndDate ?? this.customEndDate),
      duration: duration ?? this.duration,
      zone: zone ?? this.zone,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'order': order.name,
    'timeMode': timeMode.name,
    'pubTimeType': pubTimeType?.name,
    'beforeYear': beforeYear,
    'customBeginDate': customBeginDate == null
        ? null
        : DateFormatUtils.longFormat.format(customBeginDate!),
    'customEndDate': customEndDate == null
        ? null
        : DateFormatUtils.longFormat.format(customEndDate!),
    'duration': duration.name,
    'zone': zone.name,
  };

  factory SearchVideoTemplate.fromJson(Map<String, dynamic> json) {
    final orderName = json['order'] as String?;
    final timeModeName = json['timeMode'] as String?;
    final pubTimeName = json['pubTimeType'] as String?;
    final durationName = json['duration'] as String?;
    final zoneName = json['zone'] as String?;
    final beginStr = json['customBeginDate'] as String?;
    final endStr = json['customEndDate'] as String?;

    VideoPubTimeType? parsedPubTime;
    if (pubTimeName != null) {
      for (final e in VideoPubTimeType.values) {
        if (e.name == pubTimeName) {
          parsedPubTime = e;
          break;
        }
      }
    }

    return SearchVideoTemplate(
      id: (json['id'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
      order: ArchiveFilterType.values.firstWhere(
        (e) => e.name == orderName,
        orElse: () => ArchiveFilterType.totalrank,
      ),
      timeMode: SearchTemplateTimeMode.values.firstWhere(
        (e) => e.name == timeModeName,
        orElse: () => SearchTemplateTimeMode.all,
      ),
      pubTimeType: parsedPubTime,
      beforeYear: json['beforeYear'] is int
          ? json['beforeYear'] as int
          : int.tryParse('${json['beforeYear'] ?? ''}'),
      customBeginDate: beginStr == null ? null : _parseIsoDate(beginStr),
      customEndDate: endStr == null ? null : _parseIsoDate(endStr),
      duration: VideoDurationType.values.firstWhere(
        (e) => e.name == durationName,
        orElse: () => VideoDurationType.all,
      ),
      zone: VideoZoneType.values.firstWhere(
        (e) => e.name == zoneName,
        orElse: () => VideoZoneType.all,
      ),
    );
  }

  String get summary {
    final parts = <String>[];
    switch (timeMode) {
      case SearchTemplateTimeMode.all:
        break;
      case SearchTemplateTimeMode.preset:
        if (pubTimeType != null && pubTimeType != VideoPubTimeType.all) {
          parts.add(pubTimeType!.label);
        }
      case SearchTemplateTimeMode.beforeYear:
        if (beforeYear != null) {
          parts.add('${beforeYear!}年及之前');
        }
      case SearchTemplateTimeMode.customRange:
        if (customBeginDate != null && customEndDate != null) {
          parts.add(
            '${DateFormatUtils.longFormat.format(customBeginDate!)}'
            '至'
            '${DateFormatUtils.longFormat.format(customEndDate!)}',
          );
        } else if (customEndDate != null) {
          parts.add('${DateFormatUtils.longFormat.format(customEndDate!)}及之前');
        } else if (customBeginDate != null) {
          parts.add(
            '${DateFormatUtils.longFormat.format(customBeginDate!)}及之后',
          );
        }
    }
    if (order != ArchiveFilterType.totalrank) {
      parts.add(order.desc);
    }
    if (duration != VideoDurationType.all) {
      parts.add(duration.label);
    }
    if (zone != VideoZoneType.all) {
      parts.add(zone.label);
    }
    return parts.isEmpty ? '不限' : parts.join(' · ');
  }

  ResolvedSearchTime resolveTime([DateTime? nowInput]) {
    final now = nowInput ?? DateTime.now();
    final today = _dateOnly(now);
    final defaultBegin = _clampBiliDate(DateTime(now.year, now.month, 1), today);

    switch (timeMode) {
      case SearchTemplateTimeMode.all:
        return ResolvedSearchTime(
          pubTimeType: VideoPubTimeType.all,
          beginDate: defaultBegin,
          endDate: today,
          customBegin: false,
          customEnd: false,
          pubBegin: null,
          pubEnd: null,
        );
      case SearchTemplateTimeMode.preset:
        final type = pubTimeType ?? VideoPubTimeType.all;
        if (type == VideoPubTimeType.all) {
          return ResolvedSearchTime(
            pubTimeType: VideoPubTimeType.all,
            beginDate: defaultBegin,
            endDate: today,
            customBegin: false,
            customEnd: false,
            pubBegin: null,
            pubEnd: null,
          );
        }
        final offsetDays = type == VideoPubTimeType.day
            ? 0
            : type == VideoPubTimeType.week
            ? 6
            : 179;
        final begin = _clampBiliDate(
          DateTime(now.year, now.month, now.day - offsetDays),
          today,
        );
        return ResolvedSearchTime(
          pubTimeType: type,
          beginDate: defaultBegin,
          endDate: today,
          customBegin: false,
          customEnd: false,
          pubBegin: _startOfDaySeconds(begin),
          pubEnd: _endOfDaySeconds(today),
        );
      case SearchTemplateTimeMode.beforeYear:
        final rawYear = beforeYear ?? today.year;
        final year = rawYear.clamp(kBiliFirstDate.year, today.year);
        final end = _clampBiliDate(DateTime(year, 12, 31), today);
        return ResolvedSearchTime(
          pubTimeType: null,
          beginDate: kBiliFirstDate,
          endDate: end,
          customBegin: false,
          customEnd: true,
          pubBegin: _startOfDaySeconds(kBiliFirstDate),
          pubEnd: _endOfDaySeconds(end),
        );
      case SearchTemplateTimeMode.customRange:
        var begin = customBeginDate == null
            ? kBiliFirstDate
            : _clampBiliDate(customBeginDate!, today);
        var end = customEndDate == null
            ? today
            : _clampBiliDate(customEndDate!, today);
        if (end.isBefore(begin)) {
          begin = end;
        }
        return ResolvedSearchTime(
          pubTimeType: null,
          beginDate: begin,
          endDate: end,
          customBegin: customBeginDate != null,
          customEnd: customEndDate != null,
          pubBegin: _startOfDaySeconds(begin),
          pubEnd: _endOfDaySeconds(end),
        );
    }
  }
}

class InlineSearchQuery {
  const InlineSearchQuery({
    required this.rawQuery,
    required this.cleanKeyword,
    required this.hasTimeFilter,
    this.beginDate,
    this.endDate,
    this.customBegin = false,
    this.customEnd = false,
    this.badgeLabel,
  });

  final String rawQuery;
  final String cleanKeyword;
  final bool hasTimeFilter;
  final DateTime? beginDate;
  final DateTime? endDate;
  final bool customBegin;
  final bool customEnd;
  final String? badgeLabel;

  int? get pubBegin => beginDate == null ? null : _startOfDaySeconds(beginDate!);
  int? get pubEnd => endDate == null ? null : _endOfDaySeconds(endDate!);

  static final RegExp _beforeRegExp = RegExp(
    r'^before[:：](\d{4}(?:-\d{2}-\d{2})?)$',
    caseSensitive: false,
  );
  static final RegExp _afterRegExp = RegExp(
    r'^after[:：](\d{4}(?:-\d{2}-\d{2})?)$',
    caseSensitive: false,
  );
  static final RegExp _rangeRegExp = RegExp(r'^(\d{4})\.\.(\d{4})$');

  static InlineSearchQuery parse(String raw, [DateTime? nowInput]) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return InlineSearchQuery(
        rawQuery: raw,
        cleanKeyword: trimmed,
        hasTimeFilter: false,
      );
    }

    final today = _dateOnly(nowInput ?? DateTime.now());
    final maxYear = today.year;
    final tokens = trimmed.split(RegExp(r'\s+'));
    final cleanParts = <String>[];

    DateTime? begin;
    DateTime? end;
    bool customBegin = false;
    bool customEnd = false;
    final labels = <String>[];

    bool isValidYear(int y) => y >= kBiliFirstDate.year && y <= maxYear;

    DateTime? parseBound(String value, {required bool isEnd}) {
      if (value.length == 4) {
        final y = int.tryParse(value);
        if (y == null || !isValidYear(y)) return null;
        return _clampBiliDate(
          isEnd ? DateTime(y, 12, 31) : DateTime(y, 1, 1),
          today,
        );
      }
      final parsed = _parseIsoDate(value);
      if (parsed == null || !isValidYear(parsed.year)) return null;
      return _clampBiliDate(parsed, today);
    }

    for (final token in tokens) {
      final beforeMatch = _beforeRegExp.firstMatch(token);
      if (beforeMatch != null) {
        final val = beforeMatch.group(1)!;
        final bound = parseBound(val, isEnd: true);
        if (bound != null) {
          if (end == null || bound.isBefore(end)) {
            end = bound;
          }
          customEnd = true;
          labels.add(val.length == 4 ? '$val年及之前' : '$val及之前');
          continue;
        }
      }

      final afterMatch = _afterRegExp.firstMatch(token);
      if (afterMatch != null) {
        final val = afterMatch.group(1)!;
        final bound = parseBound(val, isEnd: false);
        if (bound != null) {
          if (begin == null || bound.isAfter(begin)) {
            begin = bound;
          }
          customBegin = true;
          labels.add(val.length == 4 ? '$val年及之后' : '$val及之后');
          continue;
        }
      }

      final rangeMatch = _rangeRegExp.firstMatch(token);
      if (rangeMatch != null) {
        var y1 = int.parse(rangeMatch.group(1)!);
        var y2 = int.parse(rangeMatch.group(2)!);
        if (isValidYear(y1) && isValidYear(y2)) {
          if (y1 > y2) {
            final tmp = y1;
            y1 = y2;
            y2 = tmp;
          }
          final rangeStart = _clampBiliDate(DateTime(y1, 1, 1), today);
          final rangeEnd = _clampBiliDate(DateTime(y2, 12, 31), today);
          if (begin == null || rangeStart.isAfter(begin)) {
            begin = rangeStart;
          }
          if (end == null || rangeEnd.isBefore(end)) {
            end = rangeEnd;
          }
          customBegin = true;
          customEnd = true;
          labels.add('$y1-$y2年');
          continue;
        }
      }

      cleanParts.add(token);
    }

    if ((begin == null && end == null) || cleanParts.isEmpty) {
      return InlineSearchQuery(
        rawQuery: raw,
        cleanKeyword: trimmed,
        hasTimeFilter: false,
      );
    }

    final resolvedBegin = begin ?? kBiliFirstDate;
    final resolvedEnd = end ?? today;
    if (resolvedEnd.isBefore(resolvedBegin)) {
      return InlineSearchQuery(
        rawQuery: raw,
        cleanKeyword: trimmed,
        hasTimeFilter: false,
      );
    }

    return InlineSearchQuery(
      rawQuery: raw,
      cleanKeyword: cleanParts.join(' '),
      hasTimeFilter: true,
      beginDate: resolvedBegin,
      endDate: resolvedEnd,
      customBegin: customBegin,
      customEnd: customEnd,
      badgeLabel: labels.join(' '),
    );
  }
}

abstract final class SearchTemplateStore {
  static const String _starterId = 'builtin_before_2018';
  static bool _loaded = false;

  static final RxList<SearchVideoTemplate> templates =
      <SearchVideoTemplate>[].obs;
  static final RxnString defaultTemplateId = RxnString();

  static void ensureLoaded() {
    if (_loaded) return;
    _loaded = true;

    final box = GStorage.setting;
    if (!box.containsKey(SettingBoxKey.searchVideoTemplates)) {
      const starter = SearchVideoTemplate(
        id: _starterId,
        name: '2018年及之前',
        timeMode: SearchTemplateTimeMode.beforeYear,
        beforeYear: 2018,
      );
      templates.assignAll(const [starter]);
      defaultTemplateId.value = starter.id;
      _persistTemplates();
      box.put(SettingBoxKey.defaultSearchTemplateId, starter.id);
      return;
    }

    final raw = box.get(SettingBoxKey.searchVideoTemplates);
    final loaded = <SearchVideoTemplate>[];
    if (raw is String && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          for (final item in decoded) {
            if (item is Map) {
              final tpl = SearchVideoTemplate.fromJson(
                Map<String, dynamic>.from(item),
              );
              if (tpl.id.isNotEmpty && tpl.name.isNotEmpty) {
                loaded.add(tpl);
              }
            }
          }
        }
      } catch (_) {}
    }
    templates.assignAll(loaded);

    final storedDefault =
        box.get(SettingBoxKey.defaultSearchTemplateId) as String?;
    defaultTemplateId.value =
        storedDefault != null && loaded.any((e) => e.id == storedDefault)
        ? storedDefault
        : null;
  }

  static SearchVideoTemplate? findById(String? id) {
    ensureLoaded();
    if (id == null || id.isEmpty) return null;
    for (final e in templates) {
      if (e.id == id) return e;
    }
    return null;
  }

  static SearchVideoTemplate? get defaultTemplate {
    ensureLoaded();
    return findById(defaultTemplateId.value);
  }

  static void saveTemplate(
    SearchVideoTemplate template, {
    bool setAsDefault = false,
  }) {
    ensureLoaded();
    final index = templates.indexWhere((e) => e.id == template.id);
    if (index == -1) {
      templates.add(template);
    } else {
      templates[index] = template;
    }
    _persistTemplates();
    if (setAsDefault) {
      setDefault(template.id);
    }
  }

  static void deleteTemplate(String id) {
    ensureLoaded();
    templates.removeWhere((e) => e.id == id);
    _persistTemplates();
    if (defaultTemplateId.value == id) {
      setDefault(null);
    }
  }

  static void setDefault(String? id) {
    ensureLoaded();
    final validId =
        id != null && templates.any((e) => e.id == id) ? id : null;
    defaultTemplateId.value = validId;
    if (validId == null) {
      GStorage.setting.delete(SettingBoxKey.defaultSearchTemplateId);
    } else {
      GStorage.setting.put(SettingBoxKey.defaultSearchTemplateId, validId);
    }
  }

  static void moveTemplate(int oldIndex, int insertIndex) {
    ensureLoaded();
    if (oldIndex < 0 || oldIndex >= templates.length) return;
    if (insertIndex < 0 || insertIndex > templates.length) return;
    if (insertIndex == oldIndex || insertIndex == oldIndex + 1) return;
    final item = templates.removeAt(oldIndex);
    final targetIndex = insertIndex > oldIndex ? insertIndex - 1 : insertIndex;
    templates.insert(targetIndex.clamp(0, templates.length), item);
    _persistTemplates();
  }

  static void _persistTemplates() {
    GStorage.setting.put(
      SettingBoxKey.searchVideoTemplates,
      jsonEncode(templates.map((e) => e.toJson()).toList()),
    );
  }
}

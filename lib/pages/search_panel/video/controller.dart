import 'package:PiliPlus/common/widgets/dialog/dialog.dart';
import 'package:PiliPlus/common/widgets/modal_bottom_sheet_layout.dart';
import 'package:PiliPlus/common/widgets/view_safe_area.dart';
import 'package:PiliPlus/http/loading_state.dart';
import 'package:PiliPlus/models/common/search/search_video_template.dart';
import 'package:PiliPlus/models/common/search/video_search_type.dart';
import 'package:PiliPlus/models/search/result.dart';
import 'package:PiliPlus/pages/search/widgets/search_text.dart';
import 'package:PiliPlus/pages/search_panel/controller.dart';
import 'package:PiliPlus/pages/search_result/controller.dart';
import 'package:PiliPlus/utils/app_scheme.dart';
import 'package:PiliPlus/utils/date_utils.dart';
import 'package:PiliPlus/utils/id_utils.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

mixin SearchVideoMixin on SearchVideoController {
  late bool _hasJump2Video = false;

  @override
  void onInit() {
    super.onInit();
    _jump2Video();
  }

  @override
  bool customHandleResponse(bool isRefresh, Success<SearchVideoData> response) {
    if (isRefresh && !_hasJump2Video) {
      _hasJump2Video = true;
      _onPushDetail(response.response.list);
    }
    return super.customHandleResponse(isRefresh, response);
  }

  void _onPushDetail(List<SearchVideoItemModel>? resultList) {
    try {
      final aid = int.tryParse(keyword);
      if (aid != null && resultList?.firstOrNull?.aid == aid) {
        PiliScheme.videoPush(aid, null, showDialog: false);
      }
    } catch (_) {}
  }

  void _jump2Video() {
    if (IdUtils.avRegexExact.hasMatch(keyword)) {
      _hasJump2Video = true;
      PiliScheme.videoPush(
        int.parse(keyword.substring(2)),
        null,
        showDialog: false,
      );
    } else if (IdUtils.bvRegexExact.hasMatch(keyword)) {
      _hasJump2Video = true;
      PiliScheme.videoPush(null, keyword, showDialog: false);
    }
  }
}

class SearchVideoController
    extends SearchPanelController<SearchVideoData, SearchVideoItemModel> {
  SearchVideoController({
    required super.keyword,
    required super.searchType,
    required super.tag,
  });

  @override
  void onInit() {
    initSearchParams();
    super.onInit();
  }

  void initSearchParams() {
    SearchTemplateStore.ensureLoaded();
    videoDurationType = .all;
    videoZoneType = .all;
    final now = DateTime.now();
    pubBeginDate = DateTime(now.year, now.month, 1);
    pubEndDate = DateTime(now.year, now.month, now.day);
    pubTimeType = VideoPubTimeType.all;

    SearchResultController? resultCtr;
    try {
      resultCtr = Get.find<SearchResultController>(tag: tag);
    } catch (_) {}

    final SearchVideoTemplate? initialTemplate =
        resultCtr?.hasTemplateSelection == true
        ? SearchTemplateStore.findById(resultCtr!.initialTemplateId)
        : SearchTemplateStore.defaultTemplate;

    if (initialTemplate != null) {
      _applyTemplateState(initialTemplate);
    }

    final inlineQuery = resultCtr?.inlineQuery;
    if (inlineQuery != null &&
        inlineQuery.hasTimeFilter &&
        inlineQuery.beginDate != null &&
        inlineQuery.endDate != null) {
      pubTimeType = null;
      pubBeginDate = inlineQuery.beginDate!;
      pubEndDate = inlineQuery.endDate!;
      customPubBeginDate = inlineQuery.customBegin;
      customPubEndDate = inlineQuery.customEnd;
      pubBegin = inlineQuery.pubBegin;
      pubEnd = inlineQuery.pubEnd;
      activeTemplateId.value = null;
    }

    updateHasActiveFilter();
  }

  @override
  List<SearchVideoItemModel>? getDataList(SearchVideoData response) {
    return response.list;
  }

  final Rx<ArchiveFilterType> selectedType = ArchiveFilterType.totalrank.obs;
  final RxnString activeTemplateId = RxnString();
  final RxBool hasActiveFilter = false.obs;
  VideoPubTimeType? pubTimeType = VideoPubTimeType.all;
  late DateTime pubBeginDate;
  late DateTime pubEndDate;
  bool customPubBeginDate = false;
  bool customPubEndDate = false;

  void updateHasActiveFilter() {
    hasActiveFilter.value =
        pubBegin != null ||
        pubEnd != null ||
        videoDurationType != .all ||
        videoZoneType != .all ||
        activeTemplateId.value != null;
  }

  void _applyTemplateState(SearchVideoTemplate template) {
    order = template.order == ArchiveFilterType.totalrank
        ? ''
        : template.order.name;
    selectedType.value = template.order;
    videoDurationType = template.duration;
    videoZoneType = template.zone;

    final resolved = template.resolveTime();
    pubTimeType = resolved.pubTimeType;
    pubBeginDate = resolved.beginDate;
    pubEndDate = resolved.endDate;
    customPubBeginDate = resolved.customBegin;
    customPubEndDate = resolved.customEnd;
    pubBegin = resolved.pubBegin;
    pubEnd = resolved.pubEnd;

    activeTemplateId.value = template.id;
    updateHasActiveFilter();
  }

  void _resetAllFilters() {
    order = '';
    selectedType.value = ArchiveFilterType.totalrank;
    videoDurationType = .all;
    videoZoneType = .all;
    final now = DateTime.now();
    pubTimeType = VideoPubTimeType.all;
    pubBeginDate = DateTime(now.year, now.month, 1);
    pubEndDate = DateTime(now.year, now.month, now.day);
    customPubBeginDate = false;
    customPubEndDate = false;
    pubBegin = null;
    pubEnd = null;
    activeTemplateId.value = null;
    updateHasActiveFilter();
  }

  void _applyBeforeYear(int year) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final clampedYear = year.clamp(kBiliFirstDate.year, today.year);
    final yearEnd = DateTime(clampedYear, 12, 31);
    final end = yearEnd.isAfter(today) ? today : yearEnd;

    pubTimeType = null;
    customPubBeginDate = false;
    customPubEndDate = true;
    pubBeginDate = kBiliFirstDate;
    pubEndDate = end;
    pubBegin =
        DateTime(
          pubBeginDate.year,
          pubBeginDate.month,
          pubBeginDate.day,
          0,
          0,
          0,
        ).millisecondsSinceEpoch ~/
        1000;
    pubEnd =
        DateTime(
          pubEndDate.year,
          pubEndDate.month,
          pubEndDate.day,
          23,
          59,
          59,
        ).millisecondsSinceEpoch ~/
        1000;
    activeTemplateId.value = null;
    updateHasActiveFilter();
  }

  SearchVideoTemplate _buildTemplateFromCurrent({
    required String id,
    required String name,
  }) {
    final SearchTemplateTimeMode mode;
    VideoPubTimeType? tplPubTime;
    int? tplBeforeYear;
    DateTime? tplBegin;
    DateTime? tplEnd;

    if (pubTimeType == VideoPubTimeType.all) {
      mode = SearchTemplateTimeMode.all;
      tplPubTime = VideoPubTimeType.all;
    } else if (pubTimeType != null) {
      mode = SearchTemplateTimeMode.preset;
      tplPubTime = pubTimeType;
    } else if (!customPubBeginDate &&
        customPubEndDate &&
        pubEndDate.month == 12 &&
        pubEndDate.day == 31) {
      mode = SearchTemplateTimeMode.beforeYear;
      tplBeforeYear = pubEndDate.year;
    } else {
      mode = SearchTemplateTimeMode.customRange;
      tplBegin = customPubBeginDate ? pubBeginDate : null;
      tplEnd = customPubEndDate ? pubEndDate : null;
    }

    return SearchVideoTemplate(
      id: id,
      name: name,
      order: selectedType.value,
      timeMode: mode,
      pubTimeType: tplPubTime,
      beforeYear: tplBeforeYear,
      customBeginDate: tplBegin,
      customEndDate: tplEnd,
      duration: videoDurationType ?? VideoDurationType.all,
      zone: videoZoneType ?? VideoZoneType.all,
    );
  }

  Future<void> _showSaveTemplateDialog(BuildContext context) async {
    final draft = _buildTemplateFromCurrent(id: '', name: '');
    final initialName = draft.summary == '不限' ? '' : draft.summary;
    final res = await showDialog<({String name, bool setAsDefault})>(
      context: context,
      builder: (_) => _TemplateNameDialog(
        title: '存为搜索模板',
        initialName: initialName,
        summary: draft.summary,
        showDefaultToggle: true,
      ),
    );
    if (res == null) return;
    final id = 'tpl_${DateTime.now().microsecondsSinceEpoch}';
    final tpl = _buildTemplateFromCurrent(id: id, name: res.name);
    SearchTemplateStore.saveTemplate(tpl, setAsDefault: res.setAsDefault);
    activeTemplateId.value = tpl.id;
    updateHasActiveFilter();
    SmartDialog.showToast(
      res.setAsDefault ? '已保存并设为默认：${tpl.name}' : '已保存模板：${tpl.name}',
    );
  }

  Future<void> _showTemplateActionsDialog(
    BuildContext context,
    SearchVideoTemplate tpl,
  ) async {
    final isDefault = SearchTemplateStore.defaultTemplateId.value == tpl.id;
    final action = await showDialog<String>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: Text(tpl.name),
        clipBehavior: Clip.hardEdge,
        contentPadding: const EdgeInsets.only(bottom: 12),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
            child: Text(
              tpl.summary,
              style: TextStyle(
                fontSize: 12,
                color: Theme.of(dialogContext).colorScheme.outline,
              ),
            ),
          ),
          ListTile(
            dense: true,
            leading: Icon(
              isDefault ? Icons.star_outline : Icons.star,
              size: 20,
            ),
            title: Text(isDefault ? '取消默认' : '设为默认'),
            onTap: () => Navigator.of(dialogContext).pop('toggle_default'),
          ),
          ListTile(
            dense: true,
            leading: const Icon(Icons.save_as_outlined, size: 20),
            title: const Text('用当前筛选覆盖更新'),
            onTap: () => Navigator.of(dialogContext).pop('overwrite'),
          ),
          ListTile(
            dense: true,
            leading: const Icon(Icons.edit_outlined, size: 20),
            title: const Text('重命名'),
            onTap: () => Navigator.of(dialogContext).pop('rename'),
          ),
          ListTile(
            dense: true,
            leading: Icon(
              Icons.delete_outline,
              size: 20,
              color: Theme.of(dialogContext).colorScheme.error,
            ),
            title: Text(
              '删除模板',
              style: TextStyle(color: Theme.of(dialogContext).colorScheme.error),
            ),
            onTap: () => Navigator.of(dialogContext).pop('delete'),
          ),
        ],
      ),
    );
    if (action == null || !context.mounted) return;

    switch (action) {
      case 'toggle_default':
        SearchTemplateStore.setDefault(isDefault ? null : tpl.id);
        SmartDialog.showToast(isDefault ? '已取消默认模板' : '已设为默认：${tpl.name}');
      case 'overwrite':
        final updated = _buildTemplateFromCurrent(id: tpl.id, name: tpl.name);
        SearchTemplateStore.saveTemplate(updated);
        activeTemplateId.value = tpl.id;
        updateHasActiveFilter();
        SmartDialog.showToast('已更新模板：${tpl.name}');
      case 'rename':
        final renamed = await showDialog<({String name, bool setAsDefault})>(
          context: context,
          builder: (_) => _TemplateNameDialog(
            title: '重命名模板',
            initialName: tpl.name,
            summary: tpl.summary,
            showDefaultToggle: false,
          ),
        );
        if (renamed != null) {
          SearchTemplateStore.saveTemplate(tpl.copyWith(name: renamed.name));
          SmartDialog.showToast('已重命名为：${renamed.name}');
        }
      case 'delete':
        final confirmed = await showConfirmDialog(
          context: context,
          title: Text('删除模板「${tpl.name}」？'),
        );
        if (confirmed) {
          SearchTemplateStore.deleteTemplate(tpl.id);
          if (activeTemplateId.value == tpl.id) {
            activeTemplateId.value = null;
            updateHasActiveFilter();
          }
          SmartDialog.showToast('已删除模板：${tpl.name}');
        }
    }
  }

  Future<int?> _showYearPickerDialog(BuildContext context) {
    final maxYear = DateTime.now().year;
    final years = [
      for (var y = maxYear; y >= kBiliFirstDate.year; y--) y,
    ];
    final currentYear =
        pubTimeType == null &&
            !customPubBeginDate &&
            customPubEndDate &&
            pubEndDate.month == 12 &&
            pubEndDate.day == 31
        ? pubEndDate.year
        : null;

    return showDialog<int>(
      context: context,
      builder: (dialogContext) {
        final scheme = Theme.of(dialogContext).colorScheme;
        return AlertDialog(
          title: const Text('选择截止年份'),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 320, maxWidth: 320),
            child: SingleChildScrollView(
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final y in years)
                    SearchText(
                      text: '$y前',
                      onTap: (_) => Navigator.of(dialogContext).pop(y),
                      bgColor: currentYear == y
                          ? scheme.secondaryContainer
                          : null,
                      textColor: currentYear == y
                          ? scheme.onSecondaryContainer
                          : null,
                    ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(
                '取消',
                style: TextStyle(color: scheme.outline),
              ),
            ),
          ],
        );
      },
    );
  }

  void onShowFilterDialog(BuildContext context) {
    SearchTemplateStore.ensureLoaded();
    showModalBottomSheet(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      constraints: const BoxConstraints(),
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          final theme = Theme.of(context);
          final nowYear = DateTime.now().year;
          final quickYears = [
            for (final y in const [2020, 2018, 2015])
              if (y <= nowYear) y,
          ];
          final isCustomBeforeYear =
              pubTimeType == null &&
              !customPubBeginDate &&
              customPubEndDate &&
              pubEndDate.month == 12 &&
              pubEndDate.day == 31 &&
              !quickYears.contains(pubEndDate.year);

          Widget dateWidget([bool isFirst = true]) {
            final enable =
                pubTimeType == null &&
                (isFirst ? customPubBeginDate : customPubEndDate);
            return SearchText(
              text: DateFormatUtils.longFormat.format(
                isFirst ? pubBeginDate : pubEndDate,
              ),
              textAlign: TextAlign.center,
              onTap: (text) {
                showDatePicker(
                  context: context,
                  initialDate: isFirst ? pubBeginDate : pubEndDate,
                  firstDate: kBiliFirstDate,
                  lastDate: isFirst ? pubEndDate : DateTime.now(),
                ).then((selectedDate) {
                  if (selectedDate != null) {
                    if (isFirst) {
                      customPubBeginDate = true;
                      pubBeginDate = selectedDate;
                    } else {
                      customPubEndDate = true;
                      pubEndDate = selectedDate;
                      if (!customPubBeginDate ||
                          pubEndDate.isBefore(pubBeginDate)) {
                        customPubBeginDate = false;
                        pubBeginDate = kBiliFirstDate;
                      }
                    }
                    pubTimeType = null;
                    activeTemplateId.value = null;
                    SmartDialog.dismiss();
                    pubBegin =
                        DateTime(
                          pubBeginDate.year,
                          pubBeginDate.month,
                          pubBeginDate.day,
                          0,
                          0,
                          0,
                        ).millisecondsSinceEpoch ~/
                        1000;
                    pubEnd =
                        DateTime(
                          pubEndDate.year,
                          pubEndDate.month,
                          pubEndDate.day,
                          23,
                          59,
                          59,
                        ).millisecondsSinceEpoch ~/
                        1000;
                    updateHasActiveFilter();
                    if (context.mounted) {
                      setState(() {});
                    }
                    onSortSearch(getBack: false);
                  }
                });
              },
              bgColor: enable
                  ? theme.colorScheme.secondaryContainer
                  : theme.colorScheme.outline.withValues(alpha: 0.1),
              textColor: enable
                  ? theme.colorScheme.onSecondaryContainer
                  : theme.colorScheme.outline.withValues(alpha: 0.8),
            );
          }

          final child = SingleChildScrollView(
            child: ViewSafeArea.bottom(
              minTop: 20,
              minLeft: 16,
              minRight: 16,
              minBottom: 100,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Text('搜索模板', style: TextStyle(fontSize: 16)),
                      const Spacer(),
                      TextButton.icon(
                        style: const ButtonStyle(
                          visualDensity: .compact,
                          tapTargetSize: .shrinkWrap,
                          padding: WidgetStatePropertyAll(
                            EdgeInsets.symmetric(horizontal: 10),
                          ),
                        ),
                        onPressed: () => _showSaveTemplateDialog(context),
                        icon: const Icon(Icons.bookmark_add_outlined, size: 16),
                        label: const Text('存为模板'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Obx(() {
                    final defaultId =
                        SearchTemplateStore.defaultTemplateId.value;
                    final activeId = activeTemplateId.value;
                    final isAllActive = !hasActiveFilter.value &&
                        selectedType.value == ArchiveFilterType.totalrank;
                    return Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        SearchText(
                          text: defaultId == null ? '★ 不限' : '不限',
                          onTap: (_) {
                            _resetAllFilters();
                            onSortSearch(label: '不限');
                          },
                          onLongPress: (_) {
                            SearchTemplateStore.setDefault(null);
                            SmartDialog.showToast('已设为默认：不限');
                          },
                          bgColor: isAllActive
                              ? theme.colorScheme.secondaryContainer
                              : null,
                          textColor: isAllActive
                              ? theme.colorScheme.onSecondaryContainer
                              : null,
                        ),
                        for (final tpl in SearchTemplateStore.templates)
                          SearchText(
                            text: defaultId == tpl.id
                                ? '★ ${tpl.name}'
                                : tpl.name,
                            onTap: (_) {
                              _applyTemplateState(tpl);
                              onSortSearch(label: tpl.name);
                            },
                            onLongPress: (_) =>
                                _showTemplateActionsDialog(context, tpl),
                            bgColor: activeId == tpl.id
                                ? theme.colorScheme.secondaryContainer
                                : null,
                            textColor: activeId == tpl.id
                                ? theme.colorScheme.onSecondaryContainer
                                : null,
                          ),
                      ],
                    );
                  }),
                  const SizedBox(height: 6),
                  Text(
                    '点选应用，长按设为默认、覆盖更新、重命名或删除',
                    style: TextStyle(
                      fontSize: 12,
                      color: theme.colorScheme.outline,
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text('发布时间', style: TextStyle(fontSize: 16)),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: VideoPubTimeType.values.map(
                      (e) {
                        final isCurr = e == pubTimeType;
                        return SearchText(
                          text: e.label,
                          onTap: (text) {
                            pubTimeType = e;
                            activeTemplateId.value = null;
                            DateTime now = DateTime.now();
                            if (e == VideoPubTimeType.all) {
                              pubBegin = null;
                              pubEnd = null;
                            } else {
                              pubBegin =
                                  DateTime(
                                    now.year,
                                    now.month,
                                    now.day -
                                        (e == VideoPubTimeType.day
                                            ? 0
                                            : e == VideoPubTimeType.week
                                            ? 6
                                            : 179),
                                    0,
                                    0,
                                    0,
                                  ).millisecondsSinceEpoch ~/
                                  1000;
                              pubEnd =
                                  DateTime(
                                    now.year,
                                    now.month,
                                    now.day,
                                    23,
                                    59,
                                    59,
                                  ).millisecondsSinceEpoch ~/
                                  1000;
                            }
                            updateHasActiveFilter();
                            onSortSearch();
                          },
                          bgColor: isCurr
                              ? theme.colorScheme.secondaryContainer
                              : null,
                          textColor: isCurr
                              ? theme.colorScheme.onSecondaryContainer
                              : null,
                        );
                      },
                    ).toList(),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final y in quickYears)
                        SearchText(
                          text: '$y前',
                          onTap: (_) {
                            _applyBeforeYear(y);
                            setState(() {});
                            onSortSearch(getBack: false, label: '$y年及之前');
                          },
                          bgColor:
                              pubTimeType == null &&
                                  !customPubBeginDate &&
                                  customPubEndDate &&
                                  pubEndDate.year == y &&
                                  pubEndDate.month == 12 &&
                                  pubEndDate.day == 31
                              ? theme.colorScheme.secondaryContainer
                              : null,
                          textColor:
                              pubTimeType == null &&
                                  !customPubBeginDate &&
                                  customPubEndDate &&
                                  pubEndDate.year == y &&
                                  pubEndDate.month == 12 &&
                                  pubEndDate.day == 31
                              ? theme.colorScheme.onSecondaryContainer
                              : null,
                        ),
                      SearchText(
                        text: isCustomBeforeYear
                            ? '${pubEndDate.year}前'
                            : '选年份',
                        onTap: (_) async {
                          final picked = await _showYearPickerDialog(context);
                          if (picked != null && context.mounted) {
                            _applyBeforeYear(picked);
                            setState(() {});
                            onSortSearch(getBack: false, label: '$picked年及之前');
                          }
                        },
                        bgColor: isCustomBeforeYear
                            ? theme.colorScheme.secondaryContainer
                            : null,
                        textColor: isCustomBeforeYear
                            ? theme.colorScheme.onSecondaryContainer
                            : null,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    spacing: 8,
                    children: [
                      Expanded(child: dateWidget()),
                      const Text('至', style: TextStyle(fontSize: 13)),
                      Expanded(child: dateWidget(false)),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const Text('内容时长', style: TextStyle(fontSize: 16)),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: VideoDurationType.values.map(
                      (e) {
                        final isCurr = e == videoDurationType;
                        return SearchText(
                          text: e.label,
                          onTap: (_) {
                            videoDurationType = e;
                            activeTemplateId.value = null;
                            updateHasActiveFilter();
                            onSortSearch(label: e.label);
                          },
                          bgColor: isCurr
                              ? theme.colorScheme.secondaryContainer
                              : null,
                          textColor: isCurr
                              ? theme.colorScheme.onSecondaryContainer
                              : null,
                        );
                      },
                    ).toList(),
                  ),
                  const SizedBox(height: 20),
                  const Text('内容分区', style: TextStyle(fontSize: 16)),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: VideoZoneType.values.map(
                      (e) {
                        final isCurr = e == videoZoneType;
                        return SearchText(
                          text: e.label,
                          onTap: (_) {
                            videoZoneType = e;
                            activeTemplateId.value = null;
                            updateHasActiveFilter();
                            onSortSearch(label: e.label);
                          },
                          bgColor: isCurr
                              ? theme.colorScheme.secondaryContainer
                              : null,
                          textColor: isCurr
                              ? theme.colorScheme.onSecondaryContainer
                              : null,
                        );
                      },
                    ).toList(),
                  ),
                ],
              ),
            ),
          );
          return ModalBottomSheetLayout.width(child: child);
        },
      ),
    );
  }
}

class _TemplateNameDialog extends StatefulWidget {
  const _TemplateNameDialog({
    required this.title,
    required this.initialName,
    required this.summary,
    required this.showDefaultToggle,
  });

  final String title;
  final String initialName;
  final String summary;
  final bool showDefaultToggle;

  @override
  State<_TemplateNameDialog> createState() => _TemplateNameDialogState();
}

class _TemplateNameDialogState extends State<_TemplateNameDialog> {
  late final TextEditingController _nameCtr;
  bool _setAsDefault = false;

  @override
  void initState() {
    super.initState();
    _nameCtr = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _nameCtr.dispose();
    super.dispose();
  }

  void _confirm() {
    final name = _nameCtr.text.trim();
    if (name.isEmpty) {
      SmartDialog.showToast('请输入模板名称');
      return;
    }
    Navigator.of(context).pop((name: name, setAsDefault: _setAsDefault));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AlertDialog(
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '包含条件：${widget.summary}',
            style: TextStyle(fontSize: 12, color: scheme.outline),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _nameCtr,
            autofocus: true,
            maxLength: 24,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _confirm(),
            decoration: const InputDecoration(
              labelText: '模板名称',
              hintText: '如：2018前高播放',
              border: OutlineInputBorder(),
            ),
          ),
          if (widget.showDefaultToggle)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              value: _setAsDefault,
              title: const Text('设为默认搜索模板'),
              onChanged: (v) => setState(() => _setAsDefault = v ?? false),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text('取消', style: TextStyle(color: scheme.outline)),
        ),
        TextButton(
          onPressed: _confirm,
          child: const Text('保存'),
        ),
      ],
    );
  }
}

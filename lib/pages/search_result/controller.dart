import 'package:PiliPlus/models/common/search/search_type.dart';
import 'package:PiliPlus/models/common/search/search_video_template.dart';
import 'package:get/get.dart';

class SearchResultController extends GetxController {
  String keyword = Get.parameters['keyword'] ?? '';
  final String rawKeyword =
      Get.parameters['rawKeyword'] ?? Get.parameters['keyword'] ?? '';
  final bool hasTemplateSelection =
      Get.arguments is Map && Get.arguments['hasTemplateSelection'] == true;
  final String? initialTemplateId = Get.arguments is Map
      ? Get.arguments['templateId'] as String?
      : null;
  final InlineSearchQuery? inlineQuery = Get.arguments is Map
      ? Get.arguments['inlineQuery'] as InlineSearchQuery?
      : null;

  RxList<int> count = List.filled(SearchType.actives.length, -1).obs;

  RxInt toTopIndex = (-1).obs;

  @override
  void onClose() {
    toTopIndex.close();
    super.onClose();
  }
}

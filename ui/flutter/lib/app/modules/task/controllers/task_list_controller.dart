import 'dart:async';

import 'package:get/get.dart';

import '../../../../api/api.dart';
import '../../../../api/model/task.dart';
import '../../../../database/database.dart';

abstract class TaskListController extends GetxController {
  List<Status> statuses;
  int Function(Task a, Task b) compare;

  TaskListController(this.statuses, this.compare);

  final tasks = <Task>[].obs;
  final selectedTaskIds = <String>[].obs;
  final isRunning = false.obs;

  bool get isDownloadingList;

  Worker? _selectedIdsWorker;
  late final Timer _timer;

  @override
  void onInit() async {
    super.onInit();

    await _loadSelectedIds();
    _setupSelectedIdsWorker();

    start();
    _timer = Timer.periodic(const Duration(milliseconds: 1000), (timer) async {
      if (isRunning.value) {
        await getTasksState();
        _filterInvalidSelectedIds();
      }
    });
  }

  @override
  void onClose() {
    _selectedIdsWorker?.dispose();
    super.onClose();
    _timer.cancel();
  }

  Future<void> _loadSelectedIds() async {
    List<String>? savedIds;
    if (isDownloadingList) {
      savedIds = Database.instance.getSelectedDownloadingTaskIds();
    } else {
      savedIds = Database.instance.getSelectedDownloadedTaskIds();
    }
    if (savedIds != null && savedIds.isNotEmpty) {
      selectedTaskIds.value = savedIds;
    }
  }

  void _setupSelectedIdsWorker() {
    _selectedIdsWorker = ever(selectedTaskIds, (_) {
      _saveSelectedIds();
    });
  }

  void _saveSelectedIds() {
    if (isDownloadingList) {
      Database.instance.saveSelectedDownloadingTaskIds(selectedTaskIds.toList());
    } else {
      Database.instance.saveSelectedDownloadedTaskIds(selectedTaskIds.toList());
    }
  }

  void _filterInvalidSelectedIds() {
    final validIds = <String>[];
    final taskIds = tasks.map((t) => t.id).toSet();
    for (final id in selectedTaskIds) {
      if (taskIds.contains(id)) {
        validIds.add(id);
      }
    }
    if (validIds.length != selectedTaskIds.length) {
      selectedTaskIds.value = validIds;
    }
  }

  void clearSelected() {
    selectedTaskIds.clear();
  }

  void start() async {
    await getTasksState();
    _filterInvalidSelectedIds();
    isRunning.value = true;
  }

  void stop() {
    isRunning.value = false;
  }

  Future<void> getTasksState() async {
    final tasks = await getTasks(statuses);
    tasks.sort(compare);
    this.tasks.value = tasks;
  }

  Future<void> refresh() async {
    await getTasksState();
    _filterInvalidSelectedIds();
  }
}

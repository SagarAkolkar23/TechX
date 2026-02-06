import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../dashboard/task_controller.dart';
import '../dashboard/task_model.dart';

final taskControllerProvider =
    AsyncNotifierProvider<TaskController, List<TaskModel>>(TaskController.new);


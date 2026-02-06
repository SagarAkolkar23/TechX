import 'package:flutter_test/flutter_test.dart';
import 'package:mini_taskhub/dashboard/task_model.dart';

void main() {
  test('TaskModel JSON serialization roundtrip', () {
    final task = TaskModel(
      id: '00000000-0000-0000-0000-000000000001',
      userId: '00000000-0000-0000-0000-000000000002',
      title: 'Write tests',
      isCompleted: true,
      createdAt: DateTime.utc(2026, 2, 4, 12, 30),
    );

    final json = task.toJson();
    final decoded = TaskModel.fromJson(json);

    expect(decoded.id, task.id);
    expect(decoded.userId, task.userId);
    expect(decoded.title, task.title);
    expect(decoded.isCompleted, task.isCompleted);
    expect(decoded.createdAt.toUtc(), task.createdAt.toUtc());
  });
}


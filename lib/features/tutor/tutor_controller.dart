import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final tutorControllerProvider = AsyncNotifierProvider<TutorController, String>(() {
  return TutorController();
});

class TutorController extends AsyncNotifier<String> {
  @override
  FutureOr<String> build() async {
    return 'Select a topic';
  }
}

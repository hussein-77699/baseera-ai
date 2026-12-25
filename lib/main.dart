import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';

/// نقطة دخول «بصيرة AI».
/// ProviderScope هو جذر إدارة الحالة بـ Riverpod في التطبيق كله.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: BaseeraApp()));
}

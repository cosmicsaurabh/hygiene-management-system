import 'package:flutter/foundation.dart';
import '../utils/constants.dart';

class RoleNotifier extends ValueNotifier<UserRole> {
  RoleNotifier() : super(UserRole.supervisor);
}

class JanitorIdNotifier extends ValueNotifier<String> {
  JanitorIdNotifier() : super('j1');
}

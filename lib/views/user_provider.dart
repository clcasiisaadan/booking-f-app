import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sarifle/model/user_model.dart';

// Providers-ka oo hadda meel kasta laga heli karo
final userAddressProvider = StateProvider<String>((ref) => "");
final userNameProvider = StateProvider<String>((ref) => "");
final userPhoneProvider = StateProvider<String>((ref) => "");

import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app.dart';
import 'core/database/database_helper.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Indonesian date formatting.
  await initializeDateFormatting('id_ID', null);

  // Initialize SQLite database.
  await DatabaseHelper.instance.database;

  runApp(const SembakoMartApp());
}
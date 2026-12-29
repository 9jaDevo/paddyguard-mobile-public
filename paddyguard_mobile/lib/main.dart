import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'core/season_controller.dart';
import 'core/app_settings.dart';
import 'core/shell_controller.dart';
import 'data/disease_repository.dart';
import 'data/help_center_repository.dart';
import 'data/history_repository.dart';
import 'data/season_repository.dart';
import 'data/treatment_repository.dart';
import 'services/ble_soil_service.dart';
import 'services/classifier_service.dart';
import 'services/location_service.dart';
import 'services/reminder_service.dart';
import 'services/speech_service.dart';
import 'services/weather_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // The bundled fonts' licence (SIL OFL) appears in Settings > licences.
  LicenseRegistry.addLicense(() async* {
    for (final f in const ['Yaldevi', 'Catamaran']) {
      yield LicenseEntryWithLineBreaks(
          [f], await rootBundle.loadString('assets/fonts/OFL-$f.txt'));
    }
  });

  final settings = AppSettings();
  await settings.load();

  final diseases = DiseaseRepository();
  // One reminder service for season and treatment reminders.
  final reminders = ReminderService();
  final season = SeasonController(SeasonRepository(), diseases, reminders);
  final treatments = TreatmentRepository(diseases, reminders);
  // Not awaited: the calendar loads while the splash screen shows.
  season.load();
  treatments.refreshReminders();
  final location = LocationService();
  final weather = WeatherService(location)..load();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: settings),
        ChangeNotifierProvider(create: (_) => ShellController()),
        ChangeNotifierProvider(create: (_) => HistoryRepository()),
        Provider.value(value: diseases),
        ChangeNotifierProvider.value(value: season),
        ChangeNotifierProvider.value(value: treatments),
        // Started at launch so the first "Listen" tap is quick.
        ChangeNotifierProvider(
          create: (_) => SpeechService()..warmUp(),
          lazy: false,
        ),
        Provider(create: (_) => HelpCenterRepository()),
        Provider.value(value: location),
        ChangeNotifierProvider.value(value: weather),
        Provider(
          create: (_) => ClassifierService(),
          dispose: (_, s) => s.dispose(),
        ),
        ChangeNotifierProvider(create: (_) => BleSoilService()),
      ],
      child: const PaddyGuardApp(),
    ),
  );
}

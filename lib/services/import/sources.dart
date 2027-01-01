import 'package:mona/services/import/exporter_files.dart';
import 'package:mona/services/import/measurements_csv.dart';
import 'package:mona/services/import/mona_backup.dart';
import 'package:mona/services/import/peptide_tracker.dart';
import 'package:mona/services/import/source.dart';

const sources = <Source>[
  MonaBackup(),
  PeptideTracker(),
  ExporterFiles(),
  MeasurementsCsv(),
];

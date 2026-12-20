import 'package:logger/logger.dart';

/// Shared application logger adhering to project logging standards.
final Logger appLogger = Logger(
  printer: SimplePrinter(colors: false, printTime: true),
);

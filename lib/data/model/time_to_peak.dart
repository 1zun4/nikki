import 'package:dart_mappable/dart_mappable.dart';
import 'package:mona/data/model/half_life.dart';

part 'time_to_peak.mapper.dart';

/// @agent claude-opus-5-6
@MappableClass(generateMethods: GenerateMethods.decode)
class TimeToPeak with TimeToPeakMappable, Timespan {
  @override
  final num from;
  @override
  final num to;
  @override
  final TimeUnit unit;

  TimeToPeak({required this.from, num? to, this.unit = TimeUnit.hours})
      : to = to ?? from {
    if (!Timespan.isUsable(from) || !this.to.isFinite || this.to < from) {
      throw ArgumentError('no time to the peak: $from to ${this.to}');
    }
  }

  @override
  String get mentioned => _peak;

  @override
  bool get followsTheDose => true;
}

const _peak = r'(?:\bt\s*max\b'
    r'|(?:time\s+to\s+)?(?:reach\s+)?(?:peak|maximum|maximal)'
    r'(?:\s+(?:plasma|serum|blood|mean|observed|average|drug))*'
    r'\s*(?:concentrations?|levels?)'
    r'|time\s+to\s+peak)';

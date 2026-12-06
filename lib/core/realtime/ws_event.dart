import 'package:equatable/equatable.dart';

class WsEvent extends Equatable {
  const WsEvent({
    required this.type,
    required this.data,
    this.ts,
  });

  final String type;
  final Map<String, dynamic> data;
  final DateTime? ts;

  factory WsEvent.fromJson(Map<String, dynamic> json) {
    final rawData = json['data'];
    final rawTs = json['ts'] as String?;
    return WsEvent(
      type: (json['type'] as String?) ?? '',
      data: rawData is Map<String, dynamic>
          ? rawData
          : const <String, dynamic>{},
      ts: rawTs != null ? DateTime.tryParse(rawTs)?.toUtc() : null,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'type': type,
      'data': data,
      if (ts != null) 'ts': ts!.toUtc().toIso8601String(),
    };
  }

  @override
  List<Object?> get props => [type, data, ts];
}

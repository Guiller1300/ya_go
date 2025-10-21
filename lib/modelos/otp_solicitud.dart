class OtpSolicitud {
  final String telefono;

  OtpSolicitud({required this.telefono});

  Map<String, dynamic> toJson() => {'telefono': telefono};
}
/*import 'dart:convert';*/
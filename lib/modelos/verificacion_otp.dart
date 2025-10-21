class VerificacionOtpDto {
  final String telefono;
  final String codigo;

  VerificacionOtpDto({required this.telefono, required this.codigo});

  Map<String, dynamic> toJson() => {'telefono': telefono, 'codigo': codigo};
}

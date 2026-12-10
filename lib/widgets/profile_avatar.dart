import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:sapa/api.dart';

class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({
    super.key,
    required this.foto,
    required this.size,
    this.preview,
    this.showDefaultPhoto = true,
  });

  final String? foto;
  final double size;
  final Uint8List? preview;
  final bool showDefaultPhoto;

  @override
  Widget build(BuildContext context) {
    final namaFoto = (foto ?? '').trim().replaceAll('\\', '/').split('/').last;
    final hasPreview = preview != null;
    final fileFoto = namaFoto.isNotEmpty ? namaFoto : 'fahri.png';
    final hasFoto = showDefaultPhoto || fileFoto != 'fahri.png';

    return CircleAvatar(
      radius: size / 2,
      backgroundColor: const Color(0xFFE0E0E0),
      backgroundImage: hasPreview ? MemoryImage(preview!) : null,
      child: hasPreview
          ? null
          : hasFoto
          ? ClipOval(child: _image(fileFoto))
          : _personIcon,
    );
  }

  Widget get _personIcon =>
      Icon(Icons.person, size: size * 0.56, color: const Color(0xFF757575));

  Widget _image(String fileName) {
    return Image.network(
      Api.urlFotoProfil(fileName),
      width: size,
      height: size,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) {
        if (showDefaultPhoto && fileName != 'fahri.png') {
          return _image('fahri.png');
        }
        return _personIcon;
      },
    );
  }
}

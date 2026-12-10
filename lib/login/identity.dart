import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sapa/api.dart';
import 'package:sapa/bottom/bottom.dart';
import 'package:sapa/login/login.dart';
import 'package:sapa/services/sapa_api_service.dart';
import 'package:sapa/services/session_service.dart';
import 'package:sapa/theme/app_colors.dart';
import 'package:sapa/widgets/profile_avatar.dart';

class Identity extends StatefulWidget {
  const Identity({super.key, this.editMode = false});

  final bool editMode;

  @override
  State<Identity> createState() => _IdentityState();
}

class _IdentityState extends State<Identity> {
  final _formKey = GlobalKey<FormState>();
  final _namaController = TextEditingController();
  final _emailController = TextEditingController();
  final _noWaController = TextEditingController();
  final _fakultasController = TextEditingController();
  final _programStudiController = TextEditingController();
  final _nimController = TextEditingController();
  final _areaKosController = TextEditingController();
  String? _tahunMasuk;
  String _kampusValue = '';
  XFile? _fotoTerpilih;
  Uint8List? _fotoPreview;
  bool _sedangMenyimpan = false;

  @override
  void initState() {
    super.initState();
    final user = Api.userAktif ?? const <String, dynamic>{};
    _namaController.text = (user['nama'] ?? '').toString();
    _emailController.text = (user['email'] ?? '').toString();
    _noWaController.text = (user['no_wa'] ?? '').toString();
    _kampusValue = (user['kampus'] ?? '').toString();
    _fakultasController.text = (user['fakultas'] ?? '').toString();
    _programStudiController.text = (user['prodi'] ?? '').toString();
    _nimController.text = (user['nim'] ?? '').toString();
    _areaKosController.text = (user['area_kos'] ?? '').toString();
    final angkatan = (user['angkatan'] ?? '').toString();
    if (_tahunMasukOptions.contains(angkatan)) _tahunMasuk = angkatan;
  }

  static const _kampus = [
    'Universitas Indonesia (UI) - Depok',
    'Universitas Singaperbangsa Karawang (UNSIKA)',
    'Institut Teknologi Bandung (ITB)',
    'Universitas Gadjah Mada (UGM)',
    'Universitas Padjadjaran (UNPAD)',
    'Universitas Brawijaya (UB)',
  ];

  static const _tahunMasukOptions = [
    '2018',
    '2019',
    '2020',
    '2021',
    '2022',
    '2023',
    '2024',
    '2025',
    '2026',
  ];

  @override
  void dispose() {
    _namaController.dispose();
    _emailController.dispose();
    _noWaController.dispose();
    _fakultasController.dispose();
    _programStudiController.dispose();
    _nimController.dispose();
    _areaKosController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.latar,
      body: SafeArea(
        child: Container(
          width: double.infinity,
          decoration: const BoxDecoration(
            color: Color(0xFFF8FBF7),
            borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back, size: 24),
                        color: const Color(0xFF1D2522),
                        tooltip: 'Kembali',
                        onPressed: () => Navigator.of(context).maybePop(),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          widget.editMode
                              ? 'Edit Profil Mahasiswa'
                              : 'Lengkapi Identitas Mahasiswa',
                          style: TextStyle(
                            fontSize: 18,
                            height: 1.25,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF15221D),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(14, 16, 14, 20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x10000000),
                          blurRadius: 12,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Center(
                          child: Column(
                            children: [
                              Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  GestureDetector(
                                    onTap: _pilihFoto,
                                    child: ProfileAvatar(
                                      foto: Api.userAktif?['foto']?.toString(),
                                      preview: _fotoPreview,
                                      size: 78,
                                      showDefaultPhoto: false,
                                    ),
                                  ),
                                  Positioned(
                                    right: -2,
                                    bottom: -1,
                                    child: Container(
                                      width: 29,
                                      height: 29,
                                      decoration: const BoxDecoration(
                                        color: Color(0xFF08734F),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.camera_alt_outlined,
                                        color: Colors.white,
                                        size: 16,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                _fotoTerpilih == null
                                    ? 'Foto Profil Mahasiswa · ketuk untuk mengubah'
                                    : 'Foto baru siap diunggah',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                        _label('Nama Lengkap (Sesuai KTM)'),
                        const SizedBox(height: 6),
                        _textField(
                          controller: _namaController,
                          hint: 'cth: Andi Pratama',
                          icon: Icons.badge_outlined,
                          validator: (value) =>
                              _required(value, 'Nama lengkap'),
                        ),
                        const SizedBox(height: 12),
                        _label('Email Aktif'),
                        const SizedBox(height: 6),
                        _textField(
                          controller: _emailController,
                          hint: 'nama@kampus.ac.id',
                          icon: Icons.alternate_email,
                          keyboardType: TextInputType.emailAddress,
                          validator: (value) {
                            final email = value?.trim() ?? '';
                            if (email.isEmpty) return 'Email wajib diisi';
                            if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                                .hasMatch(email)) {
                              return 'Masukkan email yang valid';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        _label('Nomor WhatsApp Aktif'),
                        const SizedBox(height: 6),
                        _textField(
                          controller: _noWaController,
                          hint: '08xxxxxxxxxx',
                          icon: Icons.phone_android_outlined,
                          keyboardType: TextInputType.phone,
                          validator: (value) {
                            final digits = (value ?? '').replaceAll(
                              RegExp(r'\D'),
                              '',
                            );
                            if (digits.length < 9) {
                              return 'Masukkan nomor WhatsApp yang valid';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        _label('Perguruan Tinggi / Kampus'),
                        const SizedBox(height: 6),
                        _campusField(),
                        const SizedBox(height: 12),
                        _label('Fakultas'),
                        const SizedBox(height: 6),
                        _textField(
                          controller: _fakultasController,
                          hint: 'cth: Fakultas Ilmu Komputer',
                          icon: Icons.account_balance_outlined,
                          validator: (value) => _required(value, 'Fakultas'),
                        ),
                        const SizedBox(height: 12),
                        _label('Program Studi'),
                        const SizedBox(height: 6),
                        _textField(
                          controller: _programStudiController,
                          hint: 'cth: Teknik Komputer',
                          icon: Icons.menu_book_outlined,
                          validator: (value) =>
                              _required(value, 'Program studi'),
                        ),
                        const SizedBox(height: 12),
                        _label('Nomor Induk Mahasiswa (NIM)'),
                        const SizedBox(height: 6),
                        _textField(
                          controller: _nimController,
                          hint: 'Masukkan NIM',
                          icon: Icons.pin_outlined,
                          keyboardType: TextInputType.number,
                          validator: (value) => _required(value, 'NIM'),
                        ),
                        const SizedBox(height: 12),
                        _label('Tahun Masuk / Angkatan'),
                        const SizedBox(height: 6),
                        _dropdownField(
                          value: _tahunMasuk,
                          options: _tahunMasukOptions,
                          hint: 'Pilih tahun masuk',
                          icon: Icons.calendar_today_outlined,
                          validator: (value) => _required(value, 'Tahun masuk'),
                          onChanged: (value) =>
                              setState(() => _tahunMasuk = value),
                        ),
                        const SizedBox(height: 12),
                        _label('Area Kos Mahasiswa'),
                        const SizedBox(height: 6),
                        _textField(
                          controller: _areaKosController,
                          hint: 'Contoh: Perum Mahkota',
                          icon: Icons.location_on_outlined,
                          validator: (value) => _required(value, 'Area kos'),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Alamat ringkas dipakai sebagai perkiraan rute jarak bagi teman kos yang ingin mengambil barang.',
                          style: TextStyle(
                            fontSize: 10,
                            height: 1.4,
                            color: Color(0xFF617067),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF0F6F2),
                            borderRadius: BorderRadius.circular(13),
                          ),
                          child: const Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.verified_user_outlined,
                                color: Color(0xFF08734F),
                                size: 19,
                              ),
                              SizedBox(width: 9),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '100% Data Mahasiswa Terlindungi',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    SizedBox(height: 4),
                                    Text(
                                      'Alamat detail kosmu tidak akan pernah dibagikan ke publik sebelum kamu menyetujui jadwal serah terima barang secara mutual.',
                                      style: TextStyle(
                                        fontSize: 10,
                                        height: 1.4,
                                        color: Color(0xFF617067),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                        SizedBox(
                          width: double.infinity,
                          height: 46,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.hijau,
                              foregroundColor: Colors.white,
                              shape: const StadiumBorder(),
                            ),
                            onPressed: _sedangMenyimpan ? null : _submit,
                            child: _sedangMenyimpan
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        widget.editMode
                                            ? 'Simpan Perubahan'
                                            : 'Simpan & Lanjutkan ke SAPA',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      const Icon(Icons.arrow_forward, size: 18),
                                    ],
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _campusField() {
    return Autocomplete<String>(
      optionsBuilder: (textEditingValue) {
        final query = textEditingValue.text.trim().toLowerCase();
        if (query.isEmpty) return _kampus;
        return _kampus.where((campus) => campus.toLowerCase().contains(query));
      },
      fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) {
        if (controller.text.isEmpty && _kampusValue.isNotEmpty) {
          controller.text = _kampusValue;
        }
        return TextFormField(
          controller: controller,
          focusNode: focusNode,
          onChanged: (value) => _kampusValue = value,
          textInputAction: TextInputAction.next,
          onFieldSubmitted: (_) => onFieldSubmitted(),
          validator: (value) => _required(value, 'Perguruan tinggi / kampus'),
          style: const TextStyle(fontSize: 12),
          decoration: _inputDecoration(
            hint: 'Ketik atau pilih kampus',
            icon: Icons.school_outlined,
            suffix: const Icon(Icons.unfold_more, size: 19),
          ),
        );
      },
      onSelected: (value) => _kampusValue = value,
    );
  }

  Widget _textField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    required String? Function(String?) validator,
    TextInputType? keyboardType,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      textInputAction: TextInputAction.next,
      validator: validator,
      style: const TextStyle(fontSize: 12),
      decoration: _inputDecoration(hint: hint, icon: icon),
    );
  }

  Widget _dropdownField({
    required String? value,
    required List<String> options,
    required String hint,
    required IconData icon,
    required String? Function(String?) validator,
    required ValueChanged<String?> onChanged,
  }) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      isExpanded: true,
      icon: const Icon(Icons.keyboard_arrow_down, size: 20),
      validator: validator,
      onChanged: onChanged,
      style: const TextStyle(fontSize: 12, color: Color(0xFF26352D)),
      decoration: _inputDecoration(hint: hint, icon: icon),
      items: options
          .map(
            (option) => DropdownMenuItem<String>(
              value: option,
              child: Text(option, maxLines: 2, overflow: TextOverflow.ellipsis),
            ),
          )
          .toList(),
    );
  }

  InputDecoration _inputDecoration({
    required String hint,
    required IconData icon,
    Widget? suffix,
  }) {
    return InputDecoration(
      isDense: true,
      filled: true,
      fillColor: const Color(0xFFF0F5F1),
      hintText: hint,
      hintStyle: TextStyle(fontSize: 11, color: Colors.grey.shade600),
      prefixIcon: Icon(icon, size: 17, color: const Color(0xFF28644F)),
      suffixIcon: suffix,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF08734F), width: 1),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.redAccent, width: 1),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.redAccent, width: 1),
      ),
      errorStyle: const TextStyle(fontSize: 9),
    );
  }

  Widget _label(String label) {
    return Text.rich(
      TextSpan(
        text: '$label ',
        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
        children: const [
          TextSpan(
            text: '*',
            style: TextStyle(color: Colors.red),
          ),
        ],
      ),
    );
  }

  String? _required(String? value, String label) {
    if (value == null || value.trim().isEmpty) return '$label wajib diisi';
    return null;
  }

  Future<void> _pilihFoto() async {
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1400,
      );
      if (file == null || !mounted) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        _fotoTerpilih = file;
        _fotoPreview = bytes;
      });
    } catch (_) {
      if (mounted) {
        _showMessage('Foto tidak dapat dibuka. Coba pilih foto lain.');
      }
    }
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    String? token;
    try {
      token = await sessionService.readToken();
    } catch (_) {
      token = null;
    }
    if (token == null || token.isEmpty) {
      try {
        await sessionService.clearSession();
      } catch (_) {}
      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute<void>(builder: (_) => const Login()),
          (_) => false,
        );
      }
      return;
    }

    final fields = <String, String>{
      'nama': _namaController.text.trim(),
      'email': _emailController.text.trim(),
      'no_wa': _noWaController.text.trim(),
      'kampus': _kampusValue.trim(),
      'fakultas': _fakultasController.text.trim(),
      'prodi': _programStudiController.text.trim(),
      'nim': _nimController.text.trim(),
      'angkatan': _tahunMasuk ?? '',
      'area_kos': _areaKosController.text.trim(),
    };

    setState(() => _sedangMenyimpan = true);
    try {
      final user = await sapaApi.updateProfile(
        token,
        fields,
        foto: _fotoTerpilih,
      );
      Api.userAktif = user;
      if (!mounted) return;

      if (widget.editMode) {
        Navigator.of(context).pop(true);
      } else {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute<void>(builder: (_) => const Bottom()),
          (_) => false,
        );
      }
    } on ApiException catch (error) {
      if (error.statusCode == 401) {
        try {
          await sessionService.clearSession();
        } catch (_) {}
        if (mounted) {
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute<void>(builder: (_) => const Login()),
            (_) => false,
          );
        }
      } else if (mounted) {
        _showMessage(error.message);
      }
    } catch (_) {
      if (mounted) _showMessage('Profil gagal disimpan. Coba lagi.');
    } finally {
      if (mounted) setState(() => _sedangMenyimpan = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}

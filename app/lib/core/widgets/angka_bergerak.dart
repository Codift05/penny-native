import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Menampilkan angka yang meluncur mulus ketika nilainya berubah (mis. jatah
/// harian setelah berbelanja, total mingguan/bulanan, atau persentase Analitik).
///
/// Saat pertama kali dipasang nilai langsung tampil apa adanya (tidak menghitung
/// dari nol), dan otomatis mematikan animasi jika pengguna mengaktifkan
/// *Reduce Motion* (`disableAnimations`).
class AngkaBergerak extends StatefulWidget {
  final int nilai;
  final String Function(int) format;
  final TextStyle style;
  final Duration durasi;

  const AngkaBergerak({
    super.key,
    required this.nilai,
    required this.format,
    required this.style,
    this.durasi = const Duration(milliseconds: 360),
  });

  @override
  State<AngkaBergerak> createState() => _AngkaBergerakState();
}

class _AngkaBergerakState extends State<AngkaBergerak>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: widget.durasi,
    value: 1.0,
  );
  late final Animation<double> _kurva = CurvedAnimation(
    parent: _ctrl,
    curve: kEaseOut,
  );
  late int _awal = widget.nilai;
  late int _akhir = widget.nilai;

  int get _sekarang => (_awal + (_akhir - _awal) * _kurva.value).round();

  @override
  void didUpdateWidget(covariant AngkaBergerak oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.durasi != widget.durasi) {
      _ctrl.duration = widget.durasi;
    }
    if (oldWidget.nilai != widget.nilai) {
      final kurangiGerak =
          MediaQuery.maybeDisableAnimationsOf(context) ?? false;
      if (kurangiGerak) {
        _awal = widget.nilai;
        _akhir = widget.nilai;
        _ctrl.value = 1.0;
      } else {
        _awal = _sekarang;
        _akhir = widget.nilai;
        _ctrl.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _kurva,
      builder: (_, _) => Text(widget.format(_sekarang), style: widget.style),
    );
  }
}

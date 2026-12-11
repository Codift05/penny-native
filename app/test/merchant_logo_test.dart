import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:penny/core/util/merchant_logo.dart';

void main() {
  group('cariLogoMerchant', () {
    String? id(String m) => cariLogoMerchant(m)?.id;

    test('nama persis, beda huruf besar kecil', () {
      expect(id('Indomaret'), 'indomaret');
      expect(id('indomaret'), 'indomaret');
      expect(id('KOPI KENANGAN'), 'kopikenangan');
      expect(id("McDonald's"), 'mcdonalds');
    });

    test('nama cabang atau varian tetap cocok', () {
      expect(id('Indomaret Point Sudirman'), 'indomaret');
      expect(id('Fore Coffee'), 'fore');
      expect(id('Listrik PLN'), 'pln');
      expect(id('GoFood'), 'gojek');
      expect(id('ShopeePay'), 'shopee');
      expect(id('SPBU Pertamina 34.123'), 'pertamina');
      expect(id('McD'), 'mcdonalds');
    });

    test('merek baru: bank, operator, resto, langganan', () {
      expect(id('Janji Jiwa'), 'janjijiwa');
      expect(id('Transfer BCA'), 'bca');
      expect(id('Bank Mandiri'), 'mandiri');
      expect(id('BRImo'), 'bri');
      expect(id('Pulsa Telkomsel'), 'telkomsel');
      expect(id('IM3'), 'indosat');
      expect(id('tiket.com'), 'tiketcom');
      expect(id('Cinema XXI'), 'xxi');
      expect(id('ChatGPT Plus'), 'openai');
      expect(id('Apple Music'), 'applemusic', reason: 'bukan Apple');
      expect(id('Google Play'), 'googleplay', reason: 'bukan Google');
      expect(id('Bayar Kopi Kenangan'), 'kopikenangan');
      expect(id('Steam'), 'steam');
    });

    test('kata sehari-hari tidak dianggap merek', () {
      expect(id('Toko Mandiri'), isNull, reason: 'mandiri = kata umum');
      expect(id('Ayam Jago'), isNull, reason: 'bukan Bank Jago');
      expect(id('Steam Motor'), isNull, reason: 'cuci motor, bukan Steam');
      expect(id('Warung Matahari'), isNull);
      expect(id('Shella Bakery'), isNull, reason: 'bukan Shell');
      expect(id('Niken Salon'), isNull, reason: 'bukan Nike');
      expect(id('Toko Simpati'), isNull, reason: 'bukan Telkomsel');
      expect(id('Dana darurat'), isNull, reason: 'DANA belum dibundel');
    });

    test('tidak menebak dari kata yang hanya mirip', () {
      expect(id('before'), isNull, reason: '"before" bukan Fore');
      expect(id('Kopi'), isNull, reason: 'kopi umum bukan merchant');
      expect(id('Warteg Bahari'), isNull);
      expect(id(''), isNull);
      expect(id('   '), isNull);
    });
  });

  group('saringLogoMerchant', () {
    test('kosong menampilkan semua', () {
      expect(saringLogoMerchant('').length, daftarLogoMerchant.length);
    });
    test('kata bantu menyaring kelompok', () {
      final bank = saringLogoMerchant('bank').map((l) => l.id);
      expect(bank, containsAll(['bca', 'mandiri', 'bri', 'bni', 'jago']));
      expect(bank, isNot(contains('kfc')));
    });
    test('tanpa hasil kembali ke semua, tidak pernah kosong', () {
      expect(saringLogoMerchant('zzzz').length, daftarLogoMerchant.length);
    });
  });

  group('berkas aset', () {
    test('setiap logo di daftar punya berkasnya', () {
      for (final l in daftarLogoMerchant) {
        expect(File(l.aset).existsSync(), isTrue, reason: l.aset);
      }
    });

    test('alias tidak bentrok antar merchant', () {
      final dilihat = <String, String>{};
      for (final l in daftarLogoMerchant) {
        for (final a in l.alias) {
          expect(
            dilihat[a],
            isNull,
            reason: '$a dipakai ${dilihat[a]} dan ${l.id}',
          );
          dilihat[a] = l.id;
        }
      }
    });
  });
}

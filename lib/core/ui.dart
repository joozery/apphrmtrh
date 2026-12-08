import 'package:flutter/material.dart';

void toast(BuildContext c, String m) => ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(m)));

const statusLabel = {'pending': 'รออนุมัติ', 'approved': 'อนุมัติแล้ว', 'rejected': 'ไม่อนุมัติ'};
const statusColor = {'pending': Colors.orange, 'approved': Colors.green, 'rejected': Colors.red};

Widget statusChip(String s) => Text(statusLabel[s] ?? s, style: TextStyle(fontWeight: FontWeight.w700, color: statusColor[s] ?? Colors.black45));

String baht(num n) => '฿${n.toStringAsFixed(n % 1 == 0 ? 0 : 2).replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',')}';

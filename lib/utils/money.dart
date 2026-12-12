import 'package:intl/intl.dart';

// Indian rupees with Indian digit grouping, e.g. 1234567 -> ₹12,34,567.
final NumberFormat _inr = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);

String formatRupees(num value) => _inr.format(value);

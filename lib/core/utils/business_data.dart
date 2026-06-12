import 'package:cloud_firestore/cloud_firestore.dart';

String textOf(Map<String, dynamic> data, List<String> keys, {String or = '-'}) {
  for (final key in keys) {
    final value = data[key];
    if (value != null && value.toString().trim().isNotEmpty) {
      return value.toString().trim();
    }
  }
  return or;
}

num numberOf(Map<String, dynamic> data, List<String> keys) {
  for (final key in keys) {
    final value = data[key];
    if (value is num) {
      return value;
    }
    if (value is String) {
      final parsed = num.tryParse(value);
      if (parsed != null) {
        return parsed;
      }
    }
  }
  return 0;
}

DateTime? dateOf(Map<String, dynamic> data, List<String> keys) {
  for (final key in keys) {
    final value = data[key];
    if (value is Timestamp) {
      return value.toDate();
    }
    if (value is DateTime) {
      return value;
    }
    if (value is String) {
      final parsed = DateTime.tryParse(value);
      if (parsed != null) {
        return parsed;
      }
    }
  }
  return null;
}

String normalized(Object? value) {
  return value
      .toString()
      .trim()
      .toLowerCase()
      .replaceAll('-', '_')
      .replaceAll(' ', '_');
}

bool sameDay(DateTime date, DateTime day) {
  return date.year == day.year &&
      date.month == day.month &&
      date.day == day.day;
}

bool sameMonth(DateTime date, DateTime day) {
  return date.year == day.year && date.month == day.month;
}

String money(num value) {
  return '\$${value.toStringAsFixed(value.truncateToDouble() == value ? 0 : 2)}';
}

String shortDate(DateTime? value) {
  if (value == null) {
    return '-';
  }
  return '${value.year}-${_two(value.month)}-${_two(value.day)}';
}

String shortTime(DateTime? value) {
  if (value == null) {
    return '-';
  }
  return '${_two(value.hour)}:${_two(value.minute)}';
}

String durationText(Map<String, dynamic> data) {
  final explicit = textOf(data, ['duration', 'durationText'], or: '');
  if (explicit.isNotEmpty) {
    return explicit;
  }

  final minutes = numberOf(data, ['durationMinutes', 'minutes']);
  if (minutes > 0) {
    final hours = minutes / 60;
    return hours >= 1 ? '${hours.toStringAsFixed(1)}h' : '${minutes.round()}m';
  }

  final start = dateOf(data, ['startTime', 'startedAt', 'bookingStart']);
  final end = dateOf(data, ['endTime', 'endedAt', 'bookingEnd']);
  if (start != null && end != null && end.isAfter(start)) {
    final diff = end.difference(start);
    return diff.inHours >= 1
        ? '${diff.inHours}h ${diff.inMinutes % 60}m'
        : '${diff.inMinutes}m';
  }

  return '-';
}

String customerName(Map<String, dynamic> data) {
  return textOf(data, [
    'customerName',
    'userName',
    'name',
    'displayName',
  ], or: 'Customer');
}

String slotLabel(Map<String, dynamic> data) {
  final slot = textOf(data, [
    'slot',
    'slotNumber',
    'parkingSlot',
    'space',
  ], or: '-');
  return slot.toLowerCase().startsWith('slot') ? slot : 'Slot $slot';
}

bool isActiveReservation(Map<String, dynamic> data) {
  final status = normalized(data['status']);
  final activeStatuses = {
    'active',
    'reserved',
    'confirmed',
    'ongoing',
    'inprogress',
    'in_progress',
  };
  return data['isActive'] == true ||
      data['active'] == true ||
      activeStatuses.contains(status);
}

bool isUsedQr(Map<String, dynamic> data) {
  final status = normalized(data['status']);
  return data['isUsed'] == true ||
      data['used'] == true ||
      data['usedAt'] != null ||
      status == 'used' ||
      status == 'scanned';
}

bool isExpiredQr(Map<String, dynamic> data) {
  final status = normalized(data['status']);
  final expiry = dateOf(data, ['expiresAt', 'expiryDate', 'expiredAt']);
  return data['isExpired'] == true ||
      data['expired'] == true ||
      status == 'expired' ||
      (expiry != null && expiry.isBefore(DateTime.now()));
}

bool isActiveQr(Map<String, dynamic> data) {
  return !isUsedQr(data) && !isExpiredQr(data);
}

String qrStatus(Map<String, dynamic> data) {
  if (isExpiredQr(data)) {
    return 'Expired';
  }
  if (isUsedQr(data)) {
    return 'Used';
  }
  return 'Active';
}

String slotStatus(Map<String, dynamic> data) {
  final status = normalized(data['status']);
  final availability = normalized(data['availability']);
  if (data['reserved'] == true ||
      status == 'reserved' ||
      availability == 'reserved') {
    return 'Reserved';
  }
  if (data['isOccupied'] == true ||
      data['occupied'] == true ||
      status == 'occupied' ||
      status == 'busy' ||
      availability == 'occupied') {
    return 'Occupied';
  }
  return 'Available';
}

bool isOccupiedSlot(Map<String, dynamic> data) =>
    slotStatus(data) == 'Occupied';

bool isAvailableSlot(Map<String, dynamic> data) =>
    slotStatus(data) == 'Available';

String paymentMethod(Map<String, dynamic> data) {
  final method = normalized(
    textOf(data, ['method', 'paymentMethod', 'provider'], or: 'credit_card'),
  );
  if (method.contains('google')) {
    return 'Google Pay';
  }
  if (method.contains('apple')) {
    return 'Apple Pay';
  }
  return 'Credit Card';
}

String paymentStatus(Map<String, dynamic> data) {
  return textOf(data, ['status', 'paymentStatus'], or: 'Paid');
}

int weekdayIndex(DateTime date) => date.weekday - 1;

String weekdayName(int index) {
  const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  return names[index.clamp(0, 6)];
}

String hourLabel(int hour) {
  final suffix = hour >= 12 ? 'PM' : 'AM';
  final display = hour % 12 == 0 ? 12 : hour % 12;
  return '$display $suffix';
}

int daysAgo(DateTime date, DateTime now) {
  final start = DateTime(now.year, now.month, now.day);
  final other = DateTime(date.year, date.month, date.day);
  return start.difference(other).inDays;
}

String _two(int value) => value.toString().padLeft(2, '0');

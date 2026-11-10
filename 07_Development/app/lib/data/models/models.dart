import 'package:flutter/material.dart';

/// Represents a student's Tag identity (avatar sticker + handle).
@immutable
class PlixProfile {
  const PlixProfile({
    required this.handle,
    required this.emoji,
    required this.colorId,
    this.university = '',
    this.trust = 'new',
    this.points = 0,
    this.helpedCount = 0,
    this.downloadsCount = 0,
    this.subjects = const [],
    this.id = '',
  });

  final String id;
  final String handle;
  final String emoji;
  final String colorId; // e.g. 'apricot', 'butter', 'coral', 'teal', 'aqua', 'cocoa', 'sky', 'iris', 'night', 'sand'
  final String university;
  final String trust; // 'new', 'trusted', 'suspended'
  final int points;
  final int helpedCount;
  final int downloadsCount;
  final List<String> subjects;

  PlixProfile copyWith({
    String? handle,
    String? emoji,
    String? colorId,
    String? university,
    String? trust,
    int? points,
    int? helpedCount,
    int? downloadsCount,
    List<String>? subjects,
    String? id,
  }) {
    return PlixProfile(
      id: id ?? this.id,
      handle: handle ?? this.handle,
      emoji: emoji ?? this.emoji,
      colorId: colorId ?? this.colorId,
      university: university ?? this.university,
      trust: trust ?? this.trust,
      points: points ?? this.points,
      helpedCount: helpedCount ?? this.helpedCount,
      downloadsCount: downloadsCount ?? this.downloadsCount,
      subjects: subjects ?? this.subjects,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'handle': handle,
    'emoji': emoji,
    'colorId': colorId,
    'university': university,
    'trust': trust,
    'points': points,
    'helpedCount': helpedCount,
    'downloadsCount': downloadsCount,
    'subjects': subjects,
  };

  factory PlixProfile.fromJson(Map<String, dynamic> json) {
    return PlixProfile(
      id: json['id'] as String? ?? '',
      handle: json['handle'] as String? ?? '@student',
      emoji: json['emoji'] as String? ?? '📚',
      colorId: json['colorId'] as String? ?? 'iris',
      university: json['university'] as String? ?? '',
      trust: json['trust'] as String? ?? 'new',
      points: (json['points'] as num?)?.toInt() ?? 0,
      helpedCount: (json['helpedCount'] as num?)?.toInt() ?? 0,
      downloadsCount: (json['downloadsCount'] as num?)?.toInt() ?? 0,
      subjects: (json['subjects'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? const [],
    );
  }
}

/// A class session in a document where pages were appended.
@immutable
class ClassSession {
  const ClassSession({required this.date, required this.pageCount});

  final DateTime date;
  final int pageCount;

  Map<String, dynamic> toJson() => {
    'date': date.toIso8601String(),
    'pageCount': pageCount,
  };

  factory ClassSession.fromJson(Map<String, dynamic> json) {
    return ClassSession(
      date: DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime.now(),
      pageCount: (json['pageCount'] as num?)?.toInt() ?? 1,
    );
  }
}

/// A scanned or imported notebook PDF document that keeps growing.
@immutable
class PlixDocument {
  const PlixDocument({
    required this.id,
    required this.title,
    required this.pages,
    required this.mb,
    required this.updatedAt,
    this.sessions = const [],
    this.folder,
    this.sync = 'synced', // 'synced', 'waiting', 'failed'
    this.status, // null (private/local), 'live', 'review', 'needs_fix', 'removed', 'hidden', 'private'
    this.helped = 0,
    this.subject = '',
    this.courseCode = '',
    this.pageImages = const [],
  });

  final String id;
  final String title;
  final int pages;
  final double mb;
  final DateTime updatedAt;
  final List<ClassSession> sessions;
  final String? folder;
  final String sync;
  final String? status;
  final int helped;
  final String subject;
  final String courseCode;
  final List<String> pageImages; // asset or file paths

  PlixDocument copyWith({
    String? id,
    String? title,
    int? pages,
    double? mb,
    DateTime? updatedAt,
    List<ClassSession>? sessions,
    String? folder,
    String? sync,
    String? status,
    int? helped,
    String? subject,
    String? courseCode,
    List<String>? pageImages,
  }) {
    return PlixDocument(
      id: id ?? this.id,
      title: title ?? this.title,
      pages: pages ?? this.pages,
      mb: mb ?? this.mb,
      updatedAt: updatedAt ?? this.updatedAt,
      sessions: sessions ?? this.sessions,
      folder: folder ?? this.folder,
      sync: sync ?? this.sync,
      status: status ?? this.status,
      helped: helped ?? this.helped,
      subject: subject ?? this.subject,
      courseCode: courseCode ?? this.courseCode,
      pageImages: pageImages ?? this.pageImages,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'pages': pages,
    'mb': mb,
    'updatedAt': updatedAt.toIso8601String(),
    'sessions': sessions.map((s) => s.toJson()).toList(),
    'folder': folder,
    'sync': sync,
    'status': status,
    'helped': helped,
    'subject': subject,
    'courseCode': courseCode,
    'pageImages': pageImages,
  };

  factory PlixDocument.fromJson(Map<String, dynamic> json) {
    return PlixDocument(
      id: json['id'] as String,
      title: json['title'] as String,
      pages: (json['pages'] as num?)?.toInt() ?? 1,
      mb: (json['mb'] as num?)?.toDouble() ?? 0.5,
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ?? DateTime.now(),
      sessions: (json['sessions'] as List<dynamic>?)
              ?.map((e) => ClassSession.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      folder: json['folder'] as String?,
      sync: json['sync'] as String? ?? 'synced',
      status: json['status'] as String?,
      helped: (json['helped'] as num?)?.toInt() ?? 0,
      subject: json['subject'] as String? ?? '',
      courseCode: json['courseCode'] as String? ?? '',
      pageImages: (json['pageImages'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? const [],
    );
  }
}

/// A community-shared document in Explore.
@immutable
class PlixResource {
  const PlixResource({
    required this.id,
    required this.title,
    required this.type,
    required this.university,
    required this.mb,
    required this.pages,
    required this.by,
    this.courseCode = '',
    this.helped = 0,
    this.ago = '',
    this.subject = '',
    this.level = '100',
    this.year = 2026,
    this.isSaved = false,
    this.isDownloaded = false,
    this.status = 'live',
  });

  final String id;
  final String title;
  final String type; // 'Past questions', 'Lecture notes', 'Study materials', 'Textbook'
  final String university;
  final double mb;
  final int pages;
  final PlixProfile by;
  final String courseCode;
  final int helped;
  final String ago;
  final String subject;
  final String level;
  final int year;
  final bool isSaved;
  final bool isDownloaded;
  final String status;

  PlixResource copyWith({
    String? id,
    String? title,
    String? type,
    String? university,
    double? mb,
    int? pages,
    PlixProfile? by,
    String? courseCode,
    int? helped,
    String? ago,
    String? subject,
    String? level,
    int? year,
    bool? isSaved,
    bool? isDownloaded,
    String? status,
  }) {
    return PlixResource(
      id: id ?? this.id,
      title: title ?? this.title,
      type: type ?? this.type,
      university: university ?? this.university,
      mb: mb ?? this.mb,
      pages: pages ?? this.pages,
      by: by ?? this.by,
      courseCode: courseCode ?? this.courseCode,
      helped: helped ?? this.helped,
      ago: ago ?? this.ago,
      subject: subject ?? this.subject,
      level: level ?? this.level,
      year: year ?? this.year,
      isSaved: isSaved ?? this.isSaved,
      isDownloaded: isDownloaded ?? this.isDownloaded,
      status: status ?? this.status,
    );
  }
}

/// A university definition.
@immutable
class PlixUniversity {
  const PlixUniversity({
    required this.name,
    required this.short,
    required this.city,
    required this.country,
    this.aliases = const [],
  });

  final String name;
  final String short;
  final String city;
  final String country;
  final List<String> aliases;

  String get displayName => short.isNotEmpty ? '$name ($short)' : name;
  String get subtitle => [short.isNotEmpty ? short : null, city, country].whereType<String>().join(' · ');
}

/// A folder in Library.
@immutable
class PlixFolder {
  const PlixFolder({required this.id, required this.name, this.count = 0});

  final String id;
  final String name;
  final int count;

  PlixFolder copyWith({String? id, String? name, int? count}) => PlixFolder(
        id: id ?? this.id,
        name: name ?? this.name,
        count: count ?? this.count,
      );
}

/// A peer file send or shared item.
@immutable
class PlixSharedItem {
  const PlixSharedItem({
    required this.id,
    required this.title,
    required this.sender,
    required this.mb,
    required this.pages,
    required this.date,
    this.note,
    this.isSaved = false,
    this.isRequest = false,
  });

  final String id;
  final String title;
  final PlixProfile sender;
  final double mb;
  final int pages;
  final DateTime date;
  final String? note;
  final bool isSaved;
  final bool isRequest;
}

/// A cluster item on the Explore page ("Your courses").
@immutable
class CourseClusterItem {
  const CourseClusterItem({
    required this.code,
    required this.title,
    required this.resourcesCount,
    required this.stickerAsset,
    required this.resources,
  });

  final String code;
  final String title;
  final int resourcesCount;
  final String stickerAsset;
  final List<PlixResource> resources;
}

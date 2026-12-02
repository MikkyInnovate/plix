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
    this.level,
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
  final String? level;
  final List<String> pageImages; // asset or file paths

  static const Object _keep = Object();

  PlixDocument copyWith({
    String? id,
    String? title,
    int? pages,
    double? mb,
    DateTime? updatedAt,
    List<ClassSession>? sessions,
    Object? folder = _keep, // null takes it out of its folder
    String? sync,
    String? status,
    int? helped,
    String? subject,
    String? courseCode,
    String? level,
    List<String>? pageImages,
  }) {
    return PlixDocument(
      id: id ?? this.id,
      title: title ?? this.title,
      pages: pages ?? this.pages,
      mb: mb ?? this.mb,
      updatedAt: updatedAt ?? this.updatedAt,
      sessions: sessions ?? this.sessions,
      folder: identical(folder, _keep) ? this.folder : folder as String?,
      sync: sync ?? this.sync,
      status: status ?? this.status,
      helped: helped ?? this.helped,
      subject: subject ?? this.subject,
      courseCode: courseCode ?? this.courseCode,
      level: level ?? this.level,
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
    'level': level,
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
      level: json['level'] as String?,
      pageImages: (json['pageImages'] as List<dynamic>?)?.cast<String>() ?? const [],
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
    this.filePath = '',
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

  /// Where the file sits in storage (`resources.pdf_path`), when the query asked for it. Despite the column's name it
  /// can be any file; its extension is how a video is told apart before anything is downloaded.
  final String filePath;

  static final RegExp _videoExt = RegExp(r'\.(mp4|mov|m4v|webm|3gp)$', caseSensitive: false);

  /// A video file (454 live on 2026-12-01, all typed `lecture_notes`): shown as "Videos", played, never paged.
  bool get isVideo => _videoExt.hasMatch(filePath.trim());

  /// Clean, human-readable file size formatted to prevent layout overflow.
  String get formattedSize {
    if (mb <= 0) return '0 MB';
    if (mb < 0.1) {
      final kb = (mb * 1024).round();
      return '$kb KB';
    }
    return '${mb.toStringAsFixed(1)} MB';
  }

  /// Clean, title-cased resource type.
  String get formattedType {
    if (isVideo) return 'Videos'; // not notes, whatever the row's type says (Mikky, 2026-12-01: "where are the videos?")
    final t = type.toLowerCase();
    if (t.contains('past') || t.contains('question')) return 'Past questions';
    if (t.contains('note') || t.contains('slide') || t.contains('video')) return 'Lecture notes';
    if (t.contains('study') || t.contains('material') || t.contains('summary') || t.contains('tutorial')) return 'Study materials';
    if (t.contains('textbook') || t.contains('book')) return 'Textbook';
    return type.isNotEmpty ? type[0].toUpperCase() + type.substring(1) : 'Material';
  }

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
    String? filePath,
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
      filePath: filePath ?? this.filePath,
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
    this.id = '',
    this.slug = '',
  });

  final String id;
  final String slug;
  final String name;
  final String short;
  final String city;
  final String country;
  final List<String> aliases;

  String get displayName => short.isNotEmpty ? '$name ($short)' : name;
  String get subtitle => [short.isNotEmpty ? short : null, city, country].whereType<String>().join(' · ');
}

/// A faculty or college inside an institution.
@immutable
class PlixFaculty {
  const PlixFaculty({
    required this.id,
    required this.institutionId,
    required this.name,
  });

  final String id;
  final String institutionId;
  final String name;

  factory PlixFaculty.fromJson(Map<String, dynamic> json) => PlixFaculty(
    id: json['id'] as String? ?? '',
    institutionId: json['institution_id'] as String? ?? '',
    name: json['name'] as String? ?? '',
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'institution_id': institutionId,
    'name': name,
  };
}

/// A department inside an institution/faculty.
@immutable
class PlixDepartment {
  const PlixDepartment({
    required this.id,
    required this.institutionId,
    required this.facultyId,
    required this.name,
    this.hasCourses = false,
  });

  final String id;
  final String institutionId;
  final String facultyId;
  final String name;
  final bool hasCourses;

  factory PlixDepartment.fromJson(Map<String, dynamic> json) => PlixDepartment(
    id: json['id'] as String? ?? '',
    institutionId: json['institution_id'] as String? ?? '',
    facultyId: json['faculty_id'] as String? ?? '',
    name: json['name'] as String? ?? '',
    hasCourses: json['has_courses'] as bool? ?? false,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'institution_id': institutionId,
    'faculty_id': facultyId,
    'name': name,
    'has_courses': hasCourses,
  };
}

/// A course from the university course catalogue.
@immutable
class PlixCatalogueCourse {
  const PlixCatalogueCourse({
    required this.id,
    required this.institutionId,
    required this.departmentId,
    this.programmeId,
    required this.level,
    this.semester,
    required this.code,
    required this.title,
    this.units,
    this.status,
    this.resourcesCount = 0,
    this.resources = const [],
  });

  final String id;
  final String institutionId;
  final String departmentId;
  final String? programmeId;
  final String level; // e.g. "100", "200", "300", "400", "500"
  final String? semester; // e.g. "1", "2"
  final String code; // e.g. "CSC 301"
  final String title; // e.g. "Data Structures"
  final String? units;
  final String? status;
  final int resourcesCount;
  final List<PlixResource> resources;

  bool get hasFiles => resourcesCount > 0;

  factory PlixCatalogueCourse.fromJson(Map<String, dynamic> json) => PlixCatalogueCourse(
    id: json['id'] as String? ?? '',
    institutionId: json['institution_id'] as String? ?? '',
    departmentId: json['department_id'] as String? ?? '',
    programmeId: json['programme_id'] as String?,
    level: json['level'] as String? ?? '',
    semester: json['semester']?.toString(),
    code: json['code'] as String? ?? json['code_display'] as String? ?? '',
    title: json['title'] as String? ?? '',
    units: json['units']?.toString(),
    status: json['status'] as String?,
  );

  /// [subject] is the student's own course ("Medicine and Surgery"): its sticker stands in for a code we can't place.
  CourseClusterItem toClusterItem({String? subject}) {
    final own = subject == null ? null : stickerForSubject(subject);
    return CourseClusterItem(
      code: code,
      title: title,
      resourcesCount: resourcesCount,
      stickerAsset: stickerFor(code, fallback: own == null ? null : 'assets/images/illustrations/$own.svg'),
      resources: resources,
    );
  }

  static const _subjectArt = {
    'accounting', 'agricultural-and-bioresources-engineering', 'agricultural-economics', 'agricultural-economics-and-extension-services', 'anatomy',
    'architecture', 'banking-and-finance', 'biochemistry', 'botany', 'business-administration', 'chemical-engineering', 'chemistry',
    'civil-engineering', 'computer-engineering', 'computer-science', 'dentistry', 'ecology', 'economics', 'economics-education',
    'electrical-and-electronics-engineering', 'electrical-engineering', 'english', 'estate-management', 'geography', 'geology',
    'history-and-international-studies', 'home-economics', 'industrial-chemistry', 'law', 'mass-communication', 'mathematics',
    'mechanical-engineering', 'medical-laboratory-science', 'medicine-and-surgery', 'microbiology', 'nursing', 'pharmacy', 'philosophy',
    'physics', 'physiology', 'political-science', 'psychology', 'public-administration', 'science-laboratory-technology', 'sociology',
    'statistics', 'theatre-arts', 'zoology', //
  };

  /// The sticker drawn for a programme ("Computer Science"), or null when there isn't one.
  static String? stickerForSubject(String name) {
    final id = name.trim().toLowerCase().replaceAll(RegExp(r'\s+'), '-');
    return _subjectArt.contains(id) ? 'subjects/$id' : null;
  }

  static String stickerFor(String code, {String? fallback}) {
    final norm = code.toUpperCase().replaceAll(' ', '');
    if (norm.startsWith('CSC') || norm.startsWith('CPT') || norm.startsWith('SEN') || norm.startsWith('IFT') || norm.startsWith('DTS') || norm.startsWith('CYB')) {
      return 'assets/images/illustrations/subjects/computer-science.svg';
    }
    if (norm.startsWith('CPE')) {
      return 'assets/images/illustrations/subjects/computer-engineering.svg';
    }
    if (norm.startsWith('EEE') || norm.startsWith('ELE')) {
      return 'assets/images/illustrations/subjects/electrical-engineering.svg';
    }
    if (norm.startsWith('GST') || norm.startsWith('GSP') || norm.startsWith('GNS') || norm.startsWith('ENG')) {
      return 'assets/images/illustrations/subjects/english.svg';
    }
    if (norm.startsWith('STA')) {
      return 'assets/images/illustrations/subjects/statistics.svg';
    }
    if (norm.startsWith('CHE') || norm.startsWith('CHG')) {
      return 'assets/images/illustrations/subjects/chemical-engineering.svg';
    }
    if (norm.startsWith('ICH')) {
      return 'assets/images/illustrations/subjects/industrial-chemistry.svg';
    }
    if (norm.startsWith('BUS') || norm.startsWith('MAN')) {
      return 'assets/images/illustrations/subjects/business-administration.svg';
    }
    if (norm.startsWith('IRS') || norm.startsWith('INR')) {
      return 'assets/images/illustrations/subjects/history-and-international-studies.svg';
    }
    if (norm.startsWith('NUT') || norm.startsWith('NTD')) {
      return 'assets/images/illustrations/subjects/home-economics.svg';
    }
    if (norm.startsWith('MTH')) {
      return 'assets/images/illustrations/subjects/mathematics.svg';
    }
    if (norm.startsWith('PHY')) {
      return 'assets/images/illustrations/subjects/physics.svg';
    }
    if (norm.startsWith('CHM')) {
      return 'assets/images/illustrations/subjects/chemistry.svg';
    }
    if (norm.startsWith('BCH')) {
      return 'assets/images/illustrations/subjects/biochemistry.svg';
    }
    if (norm.startsWith('MCB') || norm.startsWith('BIO') || norm.startsWith('ZOO') || norm.startsWith('BOT')) {
      return 'assets/images/illustrations/subjects/microbiology.svg';
    }
    if (norm.startsWith('ECO') || norm.startsWith('ECN')) {
      return 'assets/images/illustrations/subjects/economics.svg';
    }
    if (norm.startsWith('ACC')) {
      return 'assets/images/illustrations/subjects/accounting.svg';
    }
    if (norm.startsWith('LAW') || norm.startsWith('PUL') || norm.startsWith('JIL')) {
      return 'assets/images/illustrations/subjects/law.svg';
    }
    if (norm.startsWith('PSY')) {
      return 'assets/images/illustrations/subjects/psychology.svg';
    }
    if (norm.startsWith('MMP') || norm.startsWith('MCP')) {
      return 'assets/images/illustrations/subjects/microbiology.svg';
    }
    if (['MED', 'ANA', 'PHS', 'CLI', 'MOB', 'MAF', 'HAE', 'HMI', 'SUR', 'PAE', 'OPH', 'OBG', 'CHP'].any(norm.startsWith)) {
      return 'assets/images/illustrations/subjects/medicine-and-surgery.svg';
    }
    if (norm.startsWith('PHM') || norm.startsWith('PCL')) {
      return 'assets/images/illustrations/subjects/pharmacy.svg';
    }
    if (norm.startsWith('NSC')) {
      return 'assets/images/illustrations/subjects/nursing.svg';
    }
    if (norm.startsWith('MEE')) {
      return 'assets/images/illustrations/subjects/mechanical-engineering.svg';
    }
    if (norm.startsWith('CVE')) {
      return 'assets/images/illustrations/subjects/civil-engineering.svg';
    }
    if (norm.startsWith('ARC')) {
      return 'assets/images/illustrations/subjects/architecture.svg';
    }
    // A code we can't place: the student's own subject, else plain books (never another subject's art).
    return fallback ?? 'assets/images/illustrations/books-shelf-sticker.svg';
  }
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
    this.kind = 'doc_copy',
    this.resourceId,
  });

  final String id; // the send's id (sends.id on the server)
  final String title;
  final PlixProfile sender;
  final double mb;
  final int pages;
  final DateTime date;
  final String? note;
  final bool isSaved;
  final bool isRequest;

  /// 'doc_copy' (a private snapshot, FR-SND-02) or 'resource_ref' (a public resource, FR-SND-03).
  final String kind;
  final String? resourceId;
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

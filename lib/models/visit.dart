enum VisitOutcome {
  open,
  closed,
  interested,
  notInterested,
  followUp,
}

extension VisitOutcomeX on VisitOutcome {
  String get label => switch (this) {
        VisitOutcome.open => 'Open',
        VisitOutcome.closed => 'Closed',
        VisitOutcome.interested => 'Interested',
        VisitOutcome.notInterested => 'Not interested',
        VisitOutcome.followUp => 'Follow-up needed',
      };

  static VisitOutcome fromName(String name) =>
      VisitOutcome.values.firstWhere(
        (o) => o.name == name,
        orElse: () => VisitOutcome.open,
      );
}

enum SyncStatus {
  pending,
  syncing,
  synced,
  failed,
}

extension SyncStatusX on SyncStatus {
  String get label => switch (this) {
        SyncStatus.pending => 'Pending sync',
        SyncStatus.syncing => 'Syncing…',
        SyncStatus.synced => 'Synced',
        SyncStatus.failed => 'Sync failed',
      };

  static SyncStatus fromName(String name) =>
      SyncStatus.values.firstWhere(
        (s) => s.name == name,
        orElse: () => SyncStatus.pending,
      );
}

class Visit {
  const Visit({
    required this.id,
    required this.shopName,
    required this.outcome,
    required this.note,
    required this.visitedAt,
    required this.syncStatus,
    this.syncAttempts = 0,
    this.lastSyncError,
    this.photoFile,
  });

  final String id;
  final String shopName;
  final VisitOutcome outcome;
  final String note;
  final DateTime visitedAt;
  final SyncStatus syncStatus;
  final int syncAttempts;
  final String? lastSyncError;

  /// File name of the shop-front photo inside the app's photo folder.
  /// Stored as a name, not a full path, because the app's folder path can
  /// change between installs on iOS.
  final String? photoFile;

  bool get needsSync =>
      syncStatus == SyncStatus.pending || syncStatus == SyncStatus.failed;

  Visit copyWith({
    String? id,
    String? shopName,
    VisitOutcome? outcome,
    String? note,
    DateTime? visitedAt,
    SyncStatus? syncStatus,
    int? syncAttempts,
    String? lastSyncError,
    bool clearLastSyncError = false,
    String? photoFile,
  }) {
    return Visit(
      id: id ?? this.id,
      shopName: shopName ?? this.shopName,
      outcome: outcome ?? this.outcome,
      note: note ?? this.note,
      visitedAt: visitedAt ?? this.visitedAt,
      syncStatus: syncStatus ?? this.syncStatus,
      syncAttempts: syncAttempts ?? this.syncAttempts,
      lastSyncError:
          clearLastSyncError ? null : (lastSyncError ?? this.lastSyncError),
      photoFile: photoFile ?? this.photoFile,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'shopName': shopName,
        'outcome': outcome.name,
        'note': note,
        'visitedAt': visitedAt.toIso8601String(),
        'syncStatus': syncStatus.name,
        'syncAttempts': syncAttempts,
        'lastSyncError': lastSyncError,
        'photoFile': photoFile,
      };

  factory Visit.fromJson(Map<String, dynamic> json) => Visit(
        id: json['id'] as String,
        shopName: json['shopName'] as String,
        outcome: VisitOutcomeX.fromName(json['outcome'] as String),
        note: json['note'] as String? ?? '',
        visitedAt: DateTime.parse(json['visitedAt'] as String),
        syncStatus: SyncStatusX.fromName(
          json['syncStatus'] as String? ?? SyncStatus.pending.name,
        ),
        syncAttempts: json['syncAttempts'] as int? ?? 0,
        lastSyncError: json['lastSyncError'] as String?,
        photoFile: json['photoFile'] as String?,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Visit &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          shopName == other.shopName &&
          outcome == other.outcome &&
          note == other.note &&
          visitedAt == other.visitedAt &&
          syncStatus == other.syncStatus &&
          syncAttempts == other.syncAttempts &&
          lastSyncError == other.lastSyncError &&
          photoFile == other.photoFile;

  @override
  int get hashCode => Object.hash(
        id,
        shopName,
        outcome,
        note,
        visitedAt,
        syncStatus,
        syncAttempts,
        lastSyncError,
        photoFile,
      );
}

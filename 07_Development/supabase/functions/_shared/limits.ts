// Every number Plix enforces on the server, with its source.
// The database enforces the same limits again (constraints and svc_* functions).

export const LIMITS = {
  maxFileBytes: 50 * 1024 * 1024, // PRD §6 Limits "imports and uploads up to 50 MB" (MiB ASSUMED)
  maxPages: 300, // PRD §6 Limits "a document can have up to 300 pages"
  maxThumbBytes: 50 * 1024, // PRD §6 Data "thumbnails 50 KB or smaller"
  publishPerDay: 20, // FR-PUB-09
  pointMinPages: 3, // FR-PUB-09 "uploads with 2 pages or fewer don't earn points"
  sendRecipientsMax: 10, // FR-SND-01 "pick up to 10 recipients"
  sendNoteMax: 140, // FR-SND-01 "140 characters max"
  sendsPerDay: 30, // FR-SND-08
  reportAutoHide: 3, // FR-MOD-03 "3 reports from distinct members auto-hide"
  openersForPoint: 5, // FR-LDB-02 "opened by 5 or more distinct people"
  takedownHours: 48, // FR-MOD-05 "hidden within 48 hours of a valid request"
  pushPerHour: 1, // FR-NOT-04 "at most one push per hour per person"
  titleMax: 140, // ASSUMED
  courseCodeMax: 24, // ASSUMED
  signedUrlSeconds: 300, // ASSUMED: download link lifetime
} as const;

export const RESOURCE_TYPES = ["past_questions", "lecture_notes", "study_materials", "textbook", "other"] as const; // FR-PUB-02
export const LICENCES = ["open_licence", "public_domain", "own_work"] as const; // FR-PUB-04
export const REPORT_REASONS = [ // FR-MOD-02
  "sold_or_copyright",
  "personal_info",
  "wrong_details",
  "unreadable",
  "inappropriate",
  "spam_or_duplicate",
  "other",
] as const;

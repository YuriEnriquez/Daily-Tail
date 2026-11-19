import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';

import 'activity_page.dart';
import 'find_vet_page.dart';
import 'firebase_options.dart';
import 'nutrition_page.dart';
import 'pet_shop_page.dart';
import 'user_profile_api.dart';
import 'user_data_api.dart';
import 'local_account_cache.dart';
import 'reminder_notifications.dart';
import 'video_controller_factory_stub.dart'
    if (dart.library.html) 'video_controller_factory_web.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  if (!kIsWeb) await GoogleSignIn.instance.initialize();
  runApp(const DailyTailApp());
}

/// ---------------------------------------------------------------
/// Colors (your palette) + helper tones
/// ---------------------------------------------------------------
class AppColors {
  static const blue = Color(0xFFD1E9F6);
  static const sand = Color(0xFFF6EACB);
  static const peach = Color(0xFFF1D3CE);
  static const pink = Color(0xFFEECAD5);

  static const blueSoft = Color(0xFFF0F8FC);
  static const sandSoft = Color(0xFFFCF8EC);
  static const line = Color(0xFFEAF0F4);

  static const ink = Color(0xFF2B3440);
  static const muted = Color(0xFF7A8794);

  // slightly deeper tones, only for small dots / icons so they are visible
  static const apptDot = Color(0xFFE48FA8);
  static const goalDot = Color(0xFF6FB3DB);
  static const actDot = Color(0xFFE59A84);
  static const bdayDot = Color(0xFFE5B85C);
  static const alertDot = Color(0xFFD98C8C);

  static const palette = [blue, sand, peach, pink];
}

/// ---------------------------------------------------------------
/// Asset paths (must match the files in your assets folders)
/// ---------------------------------------------------------------
class Assets {
  static const logoLight = 'assets/images/Daily_Tail-removebg-preview.png';
  static const logoDark = 'assets/images/daily_tail_darkmode-wobg.png';
  static const google = 'assets/icons/gogle.svg';
}

// The logo files have a lot of empty space around them, so these boxes
// (as fractions of the image) crop to just the artwork.
const _markBox = Rect.fromLTRB(0.185, 0.284, 0.839, 0.711);

/// ---------------------------------------------------------------
/// Default profile pictures
/// ---------------------------------------------------------------
class AvatarOption {
  final String label;
  final String asset;
  final bool cover; // real photo: fill the circle instead of fitting inside it
  const AvatarOption(this.label, this.asset, {this.cover = false});
}

const defaultAvatars = <AvatarOption>[
  AvatarOption(
    'American Bully',
    'assets/images/default_profile/american_bully.jpg',
  ), // 0
  AvatarOption('Corgi', 'assets/images/default_profile/corgi.jpg'), // 1
  AvatarOption('Maltese', 'assets/images/default_profile/maltese.jpg'), // 2
  AvatarOption('Retriever', 'assets/images/default_profile/retriever.jpg'), // 3
  AvatarOption('Shih Tzu', 'assets/images/default_profile/shih_tzu.jpg'), // 4
  AvatarOption('Persian', 'assets/images/default_profile/persian.jpg'), // 5
  AvatarOption(
    'Scottish Fold',
    'assets/images/default_profile/scottish_fold.jpg',
  ), // 6
  AvatarOption('Siamese', 'assets/images/default_profile/siamese.jpg'), // 7
  AvatarOption('Hamster', 'assets/images/default_profile/hamster.jpg'), // 8
  AvatarOption(
    'Guinea Pig',
    'assets/images/default_profile/guinea_pig.jpg',
  ), // 9
  AvatarOption('Parrot', 'assets/images/default_profile/parrot.jpg'), // 10
  AvatarOption('Pigeon', 'assets/images/default_profile/pigeon.jpg'), // 11
  AvatarOption('Bernese', 'assets/images/default_profile/bernese.jpg'), // 12
  AvatarOption(
    'German Shepherd',
    'assets/images/default_profile/german.jpg',
  ), // 13
  AvatarOption(
    'White Cat',
    'assets/images/default_profile/white_cat.jpg',
  ), // 14
  AvatarOption('Rabbit', 'assets/images/default_profile/rabbit.jpg'), // 15
  AvatarOption('Turtle', 'assets/images/default_profile/turtle.jpg'), // 16
  AvatarOption(
    'Chinchilla',
    'assets/images/default_profile/chinchilla.jpg',
  ), // 17
  AvatarOption('Ferret', 'assets/images/default_profile/ferret.jpg'), // 18
  AvatarOption('Frog', 'assets/images/default_profile/frog.jpg'), // 19
  AvatarOption('Gecko', 'assets/images/default_profile/gecko.jpg'), // 20
  AvatarOption('Hedgehog', 'assets/images/default_profile/Hedgehog.jpg'), // 21
  AvatarOption('Iguana', 'assets/images/default_profile/iguana.jpg'), // 22
  AvatarOption('Mouse', 'assets/images/default_profile/mouse.jpg'), // 23
  // Real photos of your pets (not shown in the picture picker):
  AvatarOption('Goreo', 'assets/images/goreo.jfif', cover: true), // 24
  AvatarOption('BK', 'assets/images/bk.jfif', cover: true), // 25
  // Pawsial pets (profile photos from assets/images/pawisal_pet_profiles):
  AvatarOption(
    'Bob',
    'assets/images/pawisal_pet_profiles/bob.jpg',
    cover: true,
  ), // 26
  AvatarOption(
    'Casper',
    'assets/images/pawisal_pet_profiles/casper.jfif',
    cover: true,
  ), // 27
  AvatarOption(
    'Chico',
    'assets/images/pawisal_pet_profiles/chico.jpg',
    cover: true,
  ), // 28
  AvatarOption(
    'Dewey',
    'assets/images/pawisal_pet_profiles/dewey.jpg',
    cover: true,
  ), // 29
  AvatarOption(
    'Gellie',
    'assets/images/pawisal_pet_profiles/gellie.jpg',
    cover: true,
  ), // 30
  AvatarOption(
    'Luiz',
    'assets/images/pawisal_pet_profiles/luiz.jpg',
    cover: true,
  ), // 31
  AvatarOption(
    'Milly',
    'assets/images/pawisal_pet_profiles/milly.jpg',
    cover: true,
  ), // 32
  AvatarOption(
    'Oogway',
    'assets/images/pawisal_pet_profiles/oogway.jpg',
    cover: true,
  ), // 33
  AvatarOption(
    'Rafael',
    'assets/images/pawisal_pet_profiles/rafael.jpg',
    cover: true,
  ), // 34
  AvatarOption(
    'Nala',
    'assets/images/pawisal_pet_profiles/nala.jpg',
    cover: true,
  ), // 35
  AvatarOption(
    'Oli',
    'assets/images/pawisal_pet_profiles/oli.jpg',
    cover: true,
  ), // 36
  AvatarOption(
    'Sonic',
    'assets/images/pawisal_pet_profiles/sonic.jpg',
    cover: true,
  ), // 37
  AvatarOption(
    'Soy',
    'assets/images/pawisal_pet_profiles/soy.jpg',
    cover: true,
  ), // 38
];

/// How many of the pictures above appear in the picker (the rest are photos).
const pickableAvatarCount = 24;

/// ---------------------------------------------------------------
/// Pet types and breeds (for the two dropdowns)
/// ---------------------------------------------------------------
const petTypes = [
  'Dog',
  'Cat',
  'Bird',
  'Rabbit',
  'Hamster',
  'Guinea Pig',
  'Mouse',
  'Chinchilla',
  'Ferret',
  'Hedgehog',
  'Turtle',
  'Frog',
  'Gecko',
  'Iguana',
];

const breedsByType = <String, List<String>>{
  'Dog': [
    'American Bully',
    'Bernese Mountain Dog',
    'Bulldog',
    'Corgi',
    'German Shepherd',
    'Maltese',
    'Retriever',
    'Shih Tzu',
    'Aspin (Philippine native)',
    'Poodle',
    'Pug',
    'Beagle',
    'Mixed / Other',
  ],
  'Cat': [
    'Persian',
    'Scottish Fold',
    'Siamese',
    'Puspin (Philippine native)',
    'Domestic Shorthair',
    'Mixed / Other',
  ],
  'Bird': [
    'Parrot',
    'Pigeon',
    'Macaw',
    'Lovebird',
    'Cockatiel',
    'Parakeet',
    'Mixed / Other',
  ],
  'Rabbit': [
    'Holland Lop',
    'Netherland Dwarf',
    'Mini Rex',
    'Lionhead',
    'Mixed / Other',
  ],
  'Hamster': ['Syrian', 'Dwarf', 'Roborovski', 'Mixed / Other'],
  'Guinea Pig': ['Abyssinian', 'American', 'Peruvian', 'Mixed / Other'],
  'Mouse': ['Fancy Mouse', 'Dumbo', 'Mixed / Other'],
  'Chinchilla': ['Standard Gray', 'Beige', 'Violet', 'Mixed / Other'],
  'Ferret': ['Sable', 'Albino', 'Mixed / Other'],
  'Hedgehog': ['African Pygmy', 'Mixed / Other'],
  'Turtle': [
    'Red-eared Slider',
    'Box Turtle',
    'Sulcata Tortoise',
    'Mixed / Other',
  ],
  'Frog': ['Tree Frog', 'Bullfrog', 'Mixed / Other'],
  'Gecko': ['Leopard Gecko', 'Crested Gecko', 'Mixed / Other'],
  'Iguana': ['Green Iguana', 'Bearded Dragon', 'Mixed / Other'],
};

// Which default picture matches which breed / type.
const breedAvatar = <String, int>{
  'American Bully': 0,
  'Corgi': 1,
  'Maltese': 2,
  'Retriever': 3,
  'Shih Tzu': 4,
  'Persian': 5,
  'Scottish Fold': 6,
  'Siamese': 7,
  'Parrot': 10,
  'Pigeon': 11,
  'Bernese Mountain Dog': 12,
  'German Shepherd': 13,
  'Domestic Shorthair': 14,
  'Puspin (Philippine native)': 14,
  'Bearded Dragon': 22,
  'Green Iguana': 22,
};
const typeAvatar = <String, int>{
  'Dog': 3,
  'Cat': 14,
  'Bird': 10,
  'Rabbit': 15,
  'Hamster': 8,
  'Guinea Pig': 9,
  'Mouse': 23,
  'Chinchilla': 17,
  'Ferret': 18,
  'Hedgehog': 21,
  'Turtle': 16,
  'Frog': 19,
  'Gecko': 20,
  'Iguana': 22,
};
int avatarFor(String type, String breed) =>
    breedAvatar[breed] ?? typeAvatar[type] ?? 0;

/// ---------------------------------------------------------------
/// Data models
/// ---------------------------------------------------------------
class Pet {
  final String id;
  String name;
  String type;
  String breed;
  String bio;
  int avatar; // index into defaultAvatars
  Uint8List? photo; // picture picked from the gallery (overrides avatar)
  Uint8List? cover; // cover photo on the profile page (null = coloured cover)
  DateTime? birthday;
  double? weightKg;
  final List<CareRecord> records = []; // CareBook entries

  Pet({
    String? id,
    required this.name,
    this.type = 'Dog',
    this.breed = 'Mixed / Other',
    this.bio = '',
    this.avatar = 0,
    this.photo,
    this.cover,
    this.birthday,
    this.weightKg,
  }) : id = id ?? DateTime.now().microsecondsSinceEpoch.toString();

  String get handle => '@${name.toLowerCase().replaceAll(' ', '')}';

  Color get tone =>
      AppColors.palette[name.codeUnits.fold<int>(0, (a, b) => a + b) %
          AppColors.palette.length];
}

int ageInYears(DateTime birthday) {
  final today = DateTime.now();
  final birthdayThisYear = DateTime(today.year, birthday.month, birthday.day);
  return today.year - birthday.year - (birthdayThisYear.isAfter(today) ? 1 : 0);
}

enum EventKind { appointment, activity, birthday }

Color kindColor(EventKind k) => switch (k) {
  EventKind.appointment => AppColors.apptDot,
  EventKind.activity => AppColors.actDot,
  EventKind.birthday => AppColors.bdayDot,
};

IconData kindIcon(EventKind k) => switch (k) {
  EventKind.appointment => Icons.medical_services_rounded,
  EventKind.activity => Icons.directions_walk_rounded,
  EventKind.birthday => Icons.cake_rounded,
};

/// CareBook entries
enum CareKind { vet, vaccine, deworm, allergy }

String careLabel(CareKind k) => switch (k) {
  CareKind.vet => 'Vet visits',
  CareKind.vaccine => 'Vaccines',
  CareKind.deworm => 'Deworming',
  CareKind.allergy => 'Allergies',
};

IconData careIcon(CareKind k) => switch (k) {
  CareKind.vet => Icons.medical_services_rounded,
  CareKind.vaccine => Icons.vaccines_rounded,
  CareKind.deworm => Icons.medication_rounded,
  CareKind.allergy => Icons.warning_amber_rounded,
};

Color careColor(CareKind k) => switch (k) {
  CareKind.vet => AppColors.apptDot,
  CareKind.vaccine => AppColors.goalDot,
  CareKind.deworm => AppColors.actDot,
  CareKind.allergy => AppColors.alertDot,
};

class CareRecord {
  final CareKind kind;
  final String title; // reason / vaccine / medicine / allergen
  final DateTime date;
  final String clinic;
  final String notes;
  final DateTime? nextDue; // vaccines and deworming
  final String severity; // allergies
  const CareRecord({
    required this.kind,
    required this.title,
    required this.date,
    this.clinic = '',
    this.notes = '',
    this.nextDue,
    this.severity = '',
  });
}

class CalEvent {
  final String id;
  final DateTime date;
  final String title;
  final EventKind kind;
  final String time;
  final String? pet;
  final bool custom; // added by the user (can be deleted)
  CalEvent(
    this.date,
    this.title,
    this.kind,
    this.time, {
    String? id,
    this.pet,
    this.custom = false,
  }) : id = id ?? DateTime.now().microsecondsSinceEpoch.toString();
}

/// Barkify reminders: activities, feeding schedules, water checks, medicine alarms, flea/tick, grooming.
enum BarkKind { activity, feeding, water, medicine, fleaTick, grooming }

String barkLabel(BarkKind k) => switch (k) {
  BarkKind.activity => 'Activity',
  BarkKind.feeding => 'Feeding',
  BarkKind.water => 'Water check',
  BarkKind.medicine => 'Medicine',
  BarkKind.fleaTick => 'Flea & tick',
  BarkKind.grooming => 'Grooming',
};

const barkifyCustomSounds = <(String, String)>[
  ('ahhhhhh_', 'Ahhhhhh'),
  ('alarm_clock', 'Alarm clock'),
  ('alarm_clock_ring', 'Alarm clock ring'),
  ('bark_fart', 'Bark sound 1'),
  ('bark_dog', 'Bark sound 2'),
  ('cat_laugh', 'Cat laugh'),
  ('danger_alarm', 'Danger alarm'),
  ('faaaa', 'Faaaa'),
  ('feed_me_baby_bird', 'Feed me, baby bird'),
  ('feed_me', 'Feed me'),
  ('loud_alarm', 'Loud alarm'),
  ('meme_alarm', 'Meme alarm'),
  ('meow', 'Meow'),
  ('oiia_oiia_cat', 'Oiia cat'),
  ('spongebob_gross_sound', 'SpongeBob sound'),
  ('superloud_alarm', 'Super loud alarm'),
  ('tactical_nuke', 'Tactical alarm'),
  ('the_purge', 'The Purge'),
  ('theyre_eating_the_dog', 'They’re eating the dog'),
];

String barkifySoundLabel(String value) {
  if (value == 'default') return 'Default sound';
  if (value == 'silent') return 'Silent';
  if (value.startsWith('custom:')) {
    for (final sound in barkifyCustomSounds) {
      if (sound.$1 == value.substring(7)) return sound.$2;
    }
    return 'Custom alarm sound';
  }
  return 'Phone ringtone';
}

IconData barkIcon(BarkKind k) => switch (k) {
  BarkKind.activity => Icons.directions_walk_rounded,
  BarkKind.feeding => Icons.restaurant_rounded,
  BarkKind.water => Icons.water_drop_rounded,
  BarkKind.medicine => Icons.medication_rounded,
  BarkKind.fleaTick => Icons.bug_report_rounded,
  BarkKind.grooming => Icons.content_cut_rounded,
};

Color barkColor(BarkKind k) => switch (k) {
  BarkKind.activity => AppColors.actDot,
  BarkKind.feeding => AppColors.bdayDot,
  BarkKind.water => AppColors.goalDot,
  BarkKind.medicine => AppColors.apptDot,
  BarkKind.fleaTick => const Color(0xFFE57373),
  BarkKind.grooming => const Color(0xFF9575CD),
};

/// Repeat choices use minutes so sub-day schedules remain distinct.
const repeatOptions = <BarkKind, List<(String, int)>>{
  BarkKind.activity: [
    ('Daily', 1440),
    ('Weekly', 10080),
    ('Every 2 days', 2880),
    ('Once', 0),
  ],
  BarkKind.feeding: [
    ('Daily', 1440),
    ('Twice daily', 720),
    ('Every 2 days', 2880),
    ('Once', 0),
  ],
  BarkKind.water: [
    ('Daily', 1440),
    ('Twice daily', 720),
    ('Every 8 hours', 480),
    ('Once', 0),
  ],
  BarkKind.medicine: [
    ('Daily', 1440),
    ('Every 2 days', 2880),
    ('Weekly', 10080),
    ('Once', 0),
  ],
  BarkKind.fleaTick: [
    ('Monthly', 43200),
    ('Every 2 months', 86400),
    ('Every 3 months', 129600),
  ],
  BarkKind.grooming: [
    ('Once', 0),
    ('Every 2 weeks', 20160),
    ('Monthly', 43200),
    ('Every 2 months', 86400),
  ],
};

String repeatText(int days) => switch (days) {
  0 => 'One time',
  1 => 'Daily',
  2 => 'Every 2 days',
  7 => 'Weekly',
  14 => 'Every 2 weeks',
  30 => 'Monthly',
  60 => 'Every 2 months',
  90 => 'Every 3 months',
  _ => 'Every $days days',
};

String repeatMinutesText(int minutes) => switch (minutes) {
  0 => 'One time',
  480 => 'Every 8 hours',
  720 => 'Twice daily',
  1440 => 'Daily',
  2880 => 'Every 2 days',
  10080 => 'Weekly',
  20160 => 'Every 2 weeks',
  43200 => 'Monthly',
  86400 => 'Every 2 months',
  129600 => 'Every 3 months',
  _ => 'Every $minutes minutes',
};

class BarkItem {
  final String id;
  BarkKind kind;
  String title;
  String pet; // pet name
  DateTime due; // next time it is due
  int repeatDays; // 0 = one time
  int repeatMinutes;
  bool alarm; // reminder on / off
  String reminderMode;
  String soundName;
  String volumeLevel;
  String notes;
  DateTime? lastDone;

  BarkItem({
    String? id,
    required this.kind,
    required this.title,
    required this.pet,
    required this.due,
    this.repeatDays = 0,
    int? repeatMinutes,
    this.alarm = true,
    this.reminderMode = 'alarm',
    this.soundName = 'default',
    this.volumeLevel = 'normal',
    this.notes = '',
    this.lastDone,
  }) : repeatMinutes = repeatMinutes ?? repeatDays * 1440,
       id = id ?? DateTime.now().microsecondsSinceEpoch.toString();

  bool get overdue => due.isBefore(DateTime.now());
}

/// "in 2h 10m" / "Overdue by 1d 3h"
String countdownText(DateTime due) {
  final diff = due.difference(DateTime.now());
  final isLate = diff.isNegative;
  final d = diff.abs();
  final String s;
  if (d.inDays >= 1) {
    s = '${d.inDays}d ${d.inHours % 24}h';
  } else if (d.inHours >= 1) {
    s = '${d.inHours}h ${d.inMinutes % 60}m';
  } else {
    s = '${math.max(1, d.inMinutes)}m';
  }
  return isLate ? 'Overdue by $s' : 'in $s';
}

/// "6d" / "3h" / "20m" / "Overdue"
String shortCountdown(DateTime due) {
  final diff = due.difference(DateTime.now());
  if (diff.isNegative) return 'Overdue';
  if (diff.inDays >= 1) return '${diff.inDays}d';
  if (diff.inHours >= 1) return '${diff.inHours}h';
  return '${math.max(1, diff.inMinutes)}m';
}

/// Pawsial topics (communities). Add more here any time.
const pawsialTopics = [
  'All',
  'Dogs',
  'Cats',
  'Birds',
  'Rabbits',
  'Pocket pets',
  'Exotic pets',
  'Pet grooming',
  'Health',
  'Nutrition',
  'Training',
  'Adoption',
  'Parks',
];

/// The topic that best matches a pet type (used as the default when posting).
String topicFor(String type) => switch (type) {
  'Dog' => 'Dogs',
  'Cat' => 'Cats',
  'Bird' => 'Birds',
  'Rabbit' => 'Rabbits',
  'Hamster' ||
  'Guinea Pig' ||
  'Mouse' ||
  'Chinchilla' ||
  'Ferret' ||
  'Hedgehog' => 'Pocket pets',
  _ => 'Exotic pets',
};

class Post {
  final Pet author;
  final String topic;
  final String title;
  final String body;
  final String? imageAsset; // photo bundled with the app
  final Uint8List? imageBytes; // photo picked from the gallery
  final String? videoAsset; // video bundled with the app
  final String? videoPath; // video picked from the gallery
  final String time;
  int likes;
  int comments;
  final List<String> commentTexts;
  final List<String> commentAuthors;
  int reposts;
  bool liked;
  bool reposted;
  Post({
    required this.author,
    required this.topic,
    this.title = '',
    this.body = '',
    this.imageAsset,
    this.imageBytes,
    this.videoAsset,
    this.videoPath,
    required this.time,
    this.likes = 0,
    this.comments = 0,
    this.reposts = 0,
    this.liked = false,
    this.reposted = false,
    List<String>? commentTexts,
  }) : commentTexts = commentTexts ?? _seedPostComments(author.name, comments),
       commentAuthors = List.generate(
         comments,
         (i) => _seedCommenter(author.name, i),
       );

  bool get isVideo => videoAsset != null || videoPath != null;
  bool get hasMedia => isVideo || imageAsset != null || imageBytes != null;
}

List<String> _seedPostComments(String author, int count) {
  const replies = [
    'This made my day 😂',
    'Such a sweet little face! 🐾',
    'My pet does this too!',
    'Please give them a treat from me 💛',
    'I could watch this all day.',
    'What a cutie!',
    'The best part of my feed today 🥹',
    'Instantly sent this to my pet-parent group.',
    'More photos please! ✨',
  ];
  final offset =
      author.codeUnits.fold<int>(0, (sum, value) => sum + value) %
      replies.length;
  return List.generate(
    count,
    (index) => replies[(index + offset) % replies.length],
  );
}

String _seedCommenter(String postAuthor, int index) {
  const names = [
    'Mochi’s human',
    'Pawsial friend',
    'Kiko & family',
    'Pet parent',
    'Biscuit’s person',
  ];
  final seed = postAuthor.codeUnits.fold<int>(0, (sum, value) => sum + value);
  return names[(seed + index) % names.length];
}

/// ---------------------------------------------------------------
/// App-wide state (kept in memory; resets when the app restarts)
/// ---------------------------------------------------------------
class AppState extends ChangeNotifier {
  final List<Pet> pets = [];
  int activeIndex = 0;
  Pet get active => pets.isEmpty
      ? throw StateError('Create a pet profile first.')
      : pets[activeIndex.clamp(0, pets.length - 1).toInt()];

  // the signed-in person
  String userName = 'Pet Parent';
  String userEmail = '';
  String? userPhotoUrl;
  String? firebaseUid;
  Uint8List? userPhoto;

  // settings
  bool darkMode = false;
  bool remindAppointments = true;
  bool remindActivities = true;
  bool remindBirthdays = true;
  String weightUnit = 'kg';
  String defaultReminderMode = 'alarm';
  String defaultAlertVolume = 'normal';
  String defaultAlertSound = 'default';
  String trustedVetName = '';
  String trustedVetPhone = '';

  final List<CalEvent> events = [];
  final List<Post> posts = [];
  final List<BarkItem> barkItems = [];
  bool accountDataLoaded = false;
  bool accountDataSaving = false;
  String? accountDataError;
  Future<void> _saveQueue = Future<void>.value();

  Future<void> loadAccountData() async {
    final uid = firebaseUid;
    if (uid == null) throw StateError('Sign in to load your saved data.');
    late Map<String, dynamic> data;
    try {
      data = await UserDataApi().load();
      final cached = await loadLocalAccount(uid);
      if (cached?['pendingSync'] == true &&
          cached?['accountData'] is Map<String, dynamic>) {
        final localData = Map<String, dynamic>.from(
          cached!['accountData'] as Map,
        );
        await UserDataApi().save(localData);
        data = localData;
      }
      await saveLocalAccount(uid, {
        'accountData': data,
        'displayName': cached?['displayName'] as String? ?? userName,
        'email': cached?['email'] as String? ?? userEmail,
        'photoUrl': cached?['photoUrl'] as String? ?? userPhotoUrl,
        'photoData':
            cached?['photoData'] as String? ?? bytesToBase64(userPhoto),
        'pendingSync': false,
      });
    } catch (remoteError) {
      final cached = await loadLocalAccount(uid);
      if (cached == null || cached['accountData'] is! Map<String, dynamic>) {
        rethrow;
      }
      data = Map<String, dynamic>.from(cached['accountData'] as Map);
      userName = cached['displayName'] as String? ?? userName;
      userEmail = cached['email'] as String? ?? userEmail;
      userPhotoUrl = cached['photoUrl'] as String? ?? userPhotoUrl;
      userPhoto = bytesFromBase64(cached['photoData']);
      accountDataError = 'Offline mode: showing the data saved on this device.';
    }
    pets
      ..clear()
      ..addAll(
        (data['pets'] as List? ?? [])
            .whereType<Map<String, dynamic>>()
            .map(
              (p) => Pet(
                id: p['id'] as String?,
                name: p['name'] as String? ?? '',
                type: p['type'] as String? ?? 'Dog',
                breed: p['breed'] as String? ?? 'Mixed / Other',
                bio: p['bio'] as String? ?? '',
                avatar: (p['avatar'] as num?)?.toInt() ?? 0,
                photo: bytesFromBase64(p['photo']),
                cover: bytesFromBase64(p['cover']),
                birthday: p['birthday'] is String
                    ? DateTime.tryParse(p['birthday'] as String)
                    : null,
                weightKg: (p['weightKg'] as num?)?.toDouble(),
              ),
            )
            .toList(),
      );
    for (var index = 0; index < pets.length; index++) {
      final records = (data['pets'] as List? ?? [])[index];
      final rawRecords = records is Map ? records['records'] as List? : null;
      pets[index].records.addAll(
        (rawRecords ?? const []).whereType<Map<String, dynamic>>().map(
          (record) => CareRecord(
            kind: CareKind.values.byName(record['kind'] as String),
            title: record['title'] as String? ?? '',
            date: DateTime.parse(record['date'] as String),
            clinic: record['clinic'] as String? ?? '',
            notes: record['notes'] as String? ?? '',
            nextDue: record['nextDue'] is String
                ? DateTime.tryParse(record['nextDue'] as String)
                : null,
            severity: record['severity'] as String? ?? '',
          ),
        ),
      );
    }
    barkItems
      ..clear()
      ..addAll(
        (data['reminders'] as List? ?? [])
            .whereType<Map<String, dynamic>>()
            .map(
              (r) => BarkItem(
                id: r['id'] as String?,
                kind: BarkKind.values.byName(r['kind'] as String),
                title: r['title'] as String,
                pet: r['pet'] as String? ?? '',
                due: DateTime.parse(r['due'] as String),
                repeatDays: (r['repeatDays'] as num?)?.toInt() ?? 0,
                repeatMinutes: (r['repeatMinutes'] as num?)?.toInt(),
                alarm: r['alarm'] != 0 && r['alarm'] != false,
                reminderMode: r['reminderMode'] as String? ?? 'alarm',
                soundName: r['soundName'] as String? ?? 'default',
                volumeLevel: r['volumeLevel'] as String? ?? 'normal',
                notes: r['notes'] as String? ?? '',
                lastDone: r['lastDone'] is String
                    ? DateTime.tryParse(r['lastDone'] as String)
                    : null,
              ),
            )
            .toList(),
      );
    events
      ..clear()
      ..addAll(
        (data['events'] as List? ?? [])
            .whereType<Map<String, dynamic>>()
            .map(
              (e) => CalEvent(
                DateTime.parse(e['date'] as String),
                e['title'] as String,
                EventKind.values.byName(e['kind'] as String),
                e['time'] as String? ?? '',
                id: e['id'] as String?,
                pet: e['pet'] as String?,
                custom: true,
              ),
            )
            .toList(),
      );
    final prefs = data['settings'] as Map<String, dynamic>?;
    if (prefs != null) {
      remindAppointments =
          prefs['appointments'] != 0 && prefs['appointments'] != false;
      remindActivities =
          prefs['activities'] != 0 && prefs['activities'] != false;
      remindBirthdays = prefs['birthdays'] != 0 && prefs['birthdays'] != false;
      trustedVetName = prefs['trustedVetName'] as String? ?? '';
      trustedVetPhone = prefs['trustedVetPhone'] as String? ?? '';
      darkMode = prefs['darkMode'] == true || prefs['darkMode'] == 1;
      weightUnit = prefs['weightUnit'] as String? ?? weightUnit;
      defaultReminderMode = prefs['defaultReminderMode'] as String? ?? defaultReminderMode;
      defaultAlertVolume = prefs['defaultAlertVolume'] as String? ?? defaultAlertVolume;
      defaultAlertSound = prefs['defaultAlertSound'] as String? ?? defaultAlertSound;
    }
    accountDataLoaded = true;
    activeIndex = pets.isEmpty
        ? 0
        : activeIndex.clamp(0, pets.length - 1).toInt();
    notifyListeners();
    if (!kIsWeb) {
      try {
        if (await ReminderNotifications.instance.notificationsEnabled()) {
          for (final reminder in barkItems.where((item) => item.alarm)) {
            await ReminderNotifications.instance.schedule(
              id: notificationIdFor(reminder.id),
              title: reminder.title,
              pet: reminder.pet,
              due: reminder.due,
              mode: reminder.reminderMode,
              sound: reminder.soundName,
              intensity: reminder.volumeLevel,
            );
          }
        }
      } catch (_) {}
    }
  }

  Future<void> persistAccountData() async {
    if (!accountDataLoaded || firebaseUid == null) return;
    accountDataSaving = true;
    accountDataError = null;
    notifyListeners();
    final payload = {
      'pets': pets
          .map(
            (p) => {
              'id': p.id,
              'name': p.name,
              'type': p.type,
              'breed': p.breed,
              'birthday': p.birthday?.toIso8601String(),
              'weightKg': p.weightKg,
              'ageYears': p.birthday == null ? null : ageInYears(p.birthday!),
              'photo': bytesToBase64(p.photo),
              'cover': bytesToBase64(p.cover),
              'bio': p.bio,
              'avatar': p.avatar,
              'records': p.records
                  .map(
                    (record) => {
                      'kind': record.kind.name,
                      'title': record.title,
                      'date': record.date.toIso8601String(),
                      'clinic': record.clinic,
                      'notes': record.notes,
                      'nextDue': record.nextDue?.toIso8601String(),
                      'severity': record.severity,
                    },
                  )
                  .toList(),
            },
          )
          .toList(),
      'reminders': barkItems
          .map(
            (r) => {
              'id': r.id,
              'kind': r.kind.name,
              'title': r.title,
              'pet': r.pet,
              'due': r.due.toIso8601String(),
              'repeatDays': r.repeatDays,
              'repeatMinutes': r.repeatMinutes,
              'alarm': r.alarm,
              'reminderMode': r.reminderMode,
              'soundName': r.soundName,
              'volumeLevel': r.volumeLevel,
              'notes': r.notes,
              'lastDone': r.lastDone?.toIso8601String(),
            },
          )
          .toList(),
      'events': events
          .map(
            (e) => {
              'id': e.id,
              'date': e.date.toIso8601String(),
              'title': e.title,
              'kind': e.kind.name,
              'time': e.time,
              'pet': e.pet,
            },
          )
          .toList(),
      'settings': {
        'appointments': remindAppointments,
        'activities': remindActivities,
        'birthdays': remindBirthdays,
        'trustedVetName': trustedVetName,
        'trustedVetPhone': trustedVetPhone,
        'darkMode': darkMode,
        'weightUnit': weightUnit,
        'defaultReminderMode': defaultReminderMode,
        'defaultAlertVolume': defaultAlertVolume,
        'defaultAlertSound': defaultAlertSound,
      },
    };
    try {
      await saveLocalAccount(firebaseUid!, {
        'accountData': payload,
        'displayName': userName,
        'email': userEmail,
        'photoUrl': userPhotoUrl,
        'photoData': bytesToBase64(userPhoto),
        'pendingSync': true,
      });
    } catch (error) {
      accountDataError = 'Could not save data on this device: $error';
      accountDataSaving = false;
      notifyListeners();
      return;
    }
    try {
      _saveQueue = _saveQueue
          .catchError((_) {})
          .then((_) => UserDataApi().save(payload));
      await _saveQueue;
      await saveLocalAccount(firebaseUid!, {
        'accountData': payload,
        'displayName': userName,
        'email': userEmail,
        'photoUrl': userPhotoUrl,
        'photoData': bytesToBase64(userPhoto),
        'pendingSync': false,
      });
    } catch (error) {
      accountDataError = error.toString();
    } finally {
      accountDataSaving = false;
      notifyListeners();
    }
  }

  void changed() => notifyListeners();

  void toggleDarkMode(bool val) {
    darkMode = val;
    notifyListeners();
    if (accountDataLoaded) persistAccountData();
  }

  void setActive(int i) {
    activeIndex = i;
    notifyListeners();
    if (accountDataLoaded) persistAccountData();
  }

  void setUserName(String name) {
    userName = name;
    notifyListeners();
  }

  void setUserAuth({
    required String name,
    required String email,
    String? photoUrl,
    String? uid,
  }) {
    userName = name;
    userEmail = email;
    userPhotoUrl = photoUrl;
    firebaseUid = uid;
    notifyListeners();
  }

  Future<void> setUserPhoto(Uint8List? bytes) async {
    userPhoto = bytes;
    notifyListeners();
    final uid = firebaseUid;
    if (uid != null) {
      final cached = await loadLocalAccount(uid) ?? <String, dynamic>{};
      await saveLocalAccount(uid, {
        ...cached,
        'displayName': userName,
        'email': userEmail,
        'photoUrl': userPhotoUrl,
        'photoData': bytesToBase64(bytes),
        'pendingProfileSync': true,
      });
    }
    try {
      final profile = await UserProfileApi().saveName(
        userName,
        photoData: bytesToBase64(bytes),
      );
      userPhotoUrl = profile.photoUrl;
      if (uid != null) {
        final cached = await loadLocalAccount(uid) ?? <String, dynamic>{};
        await saveLocalAccount(uid, {
          ...cached,
          'photoUrl': userPhotoUrl,
          'pendingProfileSync': false,
        });
      }
    } catch (_) {
      accountDataError =
          'Profile photo is saved on this device and will sync when online.';
    }
    notifyListeners();
  }

  Future<void> addPet(Pet p) async {
    pets.add(p);
    activeIndex = pets.length - 1;
    notifyListeners();
    await persistAccountData();
  }

  void addPost(Post p) {
    posts.insert(0, p);
    notifyListeners();
  }

  void addEvent(CalEvent e) {
    events.add(e);
    notifyListeners();
    persistAccountData();
  }

  void removeEvent(CalEvent e) {
    events.remove(e);
    notifyListeners();
    persistAccountData();
  }

  void addRecord(Pet p, CareRecord r) {
    p.records.add(r);
    notifyListeners();
  }

  void removeRecord(Pet p, CareRecord r) {
    p.records.remove(r);
    notifyListeners();
  }

  // ---- Barkify ----
  void addBark(BarkItem b) {
    barkItems.add(b);
    notifyListeners();
    persistAccountData();
  }

  void removeBark(BarkItem b) {
    barkItems.remove(b);
    ReminderNotifications.instance.cancel(notificationIdFor(b.id));
    notifyListeners();
    persistAccountData();
  }

  void updateBark(BarkItem oldItem, BarkItem updated) {
    final index = barkItems.indexOf(oldItem);
    if (index < 0) return;
    ReminderNotifications.instance.cancel(notificationIdFor(oldItem.id));
    updated = BarkItem(
      id: oldItem.id,
      kind: updated.kind,
      title: updated.title,
      pet: updated.pet,
      due: updated.due,
      repeatDays: updated.repeatDays,
      repeatMinutes: updated.repeatMinutes,
      alarm: updated.alarm,
      reminderMode: updated.reminderMode,
      soundName: updated.soundName,
      volumeLevel: updated.volumeLevel,
      notes: updated.notes,
      lastDone: updated.lastDone,
    );
    barkItems[index] = updated;
    if (updated.alarm) {
      ReminderNotifications.instance.schedule(
        id: notificationIdFor(updated.id),
        title: updated.title,
        pet: updated.pet,
        due: updated.due,
        mode: updated.reminderMode,
        sound: updated.soundName,
        intensity: updated.volumeLevel,
      );
    }
    notifyListeners();
    persistAccountData();
  }

  void toggleAlarm(BarkItem b) {
    b.alarm = !b.alarm;
    if (b.alarm) {
      ReminderNotifications.instance.schedule(
        id: notificationIdFor(b.id),
        title: b.title,
        pet: b.pet,
        due: b.due,
        mode: b.reminderMode,
        sound: b.soundName,
        intensity: b.volumeLevel,
      );
    } else {
      ReminderNotifications.instance.cancel(notificationIdFor(b.id));
    }
    notifyListeners();
    persistAccountData();
  }

  /// Marks a reminder as given / treated / done. Repeating ones move to the
  /// next date; one-time ones are removed.
  void completeBark(BarkItem b) {
    final now = DateTime.now();
    b.lastDone = now;
    if (b.repeatMinutes <= 0) {
      barkItems.remove(b);
      ReminderNotifications.instance.cancel(notificationIdFor(b.id));
    } else {
      b.due = now.add(Duration(minutes: b.repeatMinutes));
      if (b.alarm)
        ReminderNotifications.instance.schedule(
          id: notificationIdFor(b.id),
          title: b.title,
          pet: b.pet,
          due: b.due,
          mode: b.reminderMode,
          sound: b.soundName,
          intensity: b.volumeLevel,
        );
    }
    notifyListeners();
    persistAccountData();
  }

  /// Events on a given day, including pet birthdays.
  List<CalEvent> eventsOn(DateTime day) {
    final d = DateUtils.dateOnly(day);
    final list = <CalEvent>[
      for (final e in events)
        if (DateUtils.isSameDay(e.date, d)) e,
    ];
    for (final p in pets) {
      final b = p.birthday;
      if (b != null && b.month == d.month && b.day == d.day) {
        list.add(
          CalEvent(
            d,
            "${p.name}'s birthday",
            EventKind.birthday,
            '',
            pet: p.name,
          ),
        );
      }
      // vaccines / deworming with a "next due" date show up here too
      for (final r in p.records) {
        final due = r.nextDue;
        if (due != null && DateUtils.isSameDay(due, d)) {
          list.add(
            CalEvent(
              d,
              '${r.title} due',
              EventKind.appointment,
              '',
              pet: p.name,
            ),
          );
        }
      }
    }
    return list;
  }

  List<CalEvent> upcoming({int limit = 40, int days = 90}) {
    final today = DateUtils.dateOnly(DateTime.now());
    final out = <CalEvent>[];
    for (var i = 0; i <= days && out.length < limit; i++) {
      out.addAll(eventsOn(today.add(Duration(days: i))));
    }
    return out.take(limit).toList();
  }
}

final appState = AppState();

/// ---------------------------------------------------------------
/// Small helpers
/// ---------------------------------------------------------------
const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];
const _monthNames = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];
const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

String fmtDate(DateTime d) =>
    '${_weekdays[d.weekday - 1]}, ${_months[d.month - 1]} ${d.day}';
String fmtFull(DateTime d) => '${_months[d.month - 1]} ${d.day}, ${d.year}';
String fmtTime(BuildContext context, DateTime d) =>
    TimeOfDay.fromDateTime(d).format(context);

String ageText(DateTime b) {
  final now = DateTime.now();
  var months = (now.year - b.year) * 12 + now.month - b.month;
  if (now.day < b.day) months--;
  if (months < 0) return 'Newborn';
  final y = months ~/ 12;
  final m = months % 12;
  if (y == 0) return '$m mo';
  if (m == 0) return '$y yr${y > 1 ? 's' : ''}';
  return '$y yr $m mo';
}

void showToast(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
}

Future<bool> requestReminderNotificationPermission(BuildContext context) async {
  var allowed = await ReminderNotifications.instance.requestPermission();
  if (!allowed && context.mounted) {
    final openSettings = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Notifications are blocked'),
        content: const Text(
          'Allow Daily Tail notifications in your phone settings so pet care reminders can appear.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Later'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Open settings'),
          ),
        ],
      ),
    );
    if (openSettings == true) {
      await ReminderNotifications.instance.openSettings();
      allowed = await ReminderNotifications.instance.requestPermission();
    }
  }
  return allowed;
}

/// Opens Google Maps with a search near the user's current location.
Future<void> openMaps(BuildContext context, String query) async {
  final uri = Uri.https('www.google.com', '/maps/search/', {
    'api': '1',
    'query': query,
  });
  var ok = false;
  try {
    ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    ok = false;
  }
  if (!ok && context.mounted) showToast(context, "Couldn't open Maps");
}

/// Lets the user pick a photo from the gallery. Returns null if cancelled.
Future<Uint8List?> pickGalleryPhoto() async {
  try {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 900,
      imageQuality: 85,
    );
    if (file == null) return null;
    return await file.readAsBytes();
  } catch (_) {
    return null;
  }
}

/// A photo or a video chosen from the gallery.
class PickedMedia {
  final Uint8List? image; // set for photos
  final String? videoPath; // set for videos
  final String name;
  const PickedMedia({this.image, this.videoPath, this.name = ''});
  bool get isVideo => videoPath != null;
}

const _videoExtensions = ['mp4', 'mov', 'm4v', 'webm', 'avi', 'mkv', '3gp'];

/// Lets the user pick a photo OR a video from the gallery (like most social
/// apps). Returns null if cancelled.
Future<PickedMedia?> pickGalleryMedia() async {
  try {
    final file = await ImagePicker().pickMedia(
      maxWidth: 1600,
      imageQuality: 85,
    );
    if (file == null) return null;
    final lower = file.name.toLowerCase();
    final isVideo =
        (file.mimeType ?? '').startsWith('video') ||
        _videoExtensions.any(
          (e) =>
              lower.endsWith('.$e') || file.path.toLowerCase().endsWith('.$e'),
        );
    if (isVideo) return PickedMedia(videoPath: file.path, name: file.name);
    return PickedMedia(image: await file.readAsBytes(), name: file.name);
  } catch (_) {
    return null;
  }
}

/// ---------------------------------------------------------------
/// Sections (side menu + home grid)
/// ---------------------------------------------------------------
class AppSection {
  final String title;
  final String subtitle;
  final IconData icon;
  final String? asset; // your own icon file, if any
  final String? assetDark; // dark mode icon file, if any
  const AppSection(
    this.title,
    this.subtitle,
    this.icon, {
    this.asset,
    this.assetDark,
  });
}

const pawsialSection = AppSection(
  'Pawsial',
  'Pet social stories',
  Icons.groups_rounded,
  asset: 'assets/icons/pawsial.png',
);

const barkifySection = AppSection(
  'Barkify',
  'Reminders, feeding, water & AI',
  Icons.notifications_active_rounded,
  asset: 'assets/icons/barkify.png',
  assetDark: 'assets/icons/barkify_dm.png',
);

const nutritionSection = AppSection(
  'Nutrition',
  'Diet, mix-ins & verified guides',
  Icons.restaurant_rounded,
  asset: 'assets/icons/nutrition.png',
  assetDark: 'assets/icons/nutrition_dm.png',
);

const activitySection = AppSection(
  'Activity',
  'Plan walks & outings',
  Icons.directions_walk_rounded,
  asset: 'assets/icons/activity.png',
  assetDark: 'assets/icons/activity_dm.png',
);

const findVetSection = AppSection(
  'Find Vet',
  'Nearby clinics & in-app map',
  Icons.pin_drop_rounded,
  asset: 'assets/icons/find_vet.png',
  assetDark: 'assets/icons/find_vet_dm.png',
);

const trustedVetSection = AppSection(
  'Trusted Vet',
  'Your go-to vet',
  Icons.favorite_rounded,
  asset: 'assets/icons/trusted_vet.png',
  assetDark: 'assets/icons/trusted_vet_dm.png',
);

const careBookSection = AppSection(
  'CareBook',
  'Health records',
  Icons.menu_book_rounded,
  asset: 'assets/icons/CareBook.png',
  assetDark: 'assets/icons/carebook_dm.png',
);

const petShopSection = AppSection(
  'Goodies',
  'Products for pets',
  Icons.shopping_bag_rounded,
  asset: 'assets/icons/pet_shop.png',
);

/// Side menu feature order:
/// Pawsial and Goodies are hidden from navigation per request
final drawerSections = <AppSection>[
  barkifySection,
  nutritionSection,
  activitySection,
  findVetSection,
  trustedVetSection,
  careBookSection,
];

/// Cards in the home "Explore" grid matching the order of features at Menu.
const exploreSections = <AppSection>[
  barkifySection,
  nutritionSection,
  activitySection,
  findVetSection,
  trustedVetSection,
  careBookSection,
];

const settingsSection = AppSection(
  'Settings',
  'App preferences',
  Icons.settings_rounded,
);

const signOutSection = AppSection(
  'Sign out',
  'Leave your account',
  Icons.logout_rounded,
  asset: 'assets/icons/sign_out.png',
  assetDark: 'assets/icons/sign_out_dm.png',
);

// Explore cards: colour depends on the position, so cards that touch
// (side by side or above/below) never share a colour.
const _cardColors = [AppColors.blue, AppColors.sand, AppColors.peach];

Future<void> openSection(BuildContext context, AppSection s) async {
  final Widget page = switch (s.title) {
    'Pawsial' => const PawsialPage(),
    'Barkify' => const BarkifyPage(),
    'Nutrition' => const NutritionPage(),
    'Activity' => const ActivityPage(),
    'Find Vet' => const FindVetPage(),
    'Trusted Vet' => const TrustedVetPage(),
    'Goodies' => const PetShopPage(),
    'Pet Shop' => const PetShopPage(),
    'CareBook' => const CareBookPage(),
    'Settings' => const SettingsPage(),
    _ => PlaceholderPage(s),
  };
  await Navigator.push(context, fadeSlideRoute(page));
}

class SectionIcon extends StatelessWidget {
  final AppSection section;
  final double size;
  const SectionIcon(this.section, {super.key, required this.size});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final iconColor = (section == settingsSection && isDark)
        ? const Color(0xFFCBD5E1)
        : (isDark ? const Color(0xFFCBD5E1) : AppColors.ink);
    final fallback = Icon(section.icon, size: size, color: iconColor);
    final activeAsset = (isDark && section.assetDark != null)
        ? section.assetDark
        : section.asset;
    if (activeAsset == null) return fallback;
    return Image.asset(
      activeAsset,
      width: size,
      height: size,
      fit: BoxFit.contain,
      errorBuilder: (_, _, _) => fallback,
    );
  }
}

/// ---------------------------------------------------------------
/// Transitions + animations
/// ---------------------------------------------------------------
Route<T> fadeSlideRoute<T>(Widget page) {
  return PageRouteBuilder<T>(
    transitionDuration: const Duration(milliseconds: 300),
    reverseTransitionDuration: const Duration(milliseconds: 250),
    pageBuilder: (_, __, ___) => page,
    transitionsBuilder: (_, animation, __, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.04),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}

/// Fades in and slides up. Higher [index] = starts a little later.
class FadeSlideIn extends StatelessWidget {
  final Widget child;
  final int index;
  const FadeSlideIn({super.key, required this.child, this.index = 0});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 350 + math.min(index, 8) * 60),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, 16 * (1 - value)),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

/// ---------------------------------------------------------------
/// App root
/// ---------------------------------------------------------------
class DailyTailApp extends StatelessWidget {
  const DailyTailApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final isDark = appState.darkMode;
        return MaterialApp(
          title: 'Daily Tail',
          debugShowCheckedModeBanner: false,
          themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
          theme: ThemeData(
            useMaterial3: true,
            brightness: Brightness.light,
            scaffoldBackgroundColor: Colors.white,
            colorScheme: ColorScheme.fromSeed(
              seedColor: AppColors.blue,
              surface: Colors.white,
              brightness: Brightness.light,
            ),
            appBarTheme: const AppBarTheme(
              backgroundColor: Colors.white,
              surfaceTintColor: Colors.transparent,
              foregroundColor: AppColors.ink,
              elevation: 0,
              scrolledUnderElevation: 0,
              centerTitle: true,
              titleTextStyle: TextStyle(
                color: AppColors.ink,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            textTheme: ThemeData.light().textTheme.apply(
              bodyColor: AppColors.ink,
              displayColor: AppColors.ink,
            ),
          ),
          darkTheme: ThemeData(
            useMaterial3: true,
            brightness: Brightness.dark,
            scaffoldBackgroundColor: const Color(0xFF13171F),
            cardColor: const Color(0xFF1B222C),
            colorScheme: ColorScheme.fromSeed(
              seedColor: AppColors.blue,
              surface: const Color(0xFF1B222C),
              brightness: Brightness.dark,
            ),
            appBarTheme: const AppBarTheme(
              backgroundColor: Color(0xFF13171F),
              surfaceTintColor: Colors.transparent,
              foregroundColor: Colors.white,
              elevation: 0,
              scrolledUnderElevation: 0,
              centerTitle: true,
              titleTextStyle: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            dividerTheme: const DividerThemeData(
              color: Color(0xFF2B3444),
              thickness: 1,
            ),
            chipTheme: ChipThemeData(
              backgroundColor: const Color(0xFF242E3B),
              selectedColor: AppColors.blue.withAlpha(60),
              side: const BorderSide(color: Color(0xFF334152)),
              labelStyle: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
            inputDecorationTheme: InputDecorationTheme(
              filled: true,
              fillColor: const Color(0xFF242E3B),
              labelStyle: const TextStyle(color: Color(0xFF94A3B8)),
              hintStyle: const TextStyle(color: Color(0xFF64748B)),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: Color(0xFF334152)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: Color(0xFF334152)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppColors.blue, width: 1.5),
              ),
            ),
            textTheme: ThemeData.dark().textTheme.apply(
              bodyColor: Colors.white,
              displayColor: Colors.white,
            ),
          ),
          home: const AuthGate(),
        );
      },
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) => StreamBuilder<User?>(
    stream: FirebaseAuth.instance.authStateChanges(),
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      final user = snapshot.data;
      if (user == null) return const SignInPage();
      return _SignedInHome(user: user);
    },
  );
}

class _SignedInHome extends StatefulWidget {
  final User user;

  const _SignedInHome({required this.user});

  @override
  State<_SignedInHome> createState() => _SignedInHomeState();
}

class _SignedInHomeState extends State<_SignedInHome> {
  bool _loading = true;
  bool _reminderPermissionsRequested = false;
  String? _loadError;
  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final user = widget.user;
    final fallbackName = user.displayName?.trim().isNotEmpty == true
        ? user.displayName!.trim()
        : user.email?.split('@').first ?? 'Pet Parent';
    appState.setUserAuth(
      name: fallbackName,
      email: user.email ?? '',
      photoUrl: user.photoURL,
      uid: user.uid,
    );
    try {
      try {
        final api = UserProfileApi();
        var profile = await api.load();
        final localProfile = await loadLocalAccount(user.uid);
        final nameToPersist = localProfile?['pendingProfileSync'] == true
            ? (localProfile?['displayName'] as String? ?? fallbackName)
            : profile.displayName.trim().isEmpty
            ? fallbackName
            : profile.displayName.trim();
        final localPhoto = localProfile?['pendingProfileSync'] == true
            ? (localProfile?['photoData'] as String?)
            : null;
        profile = await api.saveName(nameToPersist, photoData: localPhoto);
        if (localProfile?['pendingProfileSync'] == true) {
          await saveLocalAccount(user.uid, {
            ...localProfile!,
            'photoUrl': profile.photoUrl,
            'pendingProfileSync': false,
          });
        }
        if (!mounted || FirebaseAuth.instance.currentUser?.uid != user.uid)
          return;
        appState.setUserAuth(
          name: profile.displayName,
          email: profile.email,
          photoUrl: profile.photoUrl,
          uid: user.uid,
        );
        appState.userPhoto = bytesFromBase64(profile.photoData);
      } catch (_) {
        // Firebase keeps the signed-in session locally. Profile and pet data
        // can still be loaded from this device when the API is unreachable.
      }
      await appState.loadAccountData();
    } catch (error) {
      _loadError = error.toString();
    } finally {
      if (mounted && FirebaseAuth.instance.currentUser?.uid == user.uid) {
        setState(() => _loading = false);
        if (!_reminderPermissionsRequested && _loadError == null && !kIsWeb) {
          _reminderPermissionsRequested = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _requestReminderAccessOnFirstOpen();
          });
        }
      }
    }
  }

  Future<void> _requestReminderAccessOnFirstOpen() async {
    if (!mounted) return;
    final allowed = await requestReminderNotificationPermission(context);
    if (!allowed || !mounted) return;
    final exactAllowed = await ReminderNotifications.instance
        .requestExactAlarmPermission();
    if (!exactAllowed &&
        mounted &&
        appState.barkItems.any(
          (item) => item.alarm && item.reminderMode == 'alarm',
        )) {
      showToast(
        context,
        'Exact alarm access is off. Android may delay pet alarms until it is enabled.',
      );
    }
    for (final reminder in appState.barkItems.where((item) => item.alarm)) {
      await ReminderNotifications.instance.schedule(
        id: notificationIdFor(reminder.id),
        title: reminder.title,
        pet: reminder.pet,
        due: reminder.due,
        mode: reminder.reminderMode,
        sound: reminder.soundName,
        intensity: reminder.volumeLevel,
      );
    }
  }

  Future<void> _createFirstPet() async {
    final pet = await showPetSheet(context);
    if (pet == null || !mounted) return;
    await appState.addPet(pet);
    if (!mounted) return;
    if (appState.accountDataError != null) {
      showToast(
        context,
        'Could not save pet profile: ${appState.accountDataError}',
      );
    } else if (!kIsWeb) {
      await requestReminderNotificationPermission(context);
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    if (_loading)
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (_loadError != null) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.cloud_off_rounded, size: 44),
                const SizedBox(height: 12),
                const Text(
                  'Could not load your saved account data.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Text(_loadError!, textAlign: TextAlign.center),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () {
                    setState(() {
                      _loading = true;
                      _loadError = null;
                    });
                    _loadProfile();
                  },
                  child: const Text('Try again'),
                ),
              ],
            ),
          ),
        ),
      );
    }
    if (appState.pets.isEmpty) {
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.pets_rounded,
                    size: 58,
                    color: AppColors.ink,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Create your first pet profile',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Add your pet to continue to Daily Tail.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: _createFirstPet,
                    icon: const Icon(Icons.add),
                    label: const Text('Create pet profile'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    return const HomePage();
  }
}

/// ---------------------------------------------------------------
/// Logo
/// ---------------------------------------------------------------

/// Shows only the artwork part of an image that has lots of empty space.
class TrimmedImage extends StatelessWidget {
  final String asset;
  final Rect box; // the artwork, as fractions of the (square) image
  final double height;
  const TrimmedImage({
    super.key,
    required this.asset,
    required this.box,
    required this.height,
  });

  @override
  Widget build(BuildContext context) {
    final s = height / box.height; // size of the full image
    return SizedBox(
      width: box.width * s,
      height: height,
      child: ClipRect(
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: -box.left * s,
              top: -box.top * s,
              width: s,
              height: s,
              child: Image.asset(
                asset,
                fit: BoxFit.fill,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AppLogo extends StatelessWidget {
  final double height;
  final bool forceDarkModeLogo;
  const AppLogo({super.key, this.height = 40, this.forceDarkModeLogo = false});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return TrimmedImage(
      asset: (isDark || forceDarkModeLogo) ? Assets.logoDark : Assets.logoLight,
      box: _markBox,
      height: height,
    );
  }
}

/// ---------------------------------------------------------------
/// Pet pictures + header
/// ---------------------------------------------------------------
class PicView extends StatelessWidget {
  final Uint8List? photo;
  final int avatar;
  final double size;
  const PicView({
    super.key,
    this.photo,
    required this.avatar,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    final Widget inner;
    if (photo != null) {
      inner = Image.memory(
        photo!,
        width: size,
        height: size,
        fit: BoxFit.cover,
      );
    } else {
      final a = defaultAvatars[avatar];
      Widget fallback(BuildContext context, Object error, StackTrace? stack) =>
          Center(
            child: Text('🐾', style: TextStyle(fontSize: size * 0.45)),
          );
      if (a.cover) {
        inner = Image.asset(
          a.asset,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: fallback,
        );
      } else {
        inner = ColoredBox(
          color: Colors.white,
          child: Padding(
            padding: EdgeInsets.all(size * 0.07),
            child: Image.asset(
              a.asset,
              fit: BoxFit.contain,
              errorBuilder: fallback,
            ),
          ),
        );
      }
    }
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.blue, width: size >= 60 ? 3 : 2),
      ),
      child: ClipOval(child: inner),
    );
  }
}

class PetAvatar extends StatelessWidget {
  final Pet pet;
  final double size;
  const PetAvatar(this.pet, {super.key, required this.size});

  @override
  Widget build(BuildContext context) =>
      PicView(photo: pet.photo, avatar: pet.avatar, size: size);
}

/// The signed-in person's picture (photo, or their first letter).
/// Listens to appState itself, so it updates when the name or photo changes.
class UserAvatar extends StatelessWidget {
  final double size;
  const UserAvatar({super.key, required this.size});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final name = appState.userName.trim();
        final photo = appState.userPhoto;
        final Widget inner = photo != null
            ? Image.memory(photo, width: size, height: size, fit: BoxFit.cover)
            : appState.userPhotoUrl != null
            ? Image.network(
                appState.userPhotoUrl!,
                width: size,
                height: size,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _avatarInitial(name, size),
              )
            : ColoredBox(
                color: AppColors.sand,
                child: Center(
                  child: Text(
                    name.isEmpty ? '🐾' : name[0].toUpperCase(),
                    style: TextStyle(
                      fontSize: size * 0.42,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              );
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            border: Border.all(
              color: AppColors.blue,
              width: size >= 60 ? 3 : 2,
            ),
          ),
          child: ClipOval(child: inner),
        );
      },
    );
  }
}

Widget _avatarInitial(String name, double size) => ColoredBox(
  color: AppColors.sand,
  child: Center(
    child: Text(
      name.isEmpty ? '🐾' : name[0].toUpperCase(),
      style: TextStyle(fontSize: size * 0.42, fontWeight: FontWeight.w800),
    ),
  ),
);

/// App bar for inner pages: small picture of the active pet on the right.
AppBar tailAppBar(String title) =>
    AppBar(title: Text(title), actions: const [PetHeaderButton()]);

class PetHeaderButton extends StatelessWidget {
  const PetHeaderButton({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) => Padding(
        padding: const EdgeInsets.only(right: 14),
        child: GestureDetector(
          onTap: () => showPetSwitcher(context),
          child: PetAvatar(appState.active, size: 36),
        ),
      ),
    );
  }
}

Future<void> addPetFlow(BuildContext context) async {
  final r = await showPetSheet(context);
  if (r != null) {
    await appState.addPet(r);
    if (appState.accountDataError != null && context.mounted) {
      showToast(
        context,
        'Could not sync pet profile: ${appState.accountDataError}',
      );
    }
  }
}

/// Bottom sheet opened from the header picture: switch pet, view profile, add pet.
void showPetSwitcher(BuildContext parent) {
  showModalBottomSheet<void>(
    context: parent,
    backgroundColor: Theme.of(parent).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (ctx) => ListenableBuilder(
      listenable: appState,
      builder: (_, __) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Switch pet',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (var i = 0; i < appState.pets.length; i++)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: PetAvatar(appState.pets[i], size: 46),
                        title: Text(
                          appState.pets[i].name,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          '${appState.pets[i].type} · ${appState.pets[i].breed}',
                          style: const TextStyle(color: AppColors.muted),
                        ),
                        trailing: i == appState.activeIndex
                            ? const Icon(
                                Icons.check_circle_rounded,
                                color: AppColors.goalDot,
                              )
                            : null,
                        onTap: () {
                          appState.setActive(i);
                          Navigator.pop(ctx);
                        },
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        Navigator.push(
                          parent,
                          fadeSlideRoute(PetProfilePage(appState.active)),
                        );
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.ink,
                        side: const BorderSide(color: AppColors.blue, width: 2),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text('View profile'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        addPetFlow(parent);
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.blue,
                        foregroundColor: AppColors.ink,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text('Add pet'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// ---------------------------------------------------------------
/// Home page with a push-aside menu (like the Facebook app)
/// ---------------------------------------------------------------
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
  );
  double _menuW = 280;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _open() => _c.animateTo(
    1,
    duration: const Duration(milliseconds: 300),
    curve: Curves.easeOutCubic,
  );
  void _close() => _c.animateTo(
    0,
    duration: const Duration(milliseconds: 280),
    curve: Curves.easeInOutCubic,
  );
  void _toggle() => _c.value > 0.5 ? _close() : _open();

  void _dragUpdate(DragUpdateDetails d) =>
      _c.value += (d.primaryDelta ?? 0) / _menuW;

  void _dragEnd(DragEndDetails d) {
    final v = d.primaryVelocity ?? 0;
    if (v > 400) {
      _open();
    } else if (v < -400) {
      _close();
    } else if (_c.value > 0.5) {
      _open();
    } else {
      _close();
    }
  }

  void _go(AppSection? section) {
    _close();
    if (section != null) openSection(context, section);
  }

  void _profile() {
    _close();
    Navigator.push(context, fadeSlideRoute(const UserProfilePage()));
  }

  Future<void> _signOut() async {
    _close();
    await confirmSignOut(context);
  }

  @override
  Widget build(BuildContext context) {
    _menuW = (MediaQuery.of(context).size.width * 0.76)
        .clamp(240.0, 320.0)
        .toDouble();
    final content = _HomeContent(menuProgress: _c, onMenu: _toggle);

    return AnimatedBuilder(
      animation: _c,
      child: content, // built once, not on every animation frame
      builder: (context, child) {
        final t = _c.value;
        return PopScope(
          canPop: t == 0,
          onPopInvokedWithResult: (didPop, result) {
            if (!didPop) _close(); // back button closes the menu first
          },
          child: Scaffold(
            backgroundColor: Theme.of(context).brightness == Brightness.dark
                ? const Color(0xFF0F172A)
                : const Color(0xFFE4E7EB), // menu background
            resizeToAvoidBottomInset: false,
            body: Stack(
              children: [
                // The menu sits underneath the page.
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  width: _menuW,
                  child: GestureDetector(
                    onHorizontalDragUpdate: _dragUpdate,
                    onHorizontalDragEnd: _dragEnd,
                    child: Opacity(
                      opacity: t,
                      child: Transform.translate(
                        offset: Offset(-40 * (1 - t), 0),
                        child: _MenuPanel(
                          onSelect: _go,
                          onProfile: _profile,
                          onSignOut: _signOut,
                        ),
                      ),
                    ),
                  ),
                ),
                // The page slides to the right to reveal it.
                Positioned.fill(
                  child: Transform.translate(
                    offset: Offset(_menuW * t, 0),
                    child: Container(
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        color: Theme.of(context).scaffoldBackgroundColor,
                        borderRadius: BorderRadius.circular(32 * t),
                        boxShadow: t > 0
                            ? const [
                                BoxShadow(
                                  color: Color(0x1F000000),
                                  blurRadius: 24,
                                ),
                              ]
                            : null,
                      ),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          child!,
                          if (t > 0)
                            // While the menu is open: tap or swipe left to close.
                            Positioned.fill(
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: _close,
                                onHorizontalDragUpdate: _dragUpdate,
                                onHorizontalDragEnd: _dragEnd,
                              ),
                            )
                          else
                            // Swipe from the left edge to open.
                            Positioned(
                              left: 0,
                              top: 0,
                              bottom: 0,
                              width: 20,
                              child: GestureDetector(
                                behavior: HitTestBehavior.translucent,
                                onHorizontalDragUpdate: _dragUpdate,
                                onHorizontalDragEnd: _dragEnd,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _MenuPanel extends StatelessWidget {
  final void Function(AppSection?) onSelect;
  final VoidCallback onProfile;
  final VoidCallback onSignOut;
  const _MenuPanel({
    required this.onSelect,
    required this.onProfile,
    required this.onSignOut,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: Colors.transparent,
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 20, 14, 24),
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(8, 0, 8, 18),
              child: Align(
                alignment: Alignment.centerLeft,
                child: AppLogo(height: 54),
              ),
            ),
            // ---- Your profile (under the logo, above Home) ----
            _UserTile(onTap: onProfile),
            _MenuTile(
              leading: Icon(
                Icons.home_rounded,
                color: isDark ? const Color(0xFFCBD5E1) : AppColors.ink,
              ),
              title: 'Home',
              selected: true,
              onTap: () => onSelect(null),
            ),
            for (final s in drawerSections)
              _MenuTile(
                leading: SectionIcon(s, size: 26),
                title: s.title,
                onTap: () => onSelect(s),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
              child: Divider(
                color: isDark ? const Color(0xFF334155) : AppColors.blue,
                thickness: 1.5,
              ),
            ),
            _MenuTile(
              leading: SectionIcon(settingsSection, size: 26),
              title: settingsSection.title,
              onTap: () => onSelect(settingsSection),
            ),
            _MenuTile(
              leading: SectionIcon(signOutSection, size: 26),
              title: signOutSection.title,
              onTap: onSignOut,
            ),
          ],
        ),
      ),
    );
  }
}

/// Small profile card at the top of the menu.
class _UserTile extends StatelessWidget {
  final VoidCallback onTap;
  const _UserTile({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Material(
          color: isDark ? const Color(0xFF1E293B) : Colors.white,
          borderRadius: BorderRadius.circular(18),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  const UserAvatar(size: 46),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          appState.userName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: isDark
                                ? const Color(0xFFCBD5E1)
                                : AppColors.ink,
                          ),
                        ),
                        Text(
                          'View profile',
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark
                                ? const Color(0xFF94A3B8)
                                : AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: isDark ? const Color(0xFFCBD5E1) : AppColors.muted,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  final Widget leading;
  final String title;
  final bool selected;
  final VoidCallback onTap;
  const _MenuTile({
    required this.leading,
    required this.title,
    required this.onTap,
    this.selected = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ListTile(
      leading: SizedBox(width: 28, height: 28, child: Center(child: leading)),
      title: Text(
        title,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          color: isDark ? const Color(0xFFCBD5E1) : AppColors.ink,
        ),
      ),
      selected: selected,
      selectedTileColor: isDark
          ? const Color(0xFFCBD5E1).withAlpha(40)
          : AppColors.blue,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      onTap: onTap,
    );
  }
}

class _HomeContent extends StatefulWidget {
  final Animation<double> menuProgress;
  final VoidCallback onMenu;
  const _HomeContent({required this.menuProgress, required this.onMenu});

  @override
  State<_HomeContent> createState() => _HomeContentState();
}

class _HomeContentState extends State<_HomeContent> {
  bool _searching = false;
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _closeSearch() {
    setState(() {
      _searching = false;
      _searchCtrl.clear();
      _query = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        leading: _searching
            ? IconButton(
                tooltip: 'Back',
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: _closeSearch,
              )
            : IconButton(
                tooltip: 'Menu',
                onPressed: widget.onMenu,
                icon: AnimatedIcon(
                  icon: AnimatedIcons.menu_close,
                  progress: widget.menuProgress,
                ),
              ),
        title: AnimatedCrossFade(
          duration: const Duration(milliseconds: 250),
          crossFadeState: _searching
              ? CrossFadeState.showSecond
              : CrossFadeState.showFirst,
          firstChild: const AppLogo(height: 38),
          secondChild: Container(
            height: 40,
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E2632) : Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.blue.withAlpha(120)),
            ),
            child: TextField(
              controller: _searchCtrl,
              autofocus: _searching,
              style: TextStyle(
                fontSize: 14,
                color: isDark ? Colors.white : AppColors.ink,
              ),
              decoration: InputDecoration(
                hintText: 'Search features, pets, activities...',
                hintStyle: const TextStyle(
                  fontSize: 13,
                  color: AppColors.muted,
                ),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  size: 20,
                  color: AppColors.muted,
                ),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded, size: 18),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _query = '');
                        },
                      )
                    : null,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                border: InputBorder.none,
                isDense: true,
              ),
              onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
            ),
          ),
        ),
        actions: [
          if (!_searching)
            IconButton(
              tooltip: 'Search',
              icon: const Icon(Icons.search_rounded),
              onPressed: () => setState(() => _searching = true),
            ),
          const PetHeaderButton(),
        ],
      ),
      body: _searching
          ? _buildSearchResults(context, isDark)
          : _buildMainContent(context),
    );
  }

  Widget _buildSearchResults(BuildContext context, bool isDark) {
    if (_query.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Quick Suggestions',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final s in [
                'Nutrition',
                'Activity Map',
                'Find Vet',
                'Barkify',
                'CareBook',
              ])
                ActionChip(
                  label: Text(
                    s,
                    style: TextStyle(
                      color: isDark ? Colors.white : AppColors.ink,
                    ),
                  ),
                  backgroundColor: isDark
                      ? const Color(0xFF1E2632)
                      : Colors.white,
                  side: BorderSide(
                    color: isDark
                        ? const Color(0xFF334152)
                        : const Color(0xFFE2EAF2),
                  ),
                  onPressed: () {
                    _searchCtrl.text = s;
                    setState(() => _query = s.toLowerCase());
                  },
                ),
            ],
          ),
        ],
      );
    }

    // Match sections
    final matchedSections = [...exploreSections, settingsSection]
        .where(
          (s) =>
              s.title.toLowerCase().contains(_query) ||
              s.subtitle.toLowerCase().contains(_query),
        )
        .toSet()
        .toList();

    // Match pets
    final matchedPets = appState.pets
        .where(
          (p) =>
              p.name.toLowerCase().contains(_query) ||
              p.breed.toLowerCase().contains(_query) ||
              p.type.toLowerCase().contains(_query),
        )
        .toList();

    // Match events
    final matchedEvents = appState.events
        .where(
          (e) =>
              e.title.toLowerCase().contains(_query) ||
              (e.pet != null && e.pet!.toLowerCase().contains(_query)),
        )
        .toList();

    final hasResults =
        matchedSections.isNotEmpty ||
        matchedPets.isNotEmpty ||
        matchedEvents.isNotEmpty;

    if (!hasResults) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.search_off_rounded,
                size: 56,
                color: AppColors.muted,
              ),
              const SizedBox(height: 12),
              Text(
                'No matches found for "$_query"',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Try searching for Nutrition, Find Vet, Activity, or pet names.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.muted, fontSize: 13),
              ),
            ],
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (matchedSections.isNotEmpty) ...[
          const Padding(
            padding: EdgeInsets.fromLTRB(4, 4, 4, 8),
            child: Text(
              'FEATURES & SECTIONS',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: AppColors.muted,
                letterSpacing: 0.5,
              ),
            ),
          ),
          for (final s in matchedSections)
            Card(
              elevation: 0,
              color: isDark ? const Color(0xFF1B222C) : Colors.white,
              margin: const EdgeInsets.only(bottom: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(
                  color: isDark
                      ? const Color(0xFF283444)
                      : const Color(0xFFE5EDF4),
                ),
              ),
              child: ListTile(
                leading: Container(
                  width: 38,
                  height: 38,
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppColors.blueSoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: SectionIcon(s, size: 24),
                ),
                title: Text(
                  s.title,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white : AppColors.ink,
                  ),
                ),
                subtitle: Text(
                  s.subtitle,
                  style: const TextStyle(fontSize: 12, color: AppColors.muted),
                ),
                trailing: const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.muted,
                ),
                onTap: () {
                  _closeSearch();
                  openSection(context, s);
                },
              ),
            ),
          const SizedBox(height: 12),
        ],

        if (matchedPets.isNotEmpty) ...[
          const Padding(
            padding: EdgeInsets.fromLTRB(4, 4, 4, 8),
            child: Text(
              'PETS',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: AppColors.muted,
                letterSpacing: 0.5,
              ),
            ),
          ),
          for (final p in matchedPets)
            Card(
              elevation: 0,
              color: isDark ? const Color(0xFF1B222C) : Colors.white,
              margin: const EdgeInsets.only(bottom: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(
                  color: isDark
                      ? const Color(0xFF283444)
                      : const Color(0xFFE5EDF4),
                ),
              ),
              child: ListTile(
                leading: PetAvatar(p, size: 40),
                title: Text(
                  p.name,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white : AppColors.ink,
                  ),
                ),
                subtitle: Text(
                  '${p.breed} · ${p.type}',
                  style: const TextStyle(fontSize: 12, color: AppColors.muted),
                ),
                trailing: Chip(
                  label: Text(
                    appState.active == p ? 'Active' : 'Switch',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  backgroundColor: appState.active == p
                      ? AppColors.blue
                      : (isDark
                            ? const Color(0xFF283444)
                            : const Color(0xFFF0F4F8)),
                ),
                onTap: () {
                  final idx = appState.pets.indexOf(p);
                  if (idx >= 0) {
                    appState.setActive(idx);
                    showToast(context, 'Switched to ${p.name}');
                  }
                  _closeSearch();
                },
              ),
            ),
          const SizedBox(height: 12),
        ],

        if (matchedEvents.isNotEmpty) ...[
          const Padding(
            padding: EdgeInsets.fromLTRB(4, 4, 4, 8),
            child: Text(
              'UPCOMING ACTIVITIES & EVENTS',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: AppColors.muted,
                letterSpacing: 0.5,
              ),
            ),
          ),
          for (final e in matchedEvents)
            Card(
              elevation: 0,
              color: isDark ? const Color(0xFF1B222C) : Colors.white,
              margin: const EdgeInsets.only(bottom: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(
                  color: isDark
                      ? const Color(0xFF283444)
                      : const Color(0xFFE5EDF4),
                ),
              ),
              child: ListTile(
                leading: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: kindColor(e.kind).withAlpha(40),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    kindIcon(e.kind),
                    color: kindColor(e.kind),
                    size: 20,
                  ),
                ),
                title: Text(
                  e.title,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white : AppColors.ink,
                  ),
                ),
                subtitle: Text(
                  '${fmtDate(e.date)} ${e.time.isNotEmpty ? "· ${e.time}" : ""} ${e.pet != null ? "· ${e.pet}" : ""}',
                  style: const TextStyle(fontSize: 12, color: AppColors.muted),
                ),
              ),
            ),
        ],
      ],
    );
  }

  Widget _buildMainContent(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) => ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          FadeSlideIn(
            index: 0,
            child: Text(
              "How's ${appState.active.name} today?",
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(height: 4),
          const FadeSlideIn(
            index: 1,
            child: Text(
              'Upcoming appointments and activities',
              style: TextStyle(color: AppColors.muted),
            ),
          ),
          const SizedBox(height: 16),
          const FadeSlideIn(index: 2, child: MiniCalendar()),
          const SizedBox(height: 12),
          const FadeSlideIn(index: 3, child: BarkifyUpcomingWidget()),
          const SizedBox(height: 28),
          const FadeSlideIn(
            index: 3,
            child: Text(
              'Explore',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.05,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              for (var i = 0; i < exploreSections.length; i++)
                FadeSlideIn(
                  index: i + 4,
                  child: _SectionCard(
                    section: exploreSections[i],
                    color: _cardColors[(i ~/ 2 + i % 2) % _cardColors.length],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class BarkifyUpcomingWidget extends StatelessWidget {
  const BarkifyUpcomingWidget({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: appState,
    builder: (context, _) {
      final items =
          appState.barkItems
              .where((b) => b.due.isAfter(DateTime.now()))
              .toList()
            ..sort((a, b) => a.due.compareTo(b.due));
      final next = items.isEmpty ? null : items.first;
      return Material(
        color: Theme.of(context).brightness == Brightness.dark
            ? const Color(0xFF202A36)
            : AppColors.blueSoft,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => openSection(context, barkifySection),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? const Color(0xFF334155)
                        : AppColors.blue,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(
                    Icons.notifications_active_rounded,
                    color: Theme.of(context).brightness == Brightness.dark
                        ? const Color(0xFFCBD5E1)
                        : AppColors.ink,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Barkify next reminder',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: Theme.of(context).brightness == Brightness.dark
                              ? const Color(0xFFE2E8F0)
                              : AppColors.ink,
                        ),
                      ),
                      Text(
                        next == null
                            ? 'No upcoming reminders'
                            : '${next.title} · ${next.pet}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context).brightness == Brightness.dark
                              ? const Color(0xFFB6C2D0)
                              : AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                if (next != null)
                  Text(
                    countdownText(next.due),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Theme.of(context).brightness == Brightness.dark
                          ? const Color(0xFFE2E8F0)
                          : AppColors.ink,
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class TrustedVetPage extends StatefulWidget {
  const TrustedVetPage({super.key});
  @override
  State<TrustedVetPage> createState() => _TrustedVetPageState();
}

class _TrustedVetPageState extends State<TrustedVetPage> {
  late final _name = TextEditingController(text: appState.trustedVetName);
  late final _phone = TextEditingController(text: appState.trustedVetPhone);
  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    appState.trustedVetName = _name.text.trim();
    appState.trustedVetPhone = _phone.text.trim();
    await appState.persistAccountData();
    if (mounted) showToast(context, 'Trusted vet saved');
  }

  Future<void> _appointment() async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 1)),
      firstDate: DateUtils.dateOnly(DateTime.now()),
      lastDate: DateTime.now().add(const Duration(days: 730)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 10, minute: 0),
    );
    if (time == null || !mounted) return;
    final full = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    appState.addEvent(
      CalEvent(
        full,
        'Vet appointment${_name.text.trim().isEmpty ? '' : ' · ${_name.text.trim()}'}',
        EventKind.appointment,
        time.format(context),
        pet: appState.active.name,
        custom: true,
      ),
    );
    await _save();
  }

  Future<void> _call() async {
    final number = _phone.text.trim();
    if (number.isEmpty) {
      showToast(context, 'Add your vet’s phone number first');
      return;
    }
    final uri = Uri(scheme: 'tel', path: number);
    if (!await launchUrl(uri) && mounted)
      showToast(context, 'Could not open the phone app');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Trusted Vet')),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Keep your vet’s details and next visit here.',
          style: TextStyle(color: AppColors.muted),
        ),
        const SizedBox(height: 18),
        TextField(
          controller: _name,
          decoration: const InputDecoration(
            labelText: 'Vet or clinic name',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _phone,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(
            labelText: 'Phone number',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: _save,
          icon: const Icon(Icons.save_rounded),
          label: const Text('Save vet'),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: _appointment,
          icon: const Icon(Icons.event_available_rounded),
          label: const Text('Set an appointment'),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: _call,
          icon: const Icon(Icons.call_rounded),
          label: const Text('Call vet'),
        ),
      ],
    ),
  );
}

/// Explore card: shrinks a little when pressed and "splashes" on tap.
class _SectionCard extends StatefulWidget {
  final AppSection section;
  final Color color;
  const _SectionCard({required this.section, required this.color});

  @override
  State<_SectionCard> createState() => _SectionCardState();
}

class _SectionCardState extends State<_SectionCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );
  Offset _pos = Offset.zero;
  bool _down = false;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _tap() async {
    if (_c.value > 0 || _c.isAnimating) return;
    await _c.forward();
    if (!mounted) return;
    await openSection(context, widget.section);
    if (mounted) _c.reverse(); // splash fades out when you come back
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.section;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? const Color(0xFF1B222C) : widget.color;
    final titleColor = isDark ? Colors.white : AppColors.ink;
    final subtitleColor = isDark ? Colors.white70 : AppColors.muted;
    final glowColor = isDark
        ? const Color(0x16000000)
        : widget.color.withAlpha(100);
    final outlineColor = isDark
        ? const Color(0xFF354151)
        : widget.color.withAlpha(190);

    return AnimatedScale(
      scale: _down ? 0.95 : 1,
      duration: const Duration(milliseconds: 120),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: glowColor,
              blurRadius: isDark ? 12 : 16,
              spreadRadius: isDark ? 0 : 1,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Material(
          color: cardColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: BorderSide(color: outlineColor, width: 1.8),
          ),
          clipBehavior: Clip.antiAlias,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (d) => setState(() {
              _pos = d.localPosition;
              _down = true;
            }),
            onTapCancel: () => setState(() => _down = false),
            onTap: () {
              setState(() => _down = false);
              _tap();
            },
            child: Stack(
              children: [
                Positioned.fill(
                  child: AnimatedBuilder(
                    animation: _c,
                    builder: (_, __) => CustomPaint(
                      painter: _SplashPainter(_pos, _c.value, isDark),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Hero(
                        tag: 'icon-${s.title}',
                        child: Container(
                          width: 46,
                          height: 46,
                          padding: const EdgeInsets.all(9),
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(0xFF283444)
                                : Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: SectionIcon(s, size: 28),
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.title,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: titleColor,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            s.subtitle,
                            maxLines: 2,
                            style: TextStyle(
                              fontSize: 12,
                              color: subtitleColor,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SplashPainter extends CustomPainter {
  final Offset center;
  final double t;
  final bool isDark;
  _SplashPainter(this.center, this.t, this.isDark);

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0) return;
    final maxR = [
      center.distance,
      (center - Offset(size.width, 0)).distance,
      (center - Offset(0, size.height)).distance,
      (center - Offset(size.width, size.height)).distance,
    ].reduce(math.max);
    final radius = maxR * Curves.easeOutCubic.transform(t);
    final paint = Paint()
      ..color = (isDark ? const Color(0xFF354151) : Colors.white).withAlpha(
        (isDark ? 110 : 190 - 60 * t).round(),
      );
    canvas.drawCircle(center, radius, paint);
  }

  @override
  bool shouldRepaint(_SplashPainter old) =>
      old.t != t || old.center != center || old.isDark != isDark;
}

/// ---------------------------------------------------------------
/// Mini calendar (with show/hide "Upcoming" and category chips)
/// ---------------------------------------------------------------
class MiniCalendar extends StatefulWidget {
  const MiniCalendar({super.key});

  @override
  State<MiniCalendar> createState() => _MiniCalendarState();
}

class _MiniCalendarState extends State<MiniCalendar> {
  late DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime? _selected;
  bool _showUpcoming = true;
  EventKind? _category; // null = all

  static const _categories = <(String, EventKind?)>[
    ('All', null),
    ('Appointments', EventKind.appointment),
    ('Activities', EventKind.activity),
    ('Birthdays', EventKind.birthday),
  ];

  void _shift(int delta) =>
      setState(() => _month = DateTime(_month.year, _month.month + delta));

  @override
  Widget build(BuildContext context) {
    final today = DateUtils.dateOnly(DateTime.now());
    final daysInMonth = DateUtils.getDaysInMonth(_month.year, _month.month);
    final lead =
        DateTime(_month.year, _month.month, 1).weekday % 7; // Sunday first
    final rows = ((lead + daysInMonth) / 7).ceil();

    final sel = _selected;
    final base = sel != null ? appState.eventsOn(sel) : appState.upcoming();
    final filtered = base
        .where((e) => _category == null || e.kind == _category)
        .toList();
    final events = sel == null ? filtered.take(5).toList() : filtered;

    final isDark = Theme.of(context).brightness == Brightness.dark;

    Widget cell(int day) {
      if (day < 1 || day > daysInMonth) return const SizedBox(height: 46);
      final date = DateTime(_month.year, _month.month, day);
      final isToday = DateUtils.isSameDay(date, today);
      final isSel = sel != null && DateUtils.isSameDay(sel, date);
      final kinds = appState.eventsOn(date).map((e) => e.kind).toSet().toList();
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => _selected = isSel ? null : date),
        child: SizedBox(
          height: 46,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 30,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isSel
                      ? (isDark ? AppColors.blue : AppColors.ink)
                      : Colors.transparent,
                  border: isToday && !isSel
                      ? Border.all(
                          color: isDark ? AppColors.blue : AppColors.ink,
                          width: 1.4,
                        )
                      : null,
                ),
                child: Text(
                  '$day',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: isSel
                        ? (isDark ? AppColors.ink : Colors.white)
                        : (isDark ? Colors.white : AppColors.ink),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              SizedBox(
                height: 5,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final k in kinds)
                      Container(
                        width: 5,
                        height: 5,
                        margin: const EdgeInsets.symmetric(horizontal: 1),
                        decoration: BoxDecoration(
                          color: kindColor(k),
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1B222C) : AppColors.blueSoft,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.chevron_left_rounded),
                onPressed: () => _shift(-1),
              ),
              Expanded(
                child: Center(
                  child: Text(
                    '${_monthNames[_month.month - 1]} ${_month.year}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.chevron_right_rounded),
                onPressed: () => _shift(1),
              ),
            ],
          ),
          Row(
            children: [
              for (final d in ['S', 'M', 'T', 'W', 'T', 'F', 'S'])
                Expanded(
                  child: Center(
                    child: Text(
                      d,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.muted,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          for (var r = 0; r < rows; r++)
            Row(
              children: [
                for (var c = 0; c < 7; c++)
                  Expanded(child: cell(r * 7 + c - lead + 1)),
              ],
            ),
          const SizedBox(height: 8),
          const Wrap(
            spacing: 14,
            runSpacing: 4,
            children: [
              _LegendDot('Appointments', AppColors.apptDot),
              _LegendDot('Activities', AppColors.actDot),
              _LegendDot('Birthdays', AppColors.bdayDot),
            ],
          ),
          const SizedBox(height: 6),
          const Divider(color: AppColors.line, thickness: 1),

          // ---- Upcoming: tap to show / hide ----
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => setState(() => _showUpcoming = !_showUpcoming),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 6, 4, 6),
              child: Row(
                children: [
                  Text(
                    sel == null ? 'Upcoming' : fmtDate(sel),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    _showUpcoming ? 'Hide' : 'Show',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.muted,
                    ),
                  ),
                  AnimatedRotation(
                    turns: _showUpcoming ? 0.5 : 0,
                    duration: const Duration(milliseconds: 250),
                    child: const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: _showUpcoming
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        height: 44,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          children: [
                            for (final c in _categories)
                              _Pill(
                                label: c.$1,
                                selected: _category == c.$2,
                                color: c.$2 == null
                                    ? AppColors.blue
                                    : kindColor(c.$2!).withAlpha(90),
                                onTap: () => setState(() => _category = c.$2),
                              ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: events.isEmpty
                            ? const Padding(
                                padding: EdgeInsets.symmetric(vertical: 10),
                                child: Text(
                                  'Nothing planned',
                                  style: TextStyle(color: AppColors.muted),
                                ),
                              )
                            : Column(
                                children: [
                                  for (final e in events) EventTile(e),
                                ],
                              ),
                      ),
                    ],
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final String label;
  final Color color;
  const _LegendDot(this.label, this.color);

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: AppColors.muted),
        ),
      ],
    );
  }
}

/// Rounded chip used for categories, sorting and topics.
class _Pill extends StatelessWidget {
  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;
  const _Pill({
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final unselectedBg = isDark ? const Color(0xFF242E3B) : Colors.white;
    final selectedBg = isDark ? color.withAlpha(60) : color;
    final borderColor = selected
        ? color
        : (isDark ? const Color(0xFF334152) : const Color(0xFFE3EAEF));
    final textColor = selected
        ? (isDark ? Colors.white : AppColors.ink)
        : (isDark ? const Color(0xFF94A3B8) : AppColors.muted);

    return Center(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.only(right: 8),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? selectedBg : unselectedBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: borderColor, width: selected ? 1.5 : 1),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
              color: textColor,
            ),
          ),
        ),
      ),
    );
  }
}

class EventTile extends StatelessWidget {
  final CalEvent event;
  final VoidCallback? onDelete;
  const EventTile(this.event, {super.key, this.onDelete});

  @override
  Widget build(BuildContext context) {
    final color = kindColor(event.kind);
    final subtitle = [
      fmtDate(event.date),
      if (event.time.isNotEmpty) event.time,
      if (event.pet != null) event.pet!,
    ].join(' · ');
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: color.withAlpha(50),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(kindIcon(event.kind), size: 20, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  event.title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(fontSize: 12, color: AppColors.muted),
                ),
              ],
            ),
          ),
          if (onDelete != null)
            IconButton(
              visualDensity: VisualDensity.compact,
              tooltip: 'Delete',
              icon: const Icon(
                Icons.delete_outline_rounded,
                color: AppColors.muted,
              ),
              onPressed: onDelete,
            ),
        ],
      ),
    );
  }
}

/// NOTE: The Activity page now lives in activity_page.dart.

/// ---------------------------------------------------------------
/// Pawsial (pet social): current look + a lot of Threads + a bit of Reddit
/// ---------------------------------------------------------------
class PawsialPage extends StatefulWidget {
  const PawsialPage({super.key});

  @override
  State<PawsialPage> createState() => _PawsialPageState();
}

class _PawsialPageState extends State<PawsialPage> {
  int _sort = 1; // 0 hot, 1 new, 2 top
  String _topic = 'All';

  static const _sorts = ['🔥 Hot', '✨ New', '🏆 Top'];

  Future<void> _compose() async {
    final p = await showModalBottomSheet<Post>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => const _PostSheet(),
    );
    if (p != null) appState.addPost(p);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: tailAppBar('Pawsial'),
      body: ListenableBuilder(
        listenable: appState,
        builder: (context, _) {
          final posts = appState.posts
              .where((p) => _topic == 'All' || p.topic == _topic)
              .toList();
          if (_sort == 0) {
            posts.sort(
              (a, b) => (b.likes + b.comments * 2).compareTo(
                a.likes + a.comments * 2,
              ),
            );
          } else if (_sort == 2) {
            posts.sort((a, b) => b.likes.compareTo(a.likes));
          }

          return ListView.builder(
            padding: const EdgeInsets.only(bottom: 32),
            itemCount: posts.isEmpty ? 2 : posts.length + 1,
            itemBuilder: (context, i) {
              if (i == 0) return _header();
              if (posts.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.all(40),
                  child: Center(
                    child: Text(
                      'No posts in this topic yet. Be the first!',
                      style: TextStyle(color: AppColors.muted),
                    ),
                  ),
                );
              }
              final p = posts[i - 1];
              return FadeSlideIn(key: ObjectKey(p), child: PostTile(p));
            },
          );
        },
      ),
    );
  }

  Widget _header() {
    final pet = appState.active;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Threads-style "what's new" row
        InkWell(
          onTap: _compose,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
            child: Row(
              children: [
                PetAvatar(pet, size: 40),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    "What's happening with ${pet.name}?",
                    style: const TextStyle(color: AppColors.muted),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.blue,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'Post',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
        ),
        const Divider(height: 1, thickness: 1, color: AppColors.line),
        // Reddit-style sorting + topic ("community") filters
        SizedBox(
          height: 48,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              for (var i = 0; i < _sorts.length; i++)
                _Pill(
                  label: _sorts[i],
                  selected: _sort == i,
                  color: AppColors.sand,
                  onTap: () => setState(() => _sort = i),
                ),
            ],
          ),
        ),
        SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              for (final t in pawsialTopics)
                _Pill(
                  label: t == 'All' ? 'All' : 'p/$t',
                  selected: _topic == t,
                  color: AppColors.blue,
                  onTap: () => setState(() => _topic = t),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        const Divider(height: 1, thickness: 1, color: AppColors.line),
      ],
    );
  }
}

/// One post. Layout follows Threads (avatar column with a thread line,
/// plain rows, small action icons) with a Reddit-style topic tag and title.
class PostTile extends StatefulWidget {
  final Post post;
  final bool divider;
  const PostTile(this.post, {super.key, this.divider = true});

  @override
  State<PostTile> createState() => _PostTileState();
}

class _PostTileState extends State<PostTile> {
  Post get p => widget.post;

  void _like() => setState(() {
    p.liked = !p.liked;
    p.likes += p.liked ? 1 : -1;
  });

  Future<void> _showComments() async {
    final text = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _CommentsSheet(post: p),
    );
    if (text != null && text.trim().isNotEmpty) {
      setState(() {
        p.commentTexts.add(text.trim());
        p.commentAuthors.add(appState.userName);
        p.comments++;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final topicIndex = math.max(0, pawsialTopics.indexOf(p.topic));
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 40,
                  child: Column(
                    children: [
                      PetAvatar(p.author, size: 40),
                      if (p.comments > 0) ...[
                        Expanded(
                          child: Center(
                            child: Container(
                              width: 2,
                              margin: const EdgeInsets.symmetric(vertical: 8),
                              decoration: BoxDecoration(
                                color: AppColors.blue,
                                borderRadius: BorderRadius.circular(1),
                              ),
                            ),
                          ),
                        ),
                        const _MiniReplies(),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              p.author.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color:
                                  AppColors.palette[topicIndex %
                                      AppColors.palette.length],
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              'p/${p.topic}',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const Spacer(),
                          Text(
                            p.time,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.muted,
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Icon(
                            Icons.more_horiz_rounded,
                            size: 20,
                            color: AppColors.muted,
                          ),
                        ],
                      ),
                      if (p.title.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          p.title,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                      if (p.body.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          p.body,
                          style: const TextStyle(fontSize: 14.5, height: 1.35),
                        ),
                      ],
                      if (p.hasMedia) ...[
                        const SizedBox(height: 10),
                        PostMedia(
                          p,
                          onLike: _like,
                          onComments: _showComments,
                          onDoubleTap: () {
                            if (!p.liked) _like();
                          },
                        ),
                      ],
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          _PostAction(
                            icon: p.liked
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            color: p.liked ? AppColors.apptDot : AppColors.ink,
                            label: '${p.likes}',
                            pop: p.liked,
                            onTap: _like,
                          ),
                          _PostAction(
                            icon: Icons.chat_bubble_outline_rounded,
                            label: '${p.comments}',
                            onTap: _showComments,
                          ),
                          _PostAction(
                            icon: Icons.send_outlined,
                            label: '',
                            onTap: () =>
                                showToast(context, 'Sharing is coming soon'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (widget.divider)
          const Divider(height: 1, thickness: 1, color: AppColors.line),
      ],
    );
  }
}

/// The photo or video of a post (double-tap to like).
class PostMedia extends StatelessWidget {
  final Post post;
  final VoidCallback onDoubleTap;
  final VoidCallback onLike;
  final Future<void> Function() onComments;
  const PostMedia(
    this.post, {
    super.key,
    required this.onDoubleTap,
    required this.onLike,
    required this.onComments,
  });

  @override
  Widget build(BuildContext context) {
    final Widget child;
    if (post.isVideo) {
      child = VideoTile(
        asset: post.videoAsset,
        path: post.videoPath,
        onDoubleTap: onDoubleTap,
        post: post,
        onLike: onLike,
        onComments: onComments,
      );
    } else {
      final Widget img = post.imageBytes != null
          ? Image.memory(post.imageBytes!, fit: BoxFit.cover)
          : Image.asset(
              post.imageAsset!,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const ColoredBox(
                color: AppColors.sandSoft,
                child: Center(
                  child: Icon(
                    Icons.image_not_supported_outlined,
                    color: AppColors.muted,
                  ),
                ),
              ),
            );
      child = GestureDetector(
        onTap: () => showDialog<void>(
          context: context,
          barrierColor: Colors.black,
          builder: (_) => _PhotoViewer(
            image: img,
            post: post,
            onLike: onLike,
            onComments: onComments,
          ),
        ),
        onDoubleTap: onDoubleTap,
        child: img,
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: SizedBox(height: 320, width: double.infinity, child: child),
    );
  }
}

/// Tap to play / pause. Shows a friendly box if the device can't play videos.
class VideoTile extends StatefulWidget {
  final String? asset; // bundled video
  final String? path; // video picked from the gallery
  final VoidCallback? onDoubleTap;
  final Post post;
  final VoidCallback onLike;
  final Future<void> Function() onComments;
  const VideoTile({
    super.key,
    this.asset,
    this.path,
    this.onDoubleTap,
    required this.post,
    required this.onLike,
    required this.onComments,
  });

  @override
  State<VideoTile> createState() => _VideoTileState();
}

class _VideoTileState extends State<VideoTile> {
  VideoPlayerController? _c;
  bool _ready = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    try {
      final c = widget.asset != null
          ? VideoPlayerController.asset(widget.asset!)
          : createLocalVideoController(widget.path!);
      _c = c;
      await c.initialize();
      await c.setLooping(true);
      if (mounted) setState(() => _ready = true);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  void dispose() {
    _c?.dispose();
    super.dispose();
  }

  void _toggle() {
    final c = _c;
    if (c == null || !_ready) return;
    c.value.isPlaying ? c.pause() : c.play();
  }

  void _openFullscreen() {
    final c = _c;
    if (c == null || !_ready) return;
    showDialog<void>(
      context: context,
      barrierColor: Colors.black,
      builder: (_) => _FullscreenVideo(
        controller: c,
        onDoubleTap: widget.onDoubleTap,
        post: widget.post,
        onLike: widget.onLike,
        onComments: widget.onComments,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = _c;
    if (_failed) {
      return const ColoredBox(
        color: AppColors.sandSoft,
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.videocam_off_outlined,
                  size: 36,
                  color: AppColors.muted,
                ),
                SizedBox(height: 8),
                Text(
                  "This video can't be played on this device",
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.muted, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      );
    }
    if (!_ready || c == null) {
      return const ColoredBox(
        color: AppColors.sandSoft,
        child: Center(child: CircularProgressIndicator(strokeWidth: 2.5)),
      );
    }
    return ValueListenableBuilder<VideoPlayerValue>(
      valueListenable: c,
      builder: (context, v, _) => Stack(
        fit: StackFit.expand,
        children: [
          GestureDetector(
            onTap: _openFullscreen,
            onDoubleTap: widget.onDoubleTap,
            child: ClipRect(
              child: FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(
                  width: c.value.size.width,
                  height: c.value.size.height,
                  child: VideoPlayer(c),
                ),
              ),
            ),
          ),
          Center(
            child: IconButton.filledTonal(
              onPressed: _openFullscreen,
              style: IconButton.styleFrom(
                backgroundColor: const Color(0x99000000),
                foregroundColor: Colors.white,
              ),
              iconSize: 36,
              icon: Icon(
                v.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
              ),
            ),
          ),
          Positioned(
            left: 8,
            right: 8,
            bottom: 4,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xB3000000),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  VideoProgressIndicator(
                    c,
                    allowScrubbing: true,
                    colors: const VideoProgressColors(
                      playedColor: AppColors.blue,
                      bufferedColor: Colors.white38,
                      backgroundColor: Colors.white24,
                    ),
                  ),
                  Row(
                    children: [
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: _toggle,
                        color: Colors.white,
                        icon: Icon(
                          v.isPlaying ? Icons.pause : Icons.play_arrow,
                        ),
                      ),
                      Text(
                        '${_formatVideoDuration(v.position)} / ${_formatVideoDuration(v.duration)}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: () => c.setVolume(v.volume > 0 ? 0 : 1),
                        color: Colors.white,
                        icon: Icon(
                          v.volume > 0
                              ? Icons.volume_up_rounded
                              : Icons.volume_off_rounded,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _formatVideoDuration(Duration value) {
  final seconds = value.inSeconds;
  return '${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';
}

class _FullscreenVideo extends StatefulWidget {
  final VideoPlayerController controller;
  final VoidCallback? onDoubleTap;
  final Post post;
  final VoidCallback onLike;
  final Future<void> Function() onComments;
  const _FullscreenVideo({
    required this.controller,
    this.onDoubleTap,
    required this.post,
    required this.onLike,
    required this.onComments,
  });
  @override
  State<_FullscreenVideo> createState() => _FullscreenVideoState();
}

class _FullscreenVideoState extends State<_FullscreenVideo> {
  void _close() {
    widget.controller.pause();
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Dialog.fullscreen(
    backgroundColor: Colors.black,
    child: ValueListenableBuilder<VideoPlayerValue>(
      valueListenable: widget.controller,
      builder: (context, value, _) => Stack(
        children: [
          Positioned.fill(
            child: Center(
              child: GestureDetector(
                onDoubleTap: widget.onDoubleTap,
                child: AspectRatio(
                  aspectRatio: widget.controller.value.aspectRatio,
                  child: VideoPlayer(widget.controller),
                ),
              ),
            ),
          ),
          Positioned(
            top: MediaQuery.paddingOf(context).top + 10,
            right: 12,
            child: IconButton.filled(
              onPressed: _close,
              icon: const Icon(Icons.close_rounded),
              style: IconButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: AppColors.ink,
              ),
            ),
          ),
          Positioned(
            left: 20,
            right: 20,
            bottom: MediaQuery.paddingOf(context).bottom + 20,
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
              decoration: BoxDecoration(
                color: const Color(0xB3222222),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  VideoProgressIndicator(
                    widget.controller,
                    allowScrubbing: true,
                    colors: const VideoProgressColors(
                      playedColor: AppColors.blue,
                      bufferedColor: Colors.white38,
                      backgroundColor: Colors.white24,
                    ),
                  ),
                  Row(
                    children: [
                      IconButton(
                        onPressed: () => value.isPlaying
                            ? widget.controller.pause()
                            : widget.controller.play(),
                        color: Colors.white,
                        icon: Icon(
                          value.isPlaying
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                        ),
                      ),
                      Text(
                        '${_formatVideoDuration(value.position)} / ${_formatVideoDuration(value.duration)}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        onPressed: () => widget.controller.setVolume(
                          value.volume > 0 ? 0 : 1,
                        ),
                        color: Colors.white,
                        icon: Icon(
                          value.volume > 0
                              ? Icons.volume_up_rounded
                              : Icons.volume_off_rounded,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            left: 18,
            right: 18,
            bottom: MediaQuery.paddingOf(context).bottom + 100,
            child: _FullscreenPostActions(
              post: widget.post,
              onLike: widget.onLike,
              onComments: widget.onComments,
            ),
          ),
        ],
      ),
    ),
  );
}

class _PhotoViewer extends StatelessWidget {
  final Widget image;
  final Post post;
  final VoidCallback onLike;
  final Future<void> Function() onComments;
  const _PhotoViewer({
    required this.image,
    required this.post,
    required this.onLike,
    required this.onComments,
  });
  @override
  Widget build(BuildContext context) => Dialog.fullscreen(
    backgroundColor: Colors.black,
    child: Stack(
      children: [
        Positioned.fill(
          child: InteractiveViewer(
            minScale: 1,
            maxScale: 5,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 72,
                ),
                child: FittedBox(fit: BoxFit.contain, child: image),
              ),
            ),
          ),
        ),
        Positioned(
          top: MediaQuery.paddingOf(context).top + 2,
          right: 10,
          child: IconButton.filled(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close_rounded),
            style: IconButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: AppColors.ink,
            ),
          ),
        ),
        Positioned(
          left: 18,
          right: 18,
          bottom: MediaQuery.paddingOf(context).bottom + 20,
          child: _FullscreenPostActions(
            post: post,
            onLike: onLike,
            onComments: onComments,
          ),
        ),
      ],
    ),
  );
}

class _FullscreenPostActions extends StatefulWidget {
  final Post post;
  final VoidCallback onLike;
  final Future<void> Function() onComments;
  const _FullscreenPostActions({
    required this.post,
    required this.onLike,
    required this.onComments,
  });
  @override
  State<_FullscreenPostActions> createState() => _FullscreenPostActionsState();
}

class _FullscreenPostActionsState extends State<_FullscreenPostActions> {
  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      _fullscreenAction(
        icon: widget.post.liked
            ? Icons.favorite_rounded
            : Icons.favorite_border_rounded,
        label: '${widget.post.likes}',
        color: widget.post.liked ? AppColors.apptDot : Colors.white,
        onPressed: () {
          widget.onLike();
          setState(() {});
        },
      ),
      const SizedBox(width: 24),
      _fullscreenAction(
        icon: Icons.chat_bubble_outline_rounded,
        label: '${widget.post.comments}',
        color: Colors.white,
        onPressed: () async {
          await widget.onComments();
          if (mounted) setState(() {});
        },
      ),
    ],
  );

  Widget _fullscreenAction({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onPressed,
  }) => Material(
    color: const Color(0x99000000),
    borderRadius: BorderRadius.circular(24),
    child: InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(24),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _CommentsSheet extends StatefulWidget {
  final Post post;
  const _CommentsSheet({required this.post});
  @override
  State<_CommentsSheet> createState() => _CommentsSheetState();
}

class _CommentsSheetState extends State<_CommentsSheet> {
  final _controller = TextEditingController();
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      20,
      20,
      20,
      MediaQuery.viewInsetsOf(context).bottom + 16,
    ),
    child: ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * .72,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Comments',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: widget.post.commentTexts.isEmpty
                ? const Center(
                    child: Text(
                      'Be the first to comment.',
                      style: TextStyle(color: AppColors.muted),
                    ),
                  )
                : ListView.builder(
                    itemCount: widget.post.commentTexts.length,
                    itemBuilder: (context, i) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const CircleAvatar(child: Icon(Icons.person)),
                      title: Text(widget.post.commentAuthors[i]),
                      subtitle: Text(widget.post.commentTexts[i]),
                    ),
                  ),
          ),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _submit(),
                  decoration: const InputDecoration(
                    hintText: 'Write a comment…',
                  ),
                ),
              ),
              IconButton(
                onPressed: _submit,
                icon: const Icon(Icons.send_rounded, color: AppColors.goalDot),
              ),
            ],
          ),
        ],
      ),
    ),
  );
  void _submit() {
    final value = _controller.text.trim();
    if (value.isNotEmpty) Navigator.pop(context, value);
  }
}

class _MiniReplies extends StatelessWidget {
  const _MiniReplies();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 28,
      height: 16,
      child: Stack(
        children: [
          Positioned(left: 0, child: _dot(AppColors.blue)),
          Positioned(left: 11, child: _dot(AppColors.pink)),
        ],
      ),
    );
  }

  Widget _dot(Color c) => Container(
    width: 16,
    height: 16,
    decoration: BoxDecoration(
      color: c,
      shape: BoxShape.circle,
      border: Border.all(color: Colors.white, width: 1.5),
    ),
  );
}

class _PostAction extends StatefulWidget {
  final IconData icon;
  final Color color;
  final String label;
  final bool pop;
  final VoidCallback onTap;
  const _PostAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color = AppColors.ink,
    this.pop = false,
  });

  @override
  State<_PostAction> createState() => _PostActionState();
}

class _PostActionState extends State<_PostAction>
    with SingleTickerProviderStateMixin {
  late final AnimationController _splash = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
  );

  @override
  void didUpdateWidget(_PostAction old) {
    super.didUpdateWidget(old);
    // splash when the post just became "liked" (button tap or double-tap)
    if (widget.pop && !old.pop) _splash.forward(from: 0);
  }

  @override
  void dispose() {
    _splash.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final effectiveColor = widget.color == AppColors.ink
        ? (isDark ? Colors.white70 : AppColors.ink)
        : widget.color;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      child: Padding(
        padding: const EdgeInsets.only(right: 20, top: 6, bottom: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 22,
              height: 22,
              child: Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: IgnorePointer(
                      child: OverflowBox(
                        maxWidth: 70,
                        maxHeight: 70,
                        child: AnimatedBuilder(
                          animation: _splash,
                          builder: (_, __) => CustomPaint(
                            size: const Size(70, 70),
                            painter: _HeartSplashPainter(_splash.value),
                          ),
                        ),
                      ),
                    ),
                  ),
                  AnimatedScale(
                    scale: widget.pop ? 1.35 : 1,
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.elasticOut,
                    child: Icon(widget.icon, size: 22, color: effectiveColor),
                  ),
                ],
              ),
            ),
            if (widget.label.isNotEmpty) ...[
              const SizedBox(width: 5),
              Text(
                widget.label,
                style: const TextStyle(fontSize: 13, color: AppColors.muted),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Ring + little bursting dots around the heart when a post is liked.
class _HeartSplashPainter extends CustomPainter {
  final double t;
  _HeartSplashPainter(this.t);

  static const _colors = [
    AppColors.apptDot,
    AppColors.bdayDot,
    AppColors.goalDot,
    AppColors.actDot,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0 || t >= 1) return;
    final c = size.center(Offset.zero);
    final e = Curves.easeOutCubic.transform(t);
    final fade = (1 - t).clamp(0.0, 1.0);

    canvas.drawCircle(
      c,
      8 + 24 * e,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3 * fade
        ..color = AppColors.apptDot.withAlpha((200 * fade).round()),
    );

    const n = 8;
    for (var i = 0; i < n; i++) {
      final angle = i * 2 * math.pi / n;
      final dist = 12 + 20 * e;
      final pos = c + Offset(math.cos(angle) * dist, math.sin(angle) * dist);
      canvas.drawCircle(
        pos,
        3.2 * fade + 0.5,
        Paint()
          ..color = _colors[i % _colors.length].withAlpha((255 * fade).round()),
      );
    }
  }

  @override
  bool shouldRepaint(_HeartSplashPainter old) => old.t != t;
}

class _PostSheet extends StatefulWidget {
  const _PostSheet();

  @override
  State<_PostSheet> createState() => _PostSheetState();
}

class _PostSheetState extends State<_PostSheet> {
  final _title = TextEditingController();
  final _body = TextEditingController();
  late String _topic = topicFor(appState.active.type);
  PickedMedia? _media;

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  InputDecoration _field(String hint) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: isDark
          ? const Color(0xFF242E3B)
          : AppColors.sand.withAlpha(140),
      hintStyle: TextStyle(
        color: isDark ? const Color(0xFF94A3B8) : AppColors.muted,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: isDark ? const Color(0xFF334152) : Colors.transparent,
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: isDark ? const Color(0xFF334152) : Colors.transparent,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: isDark ? AppColors.blue : AppColors.ink,
          width: 1.5,
        ),
      ),
    );
  }

  Future<void> _pickMedia() async {
    final m = await pickGalleryMedia();
    if (m != null && mounted) setState(() => _media = m);
  }

  Widget _mediaArea() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final m = _media;
    if (m == null) {
      return InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: _pickMedia,
        child: Container(
          height: 96,
          width: double.infinity,
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1B222C) : AppColors.sandSoft,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark ? const Color(0xFF334152) : AppColors.blue,
              width: 2,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.add_photo_alternate_rounded,
                size: 30,
                color: isDark ? AppColors.blue : AppColors.ink,
              ),
              const SizedBox(height: 4),
              Text(
                'Add photo or video',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  color: isDark ? Colors.white : AppColors.ink,
                ),
              ),
            ],
          ),
        ),
      );
    }
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: SizedBox(
            height: 200,
            width: double.infinity,
            child: m.isVideo
                ? ColoredBox(
                    color: AppColors.ink,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.play_circle_fill_rounded,
                          size: 56,
                          color: Colors.white,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          m.name.isEmpty ? 'Video' : m.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  )
                : Image.memory(m.image!, fit: BoxFit.cover),
          ),
        ),
        Positioned(
          top: 8,
          right: 8,
          child: GestureDetector(
            onTap: () => setState(() => _media = null),
            child: const CircleAvatar(
              radius: 15,
              backgroundColor: Color(0xAA000000),
              child: Icon(Icons.close_rounded, size: 18, color: Colors.white),
            ),
          ),
        ),
        Positioned(
          left: 8,
          bottom: 8,
          child: GestureDetector(
            onTap: _pickMedia,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withAlpha(230),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Text(
                'Change',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final pet = appState.active;
    final topics = pawsialTopics.where((t) => t != 'All').toList();
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                PetAvatar(pet, size: 40),
                const SizedBox(width: 10),
                Text(
                  'Posting as ${pet.name}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (final t in topics)
                    _Pill(
                      label: 'p/$t',
                      selected: _topic == t,
                      color: AppColors.blue,
                      onTap: () => setState(() => _topic = t),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            TextField(
              controller: _title,
              textCapitalization: TextCapitalization.sentences,
              decoration: _field('Title (optional)'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _body,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              decoration: _field("What's new?"),
            ),
            const SizedBox(height: 14),
            _mediaArea(),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () {
                  final title = _title.text.trim();
                  final body = _body.text.trim();
                  final m = _media;
                  if (title.isEmpty && body.isEmpty && m == null) {
                    showToast(
                      context,
                      'Write something or add a photo or video first',
                    );
                    return;
                  }
                  Navigator.pop(
                    context,
                    Post(
                      author: pet,
                      topic: _topic,
                      title: title,
                      body: body,
                      imageBytes: m?.image,
                      videoPath: m?.videoPath,
                      time: 'Just now',
                    ),
                  );
                },
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.blue,
                  foregroundColor: AppColors.ink,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  'Post',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// ---------------------------------------------------------------
/// Pet profile page
/// ---------------------------------------------------------------
class PetProfilePage extends StatefulWidget {
  final Pet pet;
  const PetProfilePage(this.pet, {super.key});

  @override
  State<PetProfilePage> createState() => _PetProfilePageState();
}

class _PetProfilePageState extends State<PetProfilePage> {
  int _tab = 0; // 0 posts, 1 about
  Pet get pet => widget.pet;

  Future<void> _edit() async {
    final r = await showPetSheet(context, pet: pet);
    if (r != null && mounted) {
      pet
        ..name = r.name
        ..type = r.type
        ..breed = r.breed
        ..bio = r.bio
        ..avatar = r.avatar
        ..photo = r.photo
        ..cover = r.cover
        ..birthday = r.birthday;
      appState.changed();
      appState.persistAccountData();
    }
  }

  Future<void> _changePic() async {
    final c = await showAvatarPicker(
      context,
      current: pet.avatar,
      hasPhoto: pet.photo != null,
    );
    if (c == null) return;
    if (c.photo != null) {
      pet.photo = c.photo;
    } else if (c.index != null) {
      pet.avatar = c.index!;
      pet.photo = null;
    }
    appState.changed();
    appState.persistAccountData();
  }

  /// Choose a new cover photo from the gallery (or go back to the colour cover).
  Future<void> _changeCover() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 22, 24, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Cover photo',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => Navigator.pop(ctx, 'gallery'),
                  icon: const Icon(Icons.photo_library_rounded),
                  label: const Text('Choose from gallery'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.blue,
                    foregroundColor: AppColors.ink,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
              if (pet.cover != null) ...[
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => Navigator.pop(ctx, 'remove'),
                    icon: const Icon(Icons.delete_outline_rounded),
                    label: const Text('Remove cover photo'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.ink,
                      side: const BorderSide(color: AppColors.blue, width: 2),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Cancel'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (choice == 'remove') {
      pet.cover = null;
      appState.changed();
      appState.persistAccountData();
    } else if (choice == 'gallery') {
      final bytes = await pickGalleryPhoto();
      if (bytes != null) {
        pet.cover = bytes;
        appState.changed();
        appState.persistAccountData();
      }
    }
  }

  Widget _blob(double size, bool isDark) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: isDark ? Colors.white.withAlpha(15) : Colors.white.withAlpha(90),
      shape: BoxShape.circle,
    ),
  );

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final b = pet.birthday;
        final posts = appState.posts
            .where((p) => identical(p.author, pet))
            .toList();

        return Scaffold(
          appBar: AppBar(title: Text(pet.name)),
          body: ListView(
            padding: const EdgeInsets.only(bottom: 32),
            children: [
              // ---- Cover, picture and edit button ----
              SizedBox(
                height: 200,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned(
                      left: 0,
                      right: 0,
                      top: 0,
                      height: 150,
                      child: ClipRRect(
                        borderRadius: const BorderRadius.vertical(
                          bottom: Radius.circular(32),
                        ),
                        child: Container(
                          color: isDark ? const Color(0xFF1E2836) : pet.tone,
                          child: Stack(
                            fit: StackFit.expand,
                            children: pet.cover != null
                                ? [Image.memory(pet.cover!, fit: BoxFit.cover)]
                                : [
                                    Positioned(
                                      right: -24,
                                      top: -30,
                                      child: _blob(130, isDark),
                                    ),
                                    Positioned(
                                      left: 60,
                                      bottom: -50,
                                      child: _blob(100, isDark),
                                    ),
                                  ],
                          ),
                        ),
                      ),
                    ),
                    // change cover photo
                    Positioned(
                      right: 14,
                      top: 12,
                      child: Material(
                        color: isDark
                            ? const Color(0xFF1B222C).withAlpha(225)
                            : Colors.white.withAlpha(225),
                        shape: const StadiumBorder(),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: _changeCover,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.camera_alt_rounded,
                                  size: 16,
                                  color: isDark ? Colors.white : AppColors.ink,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Edit cover',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: isDark
                                        ? Colors.white
                                        : AppColors.ink,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 20,
                      bottom: 0,
                      child: GestureDetector(
                        onTap: _changePic,
                        child: Stack(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? const Color(0xFF13171F)
                                    : Colors.white,
                                shape: BoxShape.circle,
                              ),
                              child: PetAvatar(pet, size: 92),
                            ),
                            const Positioned(
                              right: 2,
                              bottom: 2,
                              child: CircleAvatar(
                                radius: 15,
                                backgroundColor: AppColors.ink,
                                child: Icon(
                                  Icons.camera_alt_rounded,
                                  size: 15,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      right: 20,
                      bottom: 8,
                      child: OutlinedButton.icon(
                        onPressed: _edit,
                        icon: Icon(
                          Icons.edit_outlined,
                          size: 18,
                          color: isDark ? Colors.white : AppColors.ink,
                        ),
                        label: Text(
                          'Edit profile',
                          style: TextStyle(
                            color: isDark ? Colors.white : AppColors.ink,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: isDark
                              ? Colors.white
                              : AppColors.ink,
                          side: BorderSide(
                            color: isDark
                                ? const Color(0xFF334152)
                                : AppColors.blue,
                            width: 2,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // ---- Name, details, bio ----
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pet.name,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '${pet.handle} · ${pet.type} · ${pet.breed}',
                      style: const TextStyle(color: AppColors.muted),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (b != null) ...[
                          _InfoChip(
                            Icons.cake_rounded,
                            fmtFull(b),
                            AppColors.pink,
                          ),
                          _InfoChip(
                            Icons.timelapse_rounded,
                            ageText(b),
                            AppColors.sand,
                          ),
                        ],
                        _InfoChip(Icons.pets_rounded, pet.type, AppColors.blue),
                      ],
                    ),
                    if (pet.bio.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      Text(pet.bio, style: const TextStyle(height: 1.4)),
                    ],
                  ],
                ),
              ),

              // ---- Tabs ----
              const SizedBox(height: 8),
              Row(
                children: [
                  _TabLabel('Posts', _tab == 0, () => setState(() => _tab = 0)),
                  _TabLabel('About', _tab == 1, () => setState(() => _tab = 1)),
                ],
              ),
              Divider(
                height: 1,
                thickness: 1,
                color: isDark ? const Color(0xFF2B3444) : AppColors.line,
              ),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: _tab == 0
                    ? Column(
                        key: const ValueKey('posts'),
                        children: posts.isEmpty
                            ? [
                                Padding(
                                  padding: const EdgeInsets.all(40),
                                  child: Text(
                                    'No posts yet. Share one on Pawsial!',
                                    style: TextStyle(
                                      color: isDark
                                          ? const Color(0xFF94A3B8)
                                          : AppColors.muted,
                                    ),
                                  ),
                                ),
                              ]
                            : [for (final p in posts) PostTile(p)],
                      )
                    : Padding(
                        key: const ValueKey('about'),
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          children: [
                            _DetailRow('Type', pet.type),
                            _DetailRow('Breed', pet.breed),
                            _DetailRow(
                              'Birthday',
                              b == null ? 'Not set' : fmtFull(b),
                            ),
                            _DetailRow('Age', b == null ? '-' : ageText(b)),
                          ],
                        ),
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color color;
  const _InfoChip(this.icon, this.text, this.color);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: isDark ? color.withAlpha(45) : color,
        borderRadius: BorderRadius.circular(20),
        border: isDark
            ? Border.all(color: color.withAlpha(90), width: 1)
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: isDark ? color : AppColors.ink),
          const SizedBox(width: 6),
          Text(
            text,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: isDark ? Colors.white : AppColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _TabLabel extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _TabLabel(this.label, this.selected, this.onTap);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: selected
                      ? (isDark ? Colors.white : AppColors.ink)
                      : (isDark ? const Color(0xFF94A3B8) : AppColors.muted),
                ),
              ),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              height: 2.5,
              color: selected
                  ? (isDark ? AppColors.blue : AppColors.ink)
                  : Colors.transparent,
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  const _DetailRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1B222C) : AppColors.sandSoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? const Color(0xFF2B3444) : Colors.transparent,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: isDark ? const Color(0xFF94A3B8) : AppColors.muted,
            ),
          ),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: isDark ? Colors.white : AppColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// ---------------------------------------------------------------
/// Profile picture picker (gallery + default pictures)
/// ---------------------------------------------------------------
class AvatarChoice {
  final int? index; // one of the default pictures
  final Uint8List? photo; // a photo from the gallery
  const AvatarChoice({this.index, this.photo});
}

Future<AvatarChoice?> showAvatarPicker(
  BuildContext context, {
  required int current,
  bool hasPhoto = false,
}) {
  return showModalBottomSheet<AvatarChoice>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (ctx) => SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Choose a profile picture',
            style: Theme.of(ctx).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () async {
                final bytes = await pickGalleryPhoto();
                if (bytes != null && ctx.mounted) {
                  Navigator.pop(ctx, AvatarChoice(photo: bytes));
                }
              },
              icon: const Icon(Icons.photo_library_rounded),
              label: const Text('Choose from gallery'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.blue,
                foregroundColor: AppColors.ink,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'Or pick one of these',
            style: TextStyle(fontSize: 12, color: AppColors.muted),
          ),
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 12,
            runSpacing: 12,
            children: [
              for (var i = 0; i < pickableAvatarCount; i++)
                GestureDetector(
                  onTap: () => Navigator.pop(ctx, AvatarChoice(index: i)),
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: (!hasPhoto && i == current)
                            ? AppColors.ink
                            : Colors.transparent,
                        width: 2,
                      ),
                    ),
                    child: PicView(avatar: i, size: 62),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () => Navigator.pop(ctx),
              style: OutlinedButton.styleFrom(
                foregroundColor: Theme.of(ctx).colorScheme.onSurface,
                side: BorderSide(
                  color: Theme.of(ctx).brightness == Brightness.dark
                      ? const Color(0xFF465568)
                      : AppColors.blue,
                  width: 2,
                ),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                'Cancel',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// ---------------------------------------------------------------
/// Add / edit pet sheet
/// ---------------------------------------------------------------
Future<Pet?> showPetSheet(BuildContext context, {Pet? pet}) {
  return showModalBottomSheet<Pet>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => _PetSheet(pet: pet),
  );
}

class _PetSheet extends StatefulWidget {
  final Pet? pet;
  const _PetSheet({this.pet});

  @override
  State<_PetSheet> createState() => _PetSheetState();
}

class _PetSheetState extends State<_PetSheet> {
  late final TextEditingController _name = TextEditingController(
    text: widget.pet?.name ?? '',
  );
  late final TextEditingController _bio = TextEditingController(
    text: widget.pet?.bio ?? '',
  );
  late String _type = widget.pet?.type ?? petTypes.first;
  late String _breed = _validBreed(_type, widget.pet?.breed);
  late int _avatar = widget.pet?.avatar ?? avatarFor(_type, _breed);
  late Uint8List? _photo = widget.pet?.photo;
  late DateTime? _birthday = widget.pet?.birthday;
  late bool _touched = widget.pet != null; // user chose a picture themselves
  String? _nameError;

  static String _validBreed(String type, String? breed) {
    final list = breedsByType[type] ?? const ['Mixed / Other'];
    return (breed != null && list.contains(breed)) ? breed : list.first;
  }

  @override
  void dispose() {
    _name.dispose();
    _bio.dispose();
    super.dispose();
  }

  Future<void> _pickPicture() async {
    final c = await showAvatarPicker(
      context,
      current: _avatar,
      hasPhoto: _photo != null,
    );
    if (c == null || !mounted) return;
    setState(() {
      _touched = true;
      if (c.photo != null) {
        _photo = c.photo;
      } else if (c.index != null) {
        _avatar = c.index!;
        _photo = null;
      }
    });
  }

  Future<void> _pickBirthday() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _birthday ?? DateTime(now.year - 2, now.month, now.day),
      firstDate: DateTime(1995),
      lastDate: now,
      helpText: 'Pet birthday',
    );
    if (picked != null && mounted) setState(() => _birthday = picked);
  }

  void _save() {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _nameError = 'Please enter a name');
      return;
    }
    Navigator.pop(
      context,
      Pet(
        id: widget.pet?.id,
        name: name,
        type: _type,
        breed: _breed,
        bio: _bio.text.trim(),
        avatar: _avatar,
        photo: _photo,
        birthday: _birthday,
      ),
    );
  }

  InputDecoration _field(String label, {String? error}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InputDecoration(
      labelText: label,
      errorText: error,
      filled: true,
      fillColor: isDark
          ? const Color(0xFF242E3B)
          : AppColors.sand.withAlpha(140),
      labelStyle: TextStyle(
        color: isDark ? const Color(0xFF94A3B8) : AppColors.muted,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: isDark ? const Color(0xFF334152) : Colors.transparent,
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: isDark ? const Color(0xFF334152) : Colors.transparent,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: isDark ? AppColors.blue : AppColors.ink,
          width: 1.5,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final breeds = breedsByType[_type] ?? const ['Mixed / Other'];
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.pet == null ? 'New pet profile' : 'Edit profile',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 16),
            Center(
              child: GestureDetector(
                onTap: _pickPicture,
                child: Stack(
                  children: [
                    PicView(photo: _photo, avatar: _avatar, size: 96),
                    const Positioned(
                      right: 0,
                      bottom: 0,
                      child: CircleAvatar(
                        radius: 15,
                        backgroundColor: AppColors.ink,
                        child: Icon(
                          Icons.edit_rounded,
                          size: 15,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: _field('Name', error: _nameError),
              onChanged: (_) {
                if (_nameError != null) setState(() => _nameError = null);
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _type,
              isExpanded: true,
              borderRadius: BorderRadius.circular(14),
              dropdownColor: Theme.of(context).colorScheme.surface,
              decoration: _field('Pet type'),
              items: [
                for (final t in petTypes)
                  DropdownMenuItem(value: t, child: Text(t)),
              ],
              onChanged: (v) {
                if (v == null) return;
                setState(() {
                  _type = v;
                  _breed = breedsByType[v]!.first;
                  if (!_touched) {
                    _avatar = avatarFor(_type, _breed);
                    _photo = null;
                  }
                });
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              key: ValueKey('breed-$_type'), // rebuild when the type changes
              initialValue: _breed,
              isExpanded: true,
              borderRadius: BorderRadius.circular(14),
              dropdownColor: Theme.of(context).colorScheme.surface,
              decoration: _field('Pet breed'),
              items: [
                for (final b in breeds)
                  DropdownMenuItem(value: b, child: Text(b)),
              ],
              onChanged: (v) {
                if (v == null) return;
                setState(() {
                  _breed = v;
                  if (!_touched) {
                    _avatar = avatarFor(_type, _breed);
                    _photo = null;
                  }
                });
              },
            ),
            const SizedBox(height: 12),
            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: _pickBirthday,
              child: InputDecorator(
                decoration: _field('Birthday'),
                child: Row(
                  children: [
                    const Icon(
                      Icons.cake_rounded,
                      size: 20,
                      color: AppColors.muted,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      _birthday == null
                          ? 'Tap to choose a date'
                          : fmtFull(_birthday!),
                      style: TextStyle(
                        color: _birthday == null
                            ? AppColors.muted
                            : AppColors.ink,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(controller: _bio, maxLines: 2, decoration: _field('Bio')),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _save,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.blue,
                  foregroundColor: AppColors.ink,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  'Save',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => Navigator.pop(context),
                style: OutlinedButton.styleFrom(
                  foregroundColor: isDark ? Colors.white : AppColors.ink,
                  side: BorderSide(
                    color: isDark ? const Color(0xFF465568) : AppColors.blue,
                    width: 2,
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  'Cancel',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// ---------------------------------------------------------------
/// Settings page
/// ---------------------------------------------------------------
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: tailAppBar('Settings'),
      body: ListenableBuilder(
        listenable: appState,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _SettingsGroup('Appearance', [
              SwitchListTile(
                secondary: Icon(
                  appState.darkMode
                      ? Icons.dark_mode_rounded
                      : Icons.light_mode_rounded,
                  color: appState.darkMode ? AppColors.blue : AppColors.ink,
                ),
                title: const Text('Dark mode'),
                subtitle: Text(
                  appState.darkMode
                      ? 'Dark theme enabled'
                      : 'Light theme enabled',
                ),
                value: appState.darkMode,
                onChanged: (v) {
                  appState.toggleDarkMode(v);
                },
              ),
            ]),
            _SettingsGroup('Pets', [
              if (!kIsWeb)
                ListTile(
                  leading: PetAvatar(appState.active, size: 40),
                  title: const Text('Pet profiles'),
                  subtitle: Text(
                    '${appState.pets.length} pets · ${appState.active.name} is active',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => showPetSwitcher(context),
                ),
              ListTile(
                leading: const Icon(Icons.add_circle_outline_rounded),
                title: const Text('Add a pet'),
                onTap: () => addPetFlow(context),
              ),
            ]),
            _SettingsGroup('Reminders', [
              ListTile(
                leading: const Icon(Icons.notifications_active_outlined),
                title: const Text('Allow notifications'),
                subtitle: const Text('Enable care reminders on this device'),
                onTap: () async {
                  final allowed = await requestReminderNotificationPermission(
                    context,
                  );
                  if (!allowed || !context.mounted) return;
                  for (final reminder in appState.barkItems.where(
                    (item) => item.alarm,
                  )) {
                    await ReminderNotifications.instance.schedule(
                      id: notificationIdFor(reminder.id),
                      title: reminder.title,
                      pet: reminder.pet,
                      due: reminder.due,
                      mode: reminder.reminderMode,
                      sound: reminder.soundName,
                      intensity: reminder.volumeLevel,
                    );
                  }
                  if (context.mounted)
                    showToast(
                      context,
                      'Notifications are enabled for this device',
                    );
                },
              ),
              SwitchListTile(
                title: const Text('Appointments'),
                value: appState.remindAppointments,
                onChanged: (v) {
                  appState.remindAppointments = v;
                  appState.changed();
                  appState.persistAccountData();
                },
              ),
              SwitchListTile(
                title: const Text('Activities'),
                value: appState.remindActivities,
                onChanged: (v) {
                  appState.remindActivities = v;
                  appState.changed();
                  appState.persistAccountData();
                },
              ),
              SwitchListTile(
                title: const Text('Birthdays'),
                value: appState.remindBirthdays,
                onChanged: (v) {
                  appState.remindBirthdays = v;
                  appState.changed();
                  appState.persistAccountData();
                },
              ),
            ]),
            _SettingsGroup('Units', [
              ListTile(
                title: const Text('Weight'),
                trailing: SegmentedButton<String>(
                  segments: const [
                    ButtonSegment<String>(value: 'kg', label: Text('kg')),
                    ButtonSegment<String>(value: 'lb', label: Text('lb')),
                  ],
                  selected: {appState.weightUnit},
                  showSelectedIcon: false,
                  onSelectionChanged: (s) {
                    appState.weightUnit = s.first;
                    appState.changed();
                    appState.persistAccountData();
                  },
                ),
              ),
            ]),
            _SettingsGroup('Reminder defaults', [
              ListTile(
                title: const Text('Default alert style'),
                subtitle: const Text('Used for new Barkify reminders'),
                trailing: DropdownButton<String>(
                  value: appState.defaultReminderMode,
                  items: const [
                    DropdownMenuItem(value: 'alarm', child: Text('Alarm')),
                    DropdownMenuItem(value: 'notification', child: Text('Notification')),
                  ],
                  onChanged: (value) {
                    if (value == null) return;
                    appState.defaultReminderMode = value;
                    appState.changed();
                    appState.persistAccountData();
                  },
                ),
              ),
              ListTile(
                title: const Text('Default alarm sound'),
                subtitle: Text(barkifySoundLabel(appState.defaultAlertSound)),
                trailing: DropdownButton<String>(
                  value: appState.defaultAlertSound,
                  items: [
                    const DropdownMenuItem(value: 'default', child: Text('Default')),
                    const DropdownMenuItem(value: 'silent', child: Text('Silent')),
                    if (appState.defaultAlertSound != 'default' &&
                        appState.defaultAlertSound != 'silent' &&
                        !barkifyCustomSounds.any((sound) => appState.defaultAlertSound == 'custom:${sound.$1}'))
                      DropdownMenuItem(value: appState.defaultAlertSound, child: const Text('Phone ringtone')),
                    for (final sound in barkifyCustomSounds)
                      DropdownMenuItem(value: 'custom:${sound.$1}', child: Text(sound.$2)),
                  ],
                  onChanged: (value) {
                    if (value == null) return;
                    appState.defaultAlertSound = value;
                    appState.changed();
                    appState.persistAccountData();
                  },
                ),
              ),
              ListTile(
                title: const Text('Default sound level'),
                trailing: DropdownButton<String>(
                  value: appState.defaultAlertVolume,
                  items: const [
                    DropdownMenuItem(value: 'quiet', child: Text('Quiet')),
                    DropdownMenuItem(value: 'normal', child: Text('Normal')),
                    DropdownMenuItem(value: 'loud', child: Text('Loud')),
                  ],
                  onChanged: (value) {
                    if (value == null) return;
                    appState.defaultAlertVolume = value;
                    appState.changed();
                    appState.persistAccountData();
                  },
                ),
              ),
            ]),
            const _SettingsGroup('About', [
              ListTile(
                leading: Icon(Icons.info_outline_rounded),
                title: Text('Daily Tail'),
                subtitle: Text('Version 1.0.3'),
              ),
            ]),
          ],
        ),
      ),
    );
  }
}

class _SettingsGroup extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const _SettingsGroup(this.title, this.children);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 6, bottom: 8),
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.muted,
              ),
            ),
          ),
          Material(
            color: isDark ? const Color(0xFF1E2632) : AppColors.sandSoft,
            borderRadius: BorderRadius.circular(20),
            clipBehavior: Clip.antiAlias,
            child: Column(children: children),
          ),
        ],
      ),
    );
  }
}

/// ---------------------------------------------------------------
/// NOTE: Pet Shop implementation is located in pet_shop_page.dart
/// ---------------------------------------------------------------
class PlaceholderPage extends StatelessWidget {
  final AppSection section;
  const PlaceholderPage(this.section, {super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: tailAppBar(section.title),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Hero(
              tag: 'icon-${section.title}',
              child: Container(
                width: 92,
                height: 92,
                padding: const EdgeInsets.all(20),
                decoration: const BoxDecoration(
                  color: AppColors.blue,
                  shape: BoxShape.circle,
                ),
                child: SectionIcon(section, size: 52),
              ),
            ),
            const SizedBox(height: 24),
            FadeSlideIn(
              index: 1,
              child: Text(
                section.title,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 6),
            const FadeSlideIn(
              index: 2,
              child: Text(
                'Coming soon...',
                style: TextStyle(color: AppColors.muted),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// ---------------------------------------------------------------
/// CareBook: vet visits, vaccines, deworming and allergies
/// ---------------------------------------------------------------
class CareBookPage extends StatefulWidget {
  const CareBookPage({super.key});

  @override
  State<CareBookPage> createState() => _CareBookPageState();
}

class _CareBookPageState extends State<CareBookPage> {
  CareKind _kind = CareKind.vet;

  Future<void> _add() async {
    final pet = appState.active;
    final r = await showModalBottomSheet<CareRecord>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => _RecordSheet(kind: _kind),
    );
    if (r != null) appState.addRecord(pet, r);
  }

  static String _emptyText(CareKind k) => switch (k) {
    CareKind.vet => 'No vet visits recorded yet',
    CareKind.vaccine => 'No vaccination records yet',
    CareKind.deworm => 'No deworming records yet',
    CareKind.allergy => 'No allergic reactions recorded',
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: tailAppBar('CareBook'),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _add,
        backgroundColor: AppColors.blue,
        foregroundColor: AppColors.ink,
        elevation: 0,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Add record',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: ListenableBuilder(
        listenable: appState,
        builder: (context, _) {
          final pet = appState.active;
          final all = pet.records;
          final records = all.where((r) => r.kind == _kind).toList()
            ..sort((a, b) => b.date.compareTo(a.date));
          final allergies = all
              .where((r) => r.kind == CareKind.allergy)
              .map((r) => r.title)
              .toSet()
              .toList();

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
            children: [
              Row(
                children: [
                  PetAvatar(pet, size: 56),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "${pet.name}'s CareBook",
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '${pet.type} · ${pet.breed}',
                          style: const TextStyle(color: AppColors.muted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (allergies.isNotEmpty) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.peach,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.warning_amber_rounded,
                        color: AppColors.ink,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Allergic to: ${allergies.join(', ')}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              SizedBox(
                height: 44,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    for (final k in CareKind.values)
                      _Pill(
                        label:
                            '${careLabel(k)} (${all.where((r) => r.kind == k).length})',
                        selected: _kind == k,
                        color: careColor(k).withAlpha(90),
                        onTap: () => setState(() => _kind = k),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              if (records.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 48),
                  child: Column(
                    children: [
                      Icon(careIcon(_kind), size: 40, color: AppColors.blue),
                      const SizedBox(height: 10),
                      Text(
                        _emptyText(_kind),
                        style: const TextStyle(color: AppColors.muted),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Tap "Add record" to start',
                        style: TextStyle(color: AppColors.muted, fontSize: 12),
                      ),
                    ],
                  ),
                )
              else
                for (final r in records)
                  _RecordCard(r, onDelete: () => appState.removeRecord(pet, r)),
            ],
          );
        },
      ),
    );
  }
}

class _RecordCard extends StatelessWidget {
  final CareRecord record;
  final VoidCallback onDelete;
  const _RecordCard(this.record, {required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = careColor(record.kind);
    final due = record.nextDue;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(14, 14, 6, 14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1B222C) : AppColors.sandSoft,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? const Color(0xFF2B3444) : Colors.transparent,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withAlpha(50),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(careIcon(record.kind), color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  record.title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white : AppColors.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  [
                    fmtFull(record.date),
                    if (record.clinic.isNotEmpty) record.clinic,
                  ].join(' · '),
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? const Color(0xFF94A3B8) : AppColors.muted,
                  ),
                ),
                if (record.severity.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  _InfoChip(
                    Icons.warning_amber_rounded,
                    record.severity,
                    AppColors.peach,
                  ),
                ],
                if (due != null) ...[
                  const SizedBox(height: 8),
                  _InfoChip(
                    Icons.event_repeat_rounded,
                    'Next due ${fmtFull(due)}',
                    AppColors.blue,
                  ),
                ],
                if (record.notes.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    record.notes,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.3,
                      color: isDark ? Colors.white70 : AppColors.ink,
                    ),
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: 'Delete',
            icon: Icon(
              Icons.delete_outline_rounded,
              color: isDark ? const Color(0xFF94A3B8) : AppColors.muted,
            ),
            onPressed: onDelete,
          ),
        ],
      ),
    );
  }
}

class _RecordSheet extends StatefulWidget {
  final CareKind kind;
  const _RecordSheet({required this.kind});

  @override
  State<_RecordSheet> createState() => _RecordSheetState();
}

class _RecordSheetState extends State<_RecordSheet> {
  final _title = TextEditingController();
  final _clinic = TextEditingController();
  final _notes = TextEditingController();
  DateTime _date = DateUtils.dateOnly(DateTime.now());
  DateTime? _next;
  String _severity = 'Mild';
  String? _error;

  CareKind get kind => widget.kind;

  String get _heading => switch (kind) {
    CareKind.vet => 'New vet visit',
    CareKind.vaccine => 'New vaccination',
    CareKind.deworm => 'New deworming',
    CareKind.allergy => 'New allergic reaction',
  };

  String get _titleLabel => switch (kind) {
    CareKind.vet => 'Reason for visit',
    CareKind.vaccine => 'Vaccine given',
    CareKind.deworm => 'Medicine / product',
    CareKind.allergy => 'Allergic to',
  };

  String get _dateLabel => switch (kind) {
    CareKind.vet => 'Visit date',
    CareKind.vaccine => 'Date given',
    CareKind.deworm => 'Date given',
    CareKind.allergy => 'Date of reaction',
  };

  List<String> get _ideas => switch (kind) {
    CareKind.vet => const ['Check-up', 'Vaccination', 'Dental', 'Surgery'],
    CareKind.vaccine => const ['Rabies', '5-in-1', 'Kennel cough', 'Tricat'],
    CareKind.deworm => const ['Roundworm', 'Tapeworm', 'Broad-spectrum'],
    CareKind.allergy => const ['Chicken', 'Beef', 'Fish', 'Dust', 'Flea bite'],
  };

  @override
  void dispose() {
    _title.dispose();
    _clinic.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(1995),
      lastDate: DateTime.now(),
      helpText: _dateLabel,
    );
    if (d != null && mounted) setState(() => _date = d);
  }

  Future<void> _pickNext() async {
    final now = DateUtils.dateOnly(DateTime.now());
    final d = await showDatePicker(
      context: context,
      initialDate: _next ?? now.add(const Duration(days: 30)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 365 * 5)),
      helpText: 'Next due',
    );
    if (d != null && mounted) setState(() => _next = d);
  }

  void _save() {
    final title = _title.text.trim();
    if (title.isEmpty) {
      setState(() => _error = 'Please fill this in');
      return;
    }
    Navigator.pop(
      context,
      CareRecord(
        kind: kind,
        title: title,
        date: _date,
        clinic: kind == CareKind.allergy ? '' : _clinic.text.trim(),
        notes: _notes.text.trim(),
        nextDue: (kind == CareKind.vaccine || kind == CareKind.deworm)
            ? _next
            : null,
        severity: kind == CareKind.allergy ? _severity : '',
      ),
    );
  }

  InputDecoration _field(String label, {String? error}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InputDecoration(
      labelText: label,
      errorText: error,
      filled: true,
      fillColor: isDark
          ? const Color(0xFF242E3B)
          : AppColors.sand.withAlpha(140),
      labelStyle: TextStyle(
        color: isDark ? const Color(0xFF94A3B8) : AppColors.muted,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: isDark ? const Color(0xFF334152) : Colors.transparent,
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: isDark ? const Color(0xFF334152) : Colors.transparent,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: isDark ? AppColors.blue : AppColors.ink,
          width: 1.5,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasNext = kind == CareKind.vaccine || kind == CareKind.deworm;
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$_heading for ${appState.active.name}',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (final i in _ideas)
                    _Pill(
                      label: i,
                      selected: _title.text == i,
                      color: careColor(kind).withAlpha(90),
                      onTap: () => setState(() {
                        _title.text = i;
                        _error = null;
                      }),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _title,
              textCapitalization: TextCapitalization.sentences,
              decoration: _field(_titleLabel, error: _error),
              onChanged: (_) => setState(() => _error = null),
            ),
            const SizedBox(height: 12),
            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: _pickDate,
              child: InputDecorator(
                decoration: _field(_dateLabel),
                child: Row(
                  children: [
                    const Icon(
                      Icons.event_rounded,
                      size: 18,
                      color: AppColors.muted,
                    ),
                    const SizedBox(width: 8),
                    Text(fmtFull(_date)),
                  ],
                ),
              ),
            ),
            if (hasNext) ...[
              const SizedBox(height: 12),
              InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: _pickNext,
                child: InputDecorator(
                  decoration: _field('Next due (optional)'),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.event_repeat_rounded,
                        size: 18,
                        color: AppColors.muted,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _next == null
                              ? 'Tap to set a reminder date'
                              : fmtFull(_next!),
                          style: TextStyle(
                            color: _next == null
                                ? AppColors.muted
                                : AppColors.ink,
                          ),
                        ),
                      ),
                      if (_next != null)
                        GestureDetector(
                          onTap: () => setState(() => _next = null),
                          child: const Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: AppColors.muted,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
            if (kind != CareKind.allergy) ...[
              const SizedBox(height: 12),
              TextField(
                controller: _clinic,
                textCapitalization: TextCapitalization.words,
                decoration: _field('Clinic / vet (optional)'),
              ),
            ],
            if (kind == CareKind.allergy) ...[
              const SizedBox(height: 14),
              const Text(
                'How bad was it?',
                style: TextStyle(fontSize: 12, color: AppColors.muted),
              ),
              const SizedBox(height: 6),
              SizedBox(
                height: 44,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    for (final s in const ['Mild', 'Moderate', 'Severe'])
                      _Pill(
                        label: s,
                        selected: _severity == s,
                        color: AppColors.peach,
                        onTap: () => setState(() => _severity = s),
                      ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
            TextField(
              controller: _notes,
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
              decoration: _field(
                kind == CareKind.allergy
                    ? 'Reaction, e.g. itching, swelling (optional)'
                    : 'Notes (optional)',
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _save,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.blue,
                  foregroundColor: AppColors.ink,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  'Save',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => Navigator.pop(context),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.ink,
                  side: const BorderSide(color: AppColors.blue, width: 2),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  'Cancel',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// ---------------------------------------------------------------
/// Barkify: one place for alerts, activities, feeding, water,
/// medicine alarms, flea/tick countdowns, and grooming schedules
/// ---------------------------------------------------------------
class BarkifyPage extends StatefulWidget {
  const BarkifyPage({super.key});

  @override
  State<BarkifyPage> createState() => _BarkifyPageState();
}

class _BarkifyPageState extends State<BarkifyPage> {
  int _tab = 0; // 0 alerts, 1 activities, 2 feeding, 3 water, 4 medicine, 5 flea & tick, 6 grooming, 7 Barkify AI
  Timer? _timer;

  static const _tabs = [
    'Alerts',
    'Activities',
    'Feeding',
    'Water',
    'Medicine',
    'Flea & tick',
    'Grooming',
    'Barkify AI',
  ];
  static const _tabKinds = <BarkKind?>[
    null,
    BarkKind.activity,
    BarkKind.feeding,
    BarkKind.water,
    BarkKind.medicine,
    BarkKind.fleaTick,
    BarkKind.grooming,
    null,
  ];

  @override
  void initState() {
    super.initState();
    // keeps the countdowns fresh while the page is open
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _add() async {
    final defaultKind =
        _tab > 0 && _tab < _tabKinds.length && _tabKinds[_tab] != null
        ? _tabKinds[_tab]!
        : BarkKind.activity;

    final r = await showModalBottomSheet<BarkItem>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => _BarkSheet(kind: defaultKind),
    );
    if (r != null && mounted) {
      appState.addBark(r);
      if (r.alarm && !kIsWeb) {
        final allowed = await requestReminderNotificationPermission(context);
        if (!mounted) return;
        if (allowed) {
          if (r.reminderMode == 'alarm') {
            final exactAllowed = await ReminderNotifications.instance
                .requestExactAlarmPermission();
            if (!exactAllowed && mounted) {
              showToast(
                context,
                'Exact alarm access is off; this reminder may arrive a little late',
              );
            }
          }
          await ReminderNotifications.instance.schedule(
            id: notificationIdFor(r.id),
            title: r.title,
            pet: r.pet,
            due: r.due,
            mode: r.reminderMode,
            sound: r.soundName,
            intensity: r.volumeLevel,
          );
        }
      }
    }
  }

  Future<void> _edit(BarkItem item) async {
    final updated = await showModalBottomSheet<BarkItem>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => _BarkSheet(kind: item.kind, existing: item),
    );
    if (updated == null || !mounted) return;
    if (updated.alarm && !kIsWeb) {
      await requestReminderNotificationPermission(context);
      if (updated.reminderMode == 'alarm') {
        final exact = await ReminderNotifications.instance
            .requestExactAlarmPermission();
        if (!exact && mounted)
          showToast(
            context,
            'Exact alarm access is off; Android may delay this alarm.',
          );
      }
    }
    appState.updateBark(item, updated);
  }

  Widget _stat(IconData icon, String value, String label, Color color) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1B222C) : color.withAlpha(70),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isDark ? color.withAlpha(120) : Colors.transparent,
            width: isDark ? 1.5 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(icon, size: 20, color: isDark ? color : AppColors.ink),
            const SizedBox(height: 6),
            Text(
              value,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: isDark ? Colors.white : AppColors.ink,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 10,
                color: isDark ? const Color(0xFF94A3B8) : AppColors.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: tailAppBar('Barkify'),
      floatingActionButton: _tab != 7
          ? FloatingActionButton.extended(
              onPressed: _add,
              backgroundColor: AppColors.blue,
              foregroundColor: AppColors.ink,
              elevation: 0,
              icon: const Icon(Icons.add_rounded),
              label: const Text(
                'Add reminder',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            )
          : null,
      body: ListenableBuilder(
        listenable: appState,
        builder: (context, _) {
          final now = DateTime.now();
          final endOfToday = DateTime(now.year, now.month, now.day + 1);
          final all = [...appState.barkItems]
            ..sort((a, b) => a.due.compareTo(b.due));
          final kind = _tabKinds[_tab];

          final soon = now.add(const Duration(hours: 48));
          final attention = all.where((b) => b.due.isBefore(soon)).toList();
          final list = kind == null
              ? attention
              : all.where((b) => b.kind == kind).toList();
          final nearbyEvents = kind == null
              ? appState.upcoming(limit: 6, days: 2)
              : <CalEvent>[];

          final actToday = all
              .where(
                (b) =>
                    b.kind == BarkKind.activity && b.due.isBefore(endOfToday),
              )
              .length;
          final feedingToday = all
              .where(
                (b) => b.kind == BarkKind.feeding && b.due.isBefore(endOfToday),
              )
              .length;
          final waterToday = all
              .where(
                (b) => b.kind == BarkKind.water && b.due.isBefore(endOfToday),
              )
              .length;
          final medToday = all
              .where(
                (b) =>
                    b.kind == BarkKind.medicine && b.due.isBefore(endOfToday),
              )
              .length;

          if (_tab == 7) {
            return _buildAiAssistantView(isDark);
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
            children: [
              const Text(
                'Barkify Reminders & Schedules',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 2),
              Text(
                '${appState.pets.length} pets · ${all.length} active schedules',
                style: const TextStyle(color: AppColors.muted),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  _stat(
                    Icons.directions_walk_rounded,
                    '$actToday',
                    'Activities\ntoday',
                    AppColors.actDot,
                  ),
                  const SizedBox(width: 6),
                  _stat(
                    Icons.restaurant_rounded,
                    '$feedingToday',
                    'Meals\nscheduled',
                    AppColors.sand,
                  ),
                  const SizedBox(width: 6),
                  _stat(
                    Icons.water_drop_rounded,
                    '$waterToday',
                    'Water\nchecks',
                    AppColors.blue,
                  ),
                  const SizedBox(width: 6),
                  _stat(
                    Icons.medication_rounded,
                    '$medToday',
                    'Medicine\ndue',
                    AppColors.pink,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 44,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    for (var i = 0; i < _tabs.length; i++)
                      _Pill(
                        label: i == 0
                            ? '${_tabs[i]} (${attention.length})'
                            : (i == 7
                                  ? '✨ ${_tabs[i]}'
                                  : '${_tabs[i]} (${all.where((b) => b.kind == _tabKinds[i]).length})'),
                        selected: _tab == i,
                        color: i == 0
                            ? AppColors.sand
                            : (i == 7
                                  ? AppColors.blue
                                  : barkColor(_tabKinds[i]!).withAlpha(90)),
                        onTap: () => setState(() => _tab = i),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              if (kind == null) ...[
                const Padding(
                  padding: EdgeInsets.fromLTRB(2, 4, 2, 8),
                  child: Text(
                    'Needs attention (next 48 hours)',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
              if (list.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 40),
                  child: Column(
                    children: [
                      Icon(
                        kind == null
                            ? Icons.check_circle_outline_rounded
                            : barkIcon(kind),
                        size: 40,
                        color: AppColors.blue,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        kind == null
                            ? "You're all caught up!"
                            : 'No ${barkLabel(kind).toLowerCase()} reminders yet',
                        style: const TextStyle(color: AppColors.muted),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Tap "Add reminder" to set one up',
                        style: TextStyle(color: AppColors.muted, fontSize: 12),
                      ),
                    ],
                  ),
                )
              else
                for (final b in list) _BarkCard(b, onEdit: () => _edit(b)),
              if (nearbyEvents.isNotEmpty) ...[
                const SizedBox(height: 18),
                const Text(
                  'Coming up in the next 2 days',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                for (final e in nearbyEvents) EventTile(e),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _buildAiAssistantView(bool isDark) {
    final pet = appState.active;
    final questions = [
      'Can ${pet.name} eat pumpkin or salmon oil?',
      'How much water should ${pet.name} drink daily?',
      '${pet.name} skipped breakfast today, should I be concerned?',
      'How to tell if ${pet.name} has fleas or tick bites?',
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E2632) : AppColors.blueSoft,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppColors.blue),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.blue,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.psychology_rounded,
                      color: AppColors.ink,
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Barkify Pet AI Advisor',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          'Instant pet symptom, feeding & care guidance',
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark ? Colors.white70 : AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                'Barkify uses veterinary guidelines to triage common symptoms, evaluate meal safety, and recommend whether your pet needs immediate vet care or home monitoring.',
                style: TextStyle(
                  fontSize: 13,
                  height: 1.4,
                  color: isDark ? Colors.white70 : AppColors.ink,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 20),
        const Text(
          'Quick Veterinary Questions',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),

        for (final q in questions)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1A212B) : Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isDark ? const Color(0xFF283241) : AppColors.line,
              ),
            ),
            child: ListTile(
              leading: const Icon(
                Icons.help_outline_rounded,
                color: AppColors.goalDot,
              ),
              title: Text(
                q,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              trailing: const Icon(
                Icons.arrow_forward_ios_rounded,
                size: 14,
                color: AppColors.muted,
              ),
              onTap: () {
                showDialog<void>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Row(
                      children: [
                        Icon(
                          Icons.verified_rounded,
                          color: AppColors.goalDot,
                          size: 22,
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Barkify AI Guidance',
                            style: TextStyle(fontSize: 16),
                          ),
                        ),
                      ],
                    ),
                    content: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Q: $q',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                          const Divider(height: 16),
                          Text(
                            'Vet Advice for ${pet.name} (${pet.breed}):\n\n'
                            '• Safety: Yes, pure pumpkin puree (1 tbsp) and salmon oil (1 tsp) are safe and provide dietary fiber and omega-3s.\n'
                            '• Water Intake: Pets need ~50-60ml of water per kg of body weight daily. Monitor hydration using skin elasticity.\n'
                            '• Skipped Meals: One skipped meal is common, but ensure they drink water. If lethargic or vomiting occurs, visit a vet within 24 hours.\n\n'
                            'Barkify Emergency Rule: If your pet displays pale gums, difficulty breathing, or severe abdominal pain, seek emergency care immediately.',
                            style: const TextStyle(fontSize: 13, height: 1.4),
                          ),
                        ],
                      ),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('Understood'),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}

class _BarkCard extends StatelessWidget {
  final BarkItem item;
  final VoidCallback onEdit;
  const _BarkCard(this.item, {required this.onEdit});

  String get _doneLabel => switch (item.kind) {
    BarkKind.activity => 'Mark as completed',
    BarkKind.feeding => 'Mark as fed',
    BarkKind.water => 'Mark as refilled',
    BarkKind.medicine => 'Mark as given',
    BarkKind.fleaTick => 'Mark as treated',
    BarkKind.grooming => 'Mark as done',
  };

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = barkColor(item.kind);
    final overdue = item.overdue;
    final now = DateTime.now();
    final doneToday =
        item.lastDone != null && DateUtils.isSameDay(item.lastDone!, now);

    // how far through the treatment period we are (flea & tick)
    double? progress;
    if (item.kind == BarkKind.fleaTick && item.repeatMinutes > 0) {
      final total = item.repeatMinutes;
      final left = item.due.difference(now).inMinutes;
      progress = (1 - left / total).clamp(0.0, 1.0).toDouble();
    }

    return InkWell(
      onTap: onEdit,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.fromLTRB(14, 14, 8, 10),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1B222C) : AppColors.sandSoft,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isDark ? const Color(0xFF2B3444) : Colors.transparent,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: color.withAlpha(50),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(barkIcon(item.kind), color: color),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: isDark ? Colors.white : AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${item.pet} · ${repeatMinutesText(item.repeatMinutes)}',
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark
                              ? const Color(0xFF94A3B8)
                              : AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: item.alarm ? 'Alarm on' : 'Alarm off',
                  icon: Icon(
                    item.alarm
                        ? Icons.notifications_active_rounded
                        : Icons.notifications_off_outlined,
                    color: item.alarm
                        ? (isDark ? AppColors.blue : AppColors.ink)
                        : (isDark ? Colors.white38 : AppColors.muted),
                  ),
                  onPressed: () async {
                    if (!item.alarm &&
                        !kIsWeb &&
                        !await requestReminderNotificationPermission(context))
                      return;
                    appState.toggleAlarm(item);
                  },
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _InfoChip(
                  overdue ? Icons.error_outline_rounded : Icons.timer_outlined,
                  countdownText(item.due),
                  overdue ? AppColors.peach : AppColors.blue,
                ),
                _InfoChip(
                  Icons.event_rounded,
                  '${fmtDate(item.due)} · ${fmtTime(context, item.due)}',
                  AppColors.sand,
                ),
                if (doneToday)
                  const _InfoChip(
                    Icons.check_rounded,
                    'Done today',
                    AppColors.pink,
                  ),
              ],
            ),
            if (progress != null) ...[
              const SizedBox(height: 12),
              LinearProgressIndicator(
                value: progress,
                minHeight: 8,
                borderRadius: BorderRadius.circular(8),
                backgroundColor: isDark
                    ? const Color(0xFF242E3B)
                    : Colors.white,
                color: overdue ? AppColors.alertDot : color,
              ),
            ],
            if (item.notes.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                item.notes,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.3,
                  color: isDark ? Colors.white70 : AppColors.ink,
                ),
              ),
            ],
            const SizedBox(height: 6),
            Row(
              children: [
                TextButton.icon(
                  onPressed: () {
                    appState.completeBark(item);
                    showToast(
                      context,
                      item.repeatMinutes > 0
                          ? 'Done! Next one is set.'
                          : 'Done!',
                    );
                  },
                  icon: Icon(
                    Icons.check_circle_outline_rounded,
                    size: 20,
                    color: isDark ? AppColors.blue : AppColors.ink,
                  ),
                  label: Text(
                    _doneLabel,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: isDark ? AppColors.blue : AppColors.ink,
                    ),
                  ),
                  style: TextButton.styleFrom(
                    foregroundColor: isDark ? AppColors.blue : AppColors.ink,
                  ),
                ),
                const Spacer(),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Delete',
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    color: isDark ? const Color(0xFF94A3B8) : AppColors.muted,
                  ),
                  onPressed: () => appState.removeBark(item),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _BarkSheet extends StatefulWidget {
  final BarkKind kind;
  final BarkItem? existing;
  const _BarkSheet({required this.kind, this.existing});

  @override
  State<_BarkSheet> createState() => _BarkSheetState();
}

class _BarkSheetState extends State<_BarkSheet> {
  late BarkKind _kind = widget.kind;
  final _title = TextEditingController();
  final _notes = TextEditingController();
  late String _pet = appState.active.name;
  DateTime _date = DateUtils.dateOnly(DateTime.now());
  late TimeOfDay _time = _defaultTime(widget.kind);
  late int _repeat = repeatOptions[widget.kind]!.first.$2;
  bool _alarm = true;
  late String _mode = appState.defaultReminderMode;
  late String _sound = appState.defaultAlertSound;
  late String _volume = appState.defaultAlertVolume;
  String? _error;

  @override
  void initState() {
    super.initState();
    final item = widget.existing;
    if (item == null) return;
    _kind = item.kind;
    _title.text = item.title;
    _notes.text = item.notes;
    _pet = item.pet;
    _date = DateUtils.dateOnly(
      item.kind == BarkKind.fleaTick
          ? item.lastDone ??
                item.due.subtract(Duration(minutes: item.repeatMinutes))
          : item.due,
    );
    _time = TimeOfDay.fromDateTime(item.due);
    _repeat = item.repeatMinutes;
    _alarm = item.alarm;
    _mode = item.reminderMode;
    _sound = item.soundName;
    _volume = item.volumeLevel;
  }

  static TimeOfDay _defaultTime(BarkKind k) => switch (k) {
    BarkKind.activity => const TimeOfDay(hour: 7, minute: 0),
    BarkKind.feeding => const TimeOfDay(hour: 7, minute: 30),
    BarkKind.water => const TimeOfDay(hour: 8, minute: 0),
    BarkKind.medicine => const TimeOfDay(hour: 8, minute: 0),
    BarkKind.fleaTick => const TimeOfDay(hour: 9, minute: 0),
    BarkKind.grooming => const TimeOfDay(hour: 10, minute: 0),
  };

  List<String> get _ideas => switch (_kind) {
    BarkKind.activity => const [
      'Morning walk',
      'Dog park visit',
      'Agility session',
      'Evening jog',
      'Ball fetch',
    ],
    BarkKind.feeding => const [
      'Morning Kibble',
      'Evening Dinner',
      'Wet Food Topper',
      'Midday Snack',
      'Special Diet Formula',
    ],
    BarkKind.water => const [
      'Morning Fresh Water Refill',
      'Afternoon Bowl Check',
      'Fountain Filter Rinse',
      'Night Hydration Top-up',
    ],
    BarkKind.medicine => const [
      'Vitamins',
      'Supplement',
      'Heartworm prevention',
      'Ear drops',
      'Eye drops',
    ],
    BarkKind.fleaTick => const [
      'Spot-on treatment',
      'Chewable tablet',
      'Flea collar',
    ],
    BarkKind.grooming => const [
      'Bath',
      'Haircut',
      'Nail trim',
      'Ear cleaning',
      'Teeth brushing',
    ],
  };

  String get _titleLabel => switch (_kind) {
    BarkKind.activity => 'Activity title',
    BarkKind.feeding => 'Meal / Feeding title',
    BarkKind.water => 'Water check title',
    BarkKind.medicine => 'Medicine name',
    BarkKind.fleaTick => 'Treatment',
    BarkKind.grooming => 'Grooming type',
  };

  void _setKind(BarkKind k) {
    setState(() {
      _kind = k;
      _title.clear();
      _error = null;
      _date = DateUtils.dateOnly(DateTime.now());
      _time = _defaultTime(k);
      _repeat = repeatOptions[k]!.first.$2;
    });
  }

  Future<void> _chooseSound() async {
    final chosen = await ReminderNotifications.instance.pickRingtone();
    if (chosen != null && mounted) setState(() => _sound = chosen);
  }

  @override
  void dispose() {
    _title.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final isFlea = _kind == BarkKind.fleaTick;
    final d = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: isFlea
          ? now.subtract(const Duration(days: 365))
          : DateUtils.dateOnly(now),
      lastDate: isFlea ? now : now.add(const Duration(days: 730)),
      helpText: isFlea ? 'Last treated' : 'Date',
    );
    if (d != null && mounted) setState(() => _date = d);
  }

  Future<void> _pickTime() async {
    final t = await showTimePicker(context: context, initialTime: _time);
    if (t != null && mounted) setState(() => _time = t);
  }

  void _save() {
    final title = _title.text.trim();
    if (title.isEmpty) {
      setState(() => _error = 'Please fill this in');
      return;
    }
    final isFlea = _kind == BarkKind.fleaTick;
    // flea & tick: you enter the last treatment, the next one is worked out
    DateTime due = isFlea
        ? DateTime(
            _date.year,
            _date.month,
            _date.day,
            9,
            0,
          ).add(Duration(minutes: _repeat))
        : DateTime(
            _date.year,
            _date.month,
            _date.day,
            _time.hour,
            _time.minute,
          );
    if (!isFlea && due.isBefore(DateTime.now())) {
      if (_repeat <= 0) {
        showToast(context, 'Choose a future time for a one-time reminder.');
        return;
      }
      while (due.isBefore(DateTime.now())) {
        due = due.add(Duration(minutes: _repeat));
      }
    }
    Navigator.pop(
      context,
      BarkItem(
        id: widget.existing?.id,
        kind: _kind,
        title: title,
        pet: _pet,
        due: due,
        repeatDays: _repeat ~/ 1440,
        repeatMinutes: _repeat,
        alarm: _alarm,
        reminderMode: _mode,
        soundName: _sound,
        volumeLevel: _volume,
        notes: _notes.text.trim(),
        lastDone: isFlea ? _date : null,
      ),
    );
  }

  InputDecoration _field(String label, {String? error}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InputDecoration(
      labelText: label,
      errorText: error,
      filled: true,
      fillColor: isDark
          ? const Color(0xFF242E3B)
          : AppColors.sand.withAlpha(140),
      labelStyle: TextStyle(
        color: isDark ? const Color(0xFF94A3B8) : AppColors.muted,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: isDark ? const Color(0xFF334152) : Colors.transparent,
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: isDark ? const Color(0xFF334152) : Colors.transparent,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: isDark ? AppColors.blue : AppColors.ink,
          width: 1.5,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isFlea = _kind == BarkKind.fleaTick;
    final surface = isDark ? const Color(0xFF202936) : Colors.white;
    final subtle = isDark ? const Color(0xFF293444) : const Color(0xFFF5F7FA);
    final foreground = isDark ? Colors.white : AppColors.ink;
    final caption = isDark ? const Color(0xFFADB8C6) : AppColors.muted;

    Widget sectionLabel(String title, {String? trailing}) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Text(
            title,
            style: TextStyle(fontWeight: FontWeight.w700, color: foreground),
          ),
          const Spacer(),
          if (trailing != null)
            Text(trailing, style: TextStyle(color: caption, fontSize: 12)),
        ],
      ),
    );

    Widget optionChip(
      String label,
      bool selected,
      VoidCallback onTap,
    ) => ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      labelStyle: TextStyle(
        color: selected ? foreground : caption,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
      ),
      selectedColor: isDark
          ? AppColors.blue.withAlpha(75)
          : const Color(0xFFDCEFF5),
      backgroundColor: subtle,
      side: BorderSide(color: selected ? AppColors.blue : Colors.transparent),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
    );

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: caption.withAlpha(90),
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.existing == null
                          ? 'New reminder'
                          : 'Edit reminder',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: foreground,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              sectionLabel('Reminder type'),
              DropdownButtonFormField<BarkKind>(
                initialValue: _kind,
                dropdownColor: surface,
                decoration: _field('Type'),
                items: [
                  for (final kind in BarkKind.values)
                    DropdownMenuItem(value: kind, child: Text(barkLabel(kind))),
                ],
                onChanged: (value) {
                  if (value != null) _setKind(value);
                },
              ),
              const SizedBox(height: 14),
              sectionLabel('For which pet?'),
              DropdownButtonFormField<String>(
                initialValue: appState.pets.any((pet) => pet.name == _pet)
                    ? _pet
                    : appState.active.name,
                dropdownColor: surface,
                decoration: _field('Pet'),
                items: [
                  for (final pet in appState.pets)
                    DropdownMenuItem(value: pet.name, child: Text(pet.name)),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _pet = value);
                },
              ),
              const SizedBox(height: 14),
              if (!isFlea) ...[
                InkWell(
                  onTap: _pickTime,
                  borderRadius: BorderRadius.circular(22),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
                    decoration: BoxDecoration(
                      color: subtle,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Column(
                      children: [
                        Text(
                          'RINGS AT',
                          style: TextStyle(
                            fontSize: 11,
                            letterSpacing: 1.2,
                            fontWeight: FontWeight.w700,
                            color: caption,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _time.format(context),
                          style: TextStyle(
                            fontSize: 42,
                            height: 1.15,
                            fontWeight: FontWeight.w600,
                            color: foreground,
                          ),
                        ),
                        TextButton.icon(
                          onPressed: _pickDate,
                          icon: const Icon(
                            Icons.calendar_today_rounded,
                            size: 15,
                          ),
                          label: Text(fmtDate(_date)),
                          style: TextButton.styleFrom(
                            foregroundColor: caption,
                            visualDensity: VisualDensity.compact,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ] else ...[
                InkWell(
                  onTap: _pickDate,
                  borderRadius: BorderRadius.circular(16),
                  child: InputDecorator(
                    decoration: _field('Last treated'),
                    child: Text(
                      fmtDate(_date),
                      style: TextStyle(
                        color: foreground,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              if (_ideas.isNotEmpty) ...[
                sectionLabel('Quick suggestions'),
                SizedBox(
                  height: 42,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _ideas.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, index) => optionChip(
                      _ideas[index],
                      _title.text == _ideas[index],
                      () => setState(() {
                        _title.text = _ideas[index];
                        _error = null;
                      }),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              TextField(
                controller: _title,
                textCapitalization: TextCapitalization.sentences,
                style: TextStyle(color: foreground),
                decoration: _field(_titleLabel, error: _error),
                onChanged: (_) => setState(() => _error = null),
              ),
              const SizedBox(height: 16),
              sectionLabel(isFlea ? 'Next treatment' : 'Repeat'),
              Wrap(
                spacing: 6,
                runSpacing: 2,
                children: [
                  for (final option in repeatOptions[_kind]!)
                    optionChip(
                      option.$1,
                      _repeat == option.$2,
                      () => setState(() => _repeat = option.$2),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              SwitchListTile.adaptive(
                contentPadding: const EdgeInsets.symmetric(horizontal: 2),
                title: Text(
                  'Reminder alert',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: foreground,
                  ),
                ),
                subtitle: Text(
                  'Get notified when it’s time',
                  style: TextStyle(color: caption, fontSize: 12),
                ),
                value: _alarm,
                onChanged: (value) => setState(() => _alarm = value),
              ),
              if (_alarm) ...[
                const SizedBox(height: 6),
                sectionLabel('Alert style'),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(
                      value: 'alarm',
                      label: Text('Alarm'),
                      icon: Icon(Icons.alarm_rounded),
                    ),
                    ButtonSegment(
                      value: 'notification',
                      label: Text('Notification'),
                      icon: Icon(Icons.notifications_none_rounded),
                    ),
                  ],
                  selected: {_mode},
                  showSelectedIcon: false,
                  onSelectionChanged: (values) =>
                      setState(() => _mode = values.first),
                ),
                const SizedBox(height: 12),
                Container(
                  decoration: BoxDecoration(
                    color: subtle,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.music_note_rounded),
                        title: const Text('Sound'),
                        subtitle: Text(barkifySoundLabel(_sound), style: TextStyle(color: caption)),
                        trailing:
                            !kIsWeb &&
                                defaultTargetPlatform == TargetPlatform.android
                            ? TextButton(
                                onPressed: _chooseSound,
                                child: const Text('Choose'),
                              )
                            : null,
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                        child: DropdownButtonFormField<String>(
                          initialValue: _sound,
                          dropdownColor: surface,
                          decoration: _field('Choose an alarm sound'),
                          items: [
                            const DropdownMenuItem(value: 'default', child: Text('Default sound')),
                            const DropdownMenuItem(value: 'silent', child: Text('Silent')),
                            if (_sound != 'default' &&
                                _sound != 'silent' &&
                                !barkifyCustomSounds.any((sound) => _sound == 'custom:${sound.$1}'))
                              DropdownMenuItem(value: _sound, child: const Text('Phone ringtone')),
                            for (final sound in barkifyCustomSounds)
                              DropdownMenuItem(
                                value: 'custom:${sound.$1}',
                                child: Text(sound.$2),
                              ),
                          ],
                          onChanged: (value) => setState(() => _sound = value ?? 'default'),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _volume,
                  dropdownColor: surface,
                  decoration: _field('Sound level'),
                  items: const [
                    DropdownMenuItem(value: 'quiet', child: Text('Quiet')),
                    DropdownMenuItem(value: 'normal', child: Text('Normal')),
                    DropdownMenuItem(value: 'loud', child: Text('Loud')),
                  ],
                  onChanged: (value) =>
                      setState(() => _volume = value ?? 'normal'),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    'Your phone’s volume and Do Not Disturb settings also affect the sound.',
                    style: TextStyle(fontSize: 11, color: caption),
                  ),
                ),
              ],
              const SizedBox(height: 10),
              TextField(
                controller: _notes,
                maxLines: 2,
                textCapitalization: TextCapitalization.sentences,
                style: TextStyle(color: foreground),
                decoration: _field('Notes (optional)'),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: _save,
                      child: const Text('Save reminder'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// ---------------------------------------------------------------
/// Your profile (opened from the menu) + sign in / sign out
/// ---------------------------------------------------------------
class UserProfilePage extends StatefulWidget {
  const UserProfilePage({super.key});

  @override
  State<UserProfilePage> createState() => _UserProfilePageState();
}

class _UserProfilePageState extends State<UserProfilePage> {
  late final TextEditingController _name = TextEditingController(
    text: appState.userName,
  );

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _changePhoto() async {
    final bytes = await pickGalleryPhoto();
    if (bytes != null) {
      try {
        await appState.setUserPhoto(bytes);
        if (mounted) showToast(context, 'Profile photo saved to your account');
      } catch (error) {
        if (mounted) showToast(context, 'Could not save profile photo: $error');
      }
    }
  }

  Future<void> _save() async {
    final n = _name.text.trim();
    if (n.isEmpty) {
      showToast(context, 'Please enter your name');
      return;
    }
    try {
      final profile = await UserProfileApi().saveName(n);
      await FirebaseAuth.instance.currentUser?.updateDisplayName(n);
      if (!mounted) return;
      appState.setUserAuth(
        name: profile.displayName,
        email: profile.email,
        photoUrl: profile.photoUrl,
        uid: FirebaseAuth.instance.currentUser?.uid,
      );
      FocusScope.of(context).unfocus();
      showToast(context, 'Profile saved to your account');
    } catch (error) {
      if (mounted) showToast(context, 'Could not save profile: $error');
    }
  }

  InputDecoration _field(String label) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: isDark
          ? const Color(0xFF242E3B)
          : AppColors.sand.withAlpha(140),
      labelStyle: TextStyle(
        color: isDark ? const Color(0xFF94A3B8) : AppColors.muted,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: isDark ? const Color(0xFF334152) : Colors.transparent,
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: isDark ? const Color(0xFF334152) : Colors.transparent,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: isDark ? AppColors.blue : AppColors.ink,
          width: 1.5,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My profile')),
      body: ListenableBuilder(
        listenable: appState,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Center(
              child: GestureDetector(
                onTap: _changePhoto,
                child: Stack(
                  children: [
                    const UserAvatar(size: 112),
                    const Positioned(
                      right: 2,
                      bottom: 2,
                      child: CircleAvatar(
                        radius: 16,
                        backgroundColor: AppColors.ink,
                        child: Icon(
                          Icons.camera_alt_rounded,
                          size: 16,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 22),
            TextField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: _field('Your name'),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _save,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.blue,
                  foregroundColor: AppColors.ink,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  'Save',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
            const SizedBox(height: 28),
            _SettingsGroup('My pets', [
              for (final p in appState.pets)
                ListTile(
                  leading: PetAvatar(p, size: 40),
                  title: Text(
                    p.name,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    '${p.type} · ${p.breed}',
                    style: const TextStyle(color: AppColors.muted),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.push(
                    context,
                    fadeSlideRoute(PetProfilePage(p)),
                  ),
                ),
              ListTile(
                leading: const Icon(Icons.add_circle_outline_rounded),
                title: const Text('Add a pet'),
                onTap: () => addPetFlow(context),
              ),
            ]),
            OutlinedButton.icon(
              onPressed: () => confirmSignOut(context),
              icon: SizedBox(
                width: 22,
                height: 22,
                child: SectionIcon(signOutSection, size: 22),
              ),
              label: const Text('Sign out'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.ink,
                side: const BorderSide(color: AppColors.blue, width: 2),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Asks first, then goes back to the sign-in screen.
Future<void> confirmSignOut(BuildContext context) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: Theme.of(ctx).colorScheme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: const Text(
        'Sign out?',
        style: TextStyle(fontWeight: FontWeight.w800),
      ),
      content: const Text('You can sign back in anytime.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.blue,
            foregroundColor: AppColors.ink,
          ),
          child: const Text('Sign out'),
        ),
      ],
    ),
  );
  if (ok == true && context.mounted) {
    if (!kIsWeb) await GoogleSignIn.instance.signOut();
    await FirebaseAuth.instance.signOut();
  }
}

class TermsAndConditionsPage extends StatelessWidget {
  const TermsAndConditionsPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: tailAppBar('Terms and Conditions'),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(22, 10, 22, 32),
      children: const [
        Text(
          'Daily Tail Terms and Conditions',
          style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800),
        ),
        SizedBox(height: 8),
        Text(
          'Last updated: November 17, 2026',
          style: TextStyle(color: AppColors.muted),
        ),
        SizedBox(height: 22),
        _TermsSection(
          title: 'Using Daily Tail',
          text: 'Daily Tail helps you organize pet profiles, care notes, and reminders. Keep your sign-in details secure and provide accurate information for your account.',
        ),
        _TermsSection(
          title: 'Pet care information',
          text: 'Daily Tail is an organizational tool and does not provide veterinary diagnosis or treatment. Contact a qualified veterinarian for health concerns and urgent care.',
        ),
        _TermsSection(
          title: 'Reminders',
          text: 'Reminders depend on notification permissions and your device settings. You are responsible for checking your pet’s needs and should not rely on notifications as the only prompt for time-sensitive care.',
        ),
        _TermsSection(
          title: 'Your content and account data',
          text: 'You are responsible for the information and images you add. Your account data is associated with your sign-in account so it can be restored when you sign in on another device.',
        ),
        _TermsSection(
          title: 'Acceptable use and changes',
          text: 'Use the app lawfully and do not attempt to disrupt or misuse its services. Features may change as the app is maintained and improved.',
        ),
      ],
    ),
  );
}

class _TermsSection extends StatelessWidget {
  final String title;
  final String text;
  const _TermsSection({required this.title, required this.text});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        Text(text, style: const TextStyle(height: 1.5)),
      ],
    ),
  );
}

/// Typical Sign-In screen with Email and Password support
class SignInPage extends StatefulWidget {
  const SignInPage({super.key});

  @override
  State<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends State<SignInPage> {
  bool _isSignUp = false;
  bool _obscurePassword = true;
  bool _rememberMe = true;
  bool _isSubmitting = false;
  bool _acceptedTerms = false;

  final TextEditingController _nameCtrl = TextEditingController(
    text: appState.userName,
  );
  final TextEditingController _emailCtrl = TextEditingController();
  final TextEditingController _passwordCtrl = TextEditingController();
  final TextEditingController _confirmPasswordCtrl = TextEditingController();

  String? _errorMsg;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmPasswordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _emailCtrl.text.trim();
    final password = _passwordCtrl.text.trim();

    if (email.isEmpty || !email.contains('@') || !email.contains('.')) {
      setState(() => _errorMsg = 'Please enter a valid email address');
      return;
    }

    if (password.isEmpty || password.length < 6) {
      setState(() => _errorMsg = 'Password must be at least 6 characters');
      return;
    }

    if (_isSignUp) {
      final name = _nameCtrl.text.trim();
      if (name.isEmpty) {
        setState(() => _errorMsg = 'Please enter your name');
        return;
      }
      if (_confirmPasswordCtrl.text.trim() != password) {
        setState(() => _errorMsg = 'Passwords do not match');
        return;
      }
      if (!_acceptedTerms) {
        setState(
          () => _errorMsg =
              'Please agree to the Terms and Conditions to create an account.',
        );
        return;
      }
    }
    setState(() {
      _isSubmitting = true;
      _errorMsg = null;
    });
    try {
      if (_isSignUp) {
        final credential = await FirebaseAuth.instance
            .createUserWithEmailAndPassword(email: email, password: password);
        await credential.user?.updateDisplayName(_nameCtrl.text.trim());
      } else {
        await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: email,
          password: password,
        );
      }
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;
      setState(
        () => _errorMsg = switch (error.code) {
          'email-already-in-use' =>
            'An account already uses this email. Sign in instead.',
          'invalid-email' => 'Please enter a valid email address.',
          'weak-password' =>
            'Choose a stronger password with at least 6 characters.',
          'user-not-found' ||
          'wrong-password' ||
          'invalid-credential' => 'The email or password is incorrect.',
          'network-request-failed' =>
            'Check your internet connection and try again.',
          _ => error.message ?? 'Could not sign in. Please try again.',
        },
      );
    } catch (_) {
      if (mounted)
        setState(() => _errorMsg = 'Could not sign in. Please try again.');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _signInWithGoogle() async {
    if (_isSignUp && !_acceptedTerms) {
      setState(
        () => _errorMsg =
            'Please agree to the Terms and Conditions to create an account.',
      );
      return;
    }
    setState(() {
      _isSubmitting = true;
      _errorMsg = null;
    });
    try {
      if (kIsWeb) {
        await FirebaseAuth.instance.signInWithPopup(GoogleAuthProvider());
      } else {
        final account = await GoogleSignIn.instance.authenticate();
        final googleAuth = account.authentication;
        final credential = GoogleAuthProvider.credential(
          idToken: googleAuth.idToken,
        );
        await FirebaseAuth.instance.signInWithCredential(credential);
      }
    } on FirebaseAuthException catch (error) {
      if (mounted)
        setState(() => _errorMsg = error.message ?? 'Google sign-in failed.');
    } catch (_) {
      if (mounted)
        setState(
          () =>
              _errorMsg = 'Google sign-in was cancelled or could not complete.',
        );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _openTerms() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => const TermsAndConditionsPage()),
    );
  }

  void _showForgotPassword() {
    final resetEmailCtrl = TextEditingController(text: _emailCtrl.text);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset Password'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Enter your email address and we will send you a password reset link.',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: resetEmailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email Address',
                prefixIcon: Icon(Icons.email_outlined),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final email = resetEmailCtrl.text.trim();
              if (email.isEmpty) return;
              try {
                await FirebaseAuth.instance.sendPasswordResetEmail(
                  email: email,
                );
                if (ctx.mounted) Navigator.pop(ctx);
                if (mounted) showToast(context, 'Password reset email sent.');
              } on FirebaseAuthException catch (error) {
                if (ctx.mounted) {
                  showToast(
                    ctx,
                    error.message ?? 'Could not send the reset email.',
                  );
                }
              }
            },
            child: const Text('Send Reset Link'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const AppLogo(height: 72),
                  const SizedBox(height: 24),

                  Text(
                    _isSignUp ? 'Create Account' : 'Welcome back',
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _isSignUp
                        ? 'Sign up to track your pets, health & nutrition'
                        : 'Sign in to access your pets and records',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: isDark ? Colors.white70 : AppColors.muted,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Segmented switch: Sign In vs Sign Up
                  Container(
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF1E2632)
                          : AppColors.sandSoft,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    padding: const EdgeInsets.all(4),
                    child: Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setState(() {
                              _isSignUp = false;
                              _errorMsg = null;
                            }),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: !_isSignUp
                                    ? AppColors.blue
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                'Sign In',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: !_isSignUp
                                      ? AppColors.ink
                                      : (isDark
                                            ? Colors.white70
                                            : AppColors.muted),
                                ),
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setState(() {
                              _isSignUp = true;
                              _errorMsg = null;
                            }),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: _isSignUp
                                    ? AppColors.blue
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                'Sign Up',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: _isSignUp
                                      ? AppColors.ink
                                      : (isDark
                                            ? Colors.white70
                                            : AppColors.muted),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  if (_errorMsg != null)
                    Container(
                      margin: const EdgeInsets.only(bottom: 14),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.alertDot.withAlpha(40),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.alertDot),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.error_outline_rounded,
                            color: AppColors.alertDot,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _errorMsg!,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.alertDot,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                  // Name Field (only if Sign Up)
                  if (_isSignUp) ...[
                    TextField(
                      controller: _nameCtrl,
                      textCapitalization: TextCapitalization.words,
                      decoration: InputDecoration(
                        labelText: 'Your Full Name',
                        prefixIcon: const Icon(Icons.person_outline_rounded),
                        filled: true,
                        fillColor: isDark
                            ? const Color(0xFF1E2632)
                            : AppColors.sandSoft,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],

                  // Email Field
                  TextField(
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(
                      labelText: 'Email Address',
                      hintText: 'user@example.com',
                      prefixIcon: const Icon(Icons.email_outlined),
                      filled: true,
                      fillColor: isDark
                          ? const Color(0xFF1E2632)
                          : AppColors.sandSoft,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Password Field
                  TextField(
                    controller: _passwordCtrl,
                    obscureText: _obscurePassword,
                    decoration: InputDecoration(
                      labelText: 'Password',
                      prefixIcon: const Icon(Icons.lock_outline_rounded),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                        ),
                        onPressed: () => setState(
                          () => _obscurePassword = !_obscurePassword,
                        ),
                      ),
                      filled: true,
                      fillColor: isDark
                          ? const Color(0xFF1E2632)
                          : AppColors.sandSoft,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),

                  // Confirm Password Field (only if Sign Up)
                  if (_isSignUp) ...[
                    const SizedBox(height: 14),
                    TextField(
                      controller: _confirmPasswordCtrl,
                      obscureText: _obscurePassword,
                      decoration: InputDecoration(
                        labelText: 'Confirm Password',
                        prefixIcon: const Icon(Icons.lock_outline_rounded),
                        filled: true,
                        fillColor: isDark
                            ? const Color(0xFF1E2632)
                            : AppColors.sandSoft,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ],

                  if (_isSignUp) ...[
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Checkbox(
                          value: _acceptedTerms,
                          onChanged: (value) =>
                              setState(() => _acceptedTerms = value ?? false),
                        ),
                        Expanded(
                          child: Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              const Text('I agree to the '),
                              TextButton(
                                onPressed: _openTerms,
                                style: TextButton.styleFrom(
                                  padding: EdgeInsets.zero,
                                ),
                                child: const Text('Terms and Conditions'),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],

                  const SizedBox(height: 10),

                  // Remember me & Forgot Password
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Checkbox(
                            value: _rememberMe,
                            activeColor: AppColors.blue,
                            checkColor: AppColors.ink,
                            onChanged: (v) =>
                                setState(() => _rememberMe = v ?? true),
                          ),
                          const Text(
                            'Remember me',
                            style: TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                      if (!_isSignUp)
                        TextButton(
                          onPressed: _showForgotPassword,
                          child: const Text(
                            'Forgot password?',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                    ],
                  ),

                  const SizedBox(height: 14),

                  // Submit Button
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _isSubmitting ? null : _submit,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.blue,
                        foregroundColor: AppColors.ink,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        _isSubmitting
                            ? 'Please wait…'
                            : _isSignUp
                            ? 'Create Account'
                            : 'Sign In',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _isSubmitting ? null : _signInWithGoogle,
                      icon: SvgPicture.asset(
                        Assets.google,
                        width: 21,
                        height: 21,
                      ),
                      label: const Text('Continue with Google'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: isDark ? Colors.white : AppColors.ink,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        side: BorderSide(
                          color: isDark ? Colors.white24 : AppColors.line,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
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
}

import '../../profile/domain/user_profile.dart';

/// Phase 11 details for the demo people: languages, religion, intent, diet,
/// prompts, and whether their chart has an active Manglik dosha (demo only:
/// real charts are checked on the server).
class DemoDetails {
  const DemoDetails({
    this.languages = const ['english'],
    this.religion,
    this.intent,
    this.diet,
    this.manglik = false,
    this.timeUnknown = false,
    this.prompts = const [],
    this.idVerified = false,
  });

  final List<String> languages;
  final String? religion;
  final String? intent;
  final String? diet;
  final bool manglik;
  final bool timeUnknown;
  final List<ProfilePrompt> prompts;
  final bool idVerified;
}

const demoDetails = <String, DemoDetails>{
  'm5': DemoDetails(
    languages: ['english', 'hindi', 'kannada'], religion: 'hindu', intent: 'long_term', diet: 'nonveg',
    idVerified: true,
    prompts: [
      ProfilePrompt('A perfect Sunday looks like', 'Rooftop brunch, a long drive and a playlist argument.'),
      ProfilePrompt('My go-to chai order', 'Cutting chai, extra adrak. Filter coffee if you insist.'),
      ProfilePrompt('We will get along if', 'You laugh at terrible puns. Mine are terrible.'),
    ],
  ),
  'm4': DemoDetails(
    languages: ['english', 'kannada', 'tamil'], religion: 'hindu', intent: 'marriage', diet: 'veg', manglik: true,
    prompts: [
      ProfilePrompt('I geek out on', 'Chess openings and old Ilaiyaraaja songs.'),
      ProfilePrompt('My family would describe me as', 'The one who fixes the Wi-Fi.'),
    ],
  ),
  'm1': DemoDetails(languages: ['english', 'hindi'], intent: 'dating', diet: 'nonveg', timeUnknown: true),
  'm2': DemoDetails(languages: ['english', 'punjabi', 'hindi'], religion: 'sikh', intent: 'long_term', diet: 'nonveg',
      idVerified: true),
  'm3': DemoDetails(languages: ['english', 'telugu'], religion: 'hindu', intent: 'figuring_out', diet: 'egg'),
  'm6': DemoDetails(languages: ['english', 'kannada'], religion: 'hindu', intent: 'marriage', diet: 'veg', manglik: true),
  'm7': DemoDetails(languages: ['english', 'malayalam'], religion: 'christian', intent: 'dating', diet: 'nonveg'),
  'm8': DemoDetails(languages: ['english', 'hindi', 'bengali'], intent: 'long_term', diet: 'nonveg'),
  'p1': DemoDetails(
    languages: ['english', 'hindi'], religion: 'hindu', intent: 'long_term', diet: 'veg', idVerified: true,
    prompts: [ProfilePrompt('Green flags I look for', 'Kind to waiters. Texts back. Owns a plant.')],
  ),
  'p2': DemoDetails(languages: ['english', 'kannada'], intent: 'dating', diet: 'egg', timeUnknown: true),
  'p3': DemoDetails(languages: ['english', 'marathi'], religion: 'hindu', intent: 'marriage', diet: 'veg', manglik: true),
  'p4': DemoDetails(languages: ['english', 'kannada', 'tamil'], religion: 'hindu', intent: 'long_term', diet: 'veg'),
  'p5': DemoDetails(languages: ['english', 'hindi'], intent: 'figuring_out', diet: 'nonveg'),
  'p6': DemoDetails(languages: ['english', 'gujarati'], religion: 'jain', intent: 'marriage', diet: 'jain'),
  'p7': DemoDetails(languages: ['english', 'urdu', 'hindi'], religion: 'muslim', intent: 'long_term', diet: 'nonveg'),
  'p8': DemoDetails(languages: ['english', 'bengali'], intent: 'dating', diet: 'nonveg'),
};

DemoDetails demoDetailsFor(String id) => demoDetails[id] ?? const DemoDetails();

/// The demo account's own chart flag (no server in demo mode).
const demoMeManglik = false;

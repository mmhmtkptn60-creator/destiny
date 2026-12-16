import 'dart:convert';
import 'dart:math';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:destiny/models/answer_category.dart';

/// Provides oracle-style answers for free-tier users.
///
/// - 300 unique answers across 5 categories (60 each).
/// - Personalized variants injected when name/zodiac are available.
/// - Repetition prevention: never repeats an answer within the last 20 shown.
/// - Truly random selection via dart:math Random (not time-seeded modulo).
class AnswerPoolService {
  static final AnswerPoolService _instance = AnswerPoolService._internal();
  factory AnswerPoolService() => _instance;
  AnswerPoolService._internal();

  static const String _recentKey = 'recent_free_answers';
  static const int _maxRecent = 20;

  // ─── Public API ───────────────────────────────────────────────────────────

  /// Returns a single oracle answer, never repeating within the last 20 shown.
  /// Pass [category] to restrict answers to a specific theme (optional).
  Future<String> getAnswer({AnswerCategory? category}) async {
    final prefs = await SharedPreferences.getInstance();

    // Personalisation data
    final name = prefs.getString('user_name');
    final zodiac = deriveZodiac(prefs.getString('user_birthday'));
    final firstName =
        (name != null && name.isNotEmpty) ? name.split(' ').first : null;

    // Build candidate pool
    final List<String> pool = [
      ...(category != null ? _pools[category]! : _pools.values.expand((l) => l)),
      if (zodiac != null) ..._zodiacAnswers(zodiac),
      if (firstName != null) ..._nameAnswers(firstName),
    ];

    // Repetition prevention
    final recent = _loadRecent(prefs);
    final available = pool.where((a) => !recent.contains(a)).toList();
    final candidates = available.isNotEmpty ? available : pool;

    // Genuinely random selection
    final selected = candidates[Random().nextInt(candidates.length)];

    // Save to recent window
    final updated = [selected, ...recent];
    if (updated.length > _maxRecent) updated.removeRange(_maxRecent, updated.length);
    await prefs.setString(_recentKey, json.encode(updated));

    return selected;
  }

  // ─── Internal helpers ─────────────────────────────────────────────────────

  List<String> _loadRecent(SharedPreferences prefs) {
    try {
      final raw = prefs.getString(_recentKey);
      if (raw == null) return [];
      return List<String>.from(json.decode(raw) as List);
    } catch (_) {
      return [];
    }
  }

  /// Western zodiac sign for an ISO-8601 birthday string, or null.
  static String? deriveZodiac(String? birthdayStr) {
    if (birthdayStr == null) return null;
    try {
      final d = DateTime.parse(birthdayStr);
      final m = d.month;
      final day = d.day;
      if ((m == 3 && day >= 21) || (m == 4 && day <= 19)) return 'Aries';
      if ((m == 4 && day >= 20) || (m == 5 && day <= 20)) return 'Taurus';
      if ((m == 5 && day >= 21) || (m == 6 && day <= 20)) return 'Gemini';
      if ((m == 6 && day >= 21) || (m == 7 && day <= 22)) return 'Cancer';
      if ((m == 7 && day >= 23) || (m == 8 && day <= 22)) return 'Leo';
      if ((m == 8 && day >= 23) || (m == 9 && day <= 22)) return 'Virgo';
      if ((m == 9 && day >= 23) || (m == 10 && day <= 22)) return 'Libra';
      if ((m == 10 && day >= 23) || (m == 11 && day <= 21)) return 'Scorpio';
      if ((m == 11 && day >= 22) || (m == 12 && day <= 21)) return 'Sagittarius';
      if ((m == 12 && day >= 22) || (m == 1 && day <= 19)) return 'Capricorn';
      if ((m == 1 && day >= 20) || (m == 2 && day <= 18)) return 'Aquarius';
      return 'Pisces';
    } catch (_) {
      return null;
    }
  }

  List<String> _zodiacAnswers(String z) => [
        'The stars of $z guide you — trust the path that feels most like home.',
        'As a $z soul, your instincts rarely fail you. Listen to them now.',
        'The cosmic energy surrounding $z speaks clearly: patience brings reward.',
        '$z\'s ruling force whispers that the answer lies closer than you think.',
        'The universe has marked this moment for you, dear $z. Step forward.',
      ];

  List<String> _nameAnswers(String n) => [
        'The cosmos have heard you, $n. Your journey unfolds exactly as it should.',
        'Dear $n, the stars align in ways you cannot yet see — but they do align.',
        'The universe speaks to $n today: what feels heavy will soon become light.',
      ];

  // ─── Answer pools ─────────────────────────────────────────────────────────

  final Map<AnswerCategory, List<String>> _pools = {
    // ── LOVE ─────────────────────────────────────────────────────────────────
    AnswerCategory.love: [
      'The heart knows before the mind catches up.',
      'What is meant to last cannot be shaken by silence.',
      'Love that is real does not need to be forced.',
      'Some people arrive in your life to stay; others arrive to teach.',
      'The answer you seek in another lives within your own clarity first.',
      'A door that keeps closing is not meant to be opened.',
      'What you fear losing reveals what you already have.',
      'Two paths that align will always find each other again.',
      'The connection you doubt most may be the one that endures.',
      'Not every ending is a failure; some are a graduation.',
      'What the heart chooses quietly is rarely wrong.',
      'Distance reveals what closeness can hide.',
      'The deepest love begins with the softest question.',
      'What you pour into another returns to you in unexpected forms.',
      'Some answers wait at the end of patience.',
      'The bond that survives silence is stronger than you know.',
      'Timing is the invisible third partner in every relationship.',
      'Let go of what no longer grows; hold what still reaches for light.',
      'A love that asks you to diminish yourself is not love.',
      'The question is not whether they are worthy — it is whether you believe you are.',
      'Trust returns in its own season, like everything that matters.',
      'What feels uncertain may simply be unfamiliar — give it time.',
      'The heart never forgets what the mind tries to release.',
      'Separate paths sometimes lead to the same destination.',
      'Hold what is given freely; release what must be held by force.',
      'The answer lies in how you feel when they are not there.',
      'Love that asks nothing of you also offers nothing in return.',
      'A wound that keeps opening is a wound that still needs attention.',
      'What blooms slowly blooms longer.',
      'The loudest declarations are sometimes the least reliable.',
      'Some connections skip the stage of doubt entirely — notice those.',
      'What you are searching for in another, you are also developing in yourself.',
      'The silence between two people says more than their loudest argument.',
      'Not all love is meant to be romantic; some is meant to be eternal.',
      'Clarity comes to those who stop asking and start listening.',
      'Two flames that belong together will always recognize each other.',
      'What you resist in love is usually what you need most.',
      'A relationship built on truth requires nothing else to stand.',
      'The moment you stop chasing is often the moment things begin.',
      'Not every open door is an invitation to stay.',
      'What sustains you quietly is worth more than what dazzles you loudly.',
      'The question is not if they love you — it is whether this love serves you.',
      'A chapter that keeps reopening has not yet been fully lived.',
      'Separation and distance are not the same thing.',
      'The one who stays when it is hard is telling you everything.',
      'What the eyes avoid, the soul already knows.',
      'Love without respect is decoration without a wall.',
      'Some answers arrive only after you stop asking.',
      'The connection that confuses you most is asking you to grow.',
      'Not all storms damage — some clear the path.',
      'What feels like an end is often a reorientation.',
      'A heart that is open cannot be truly lost.',
      'The love you withhold from yourself shapes everything else.',
      'Two people who belong together do not need to be told.',
      'What lingers in your mind after the door closes is worth examining.',
      'The clearest sign is the one you keep explaining away.',
      'Love is not the feeling — it is the choice made after the feeling fades.',
      'A question repeated daily has already found its answer.',
      'What you are waiting for will not arrive until you stop waiting.',
      'The relationship that asks you to be less is already asking you to leave.',
    ],

    // ── CAREER ───────────────────────────────────────────────────────────────
    AnswerCategory.career: [
      'The work that frightens you most is the work that matters most.',
      'A path chosen by others will always feel borrowed.',
      'The opportunity in front of you may be disguised as difficulty.',
      'What you practice in private becomes your power in public.',
      'The door that seems locked is waiting for the right question.',
      'A position that shrinks you is not a position — it is a cage.',
      'Your instinct about this has been correct from the beginning.',
      'Patience and preparation make luck possible.',
      'The risk you are afraid to take is usually the one worth taking.',
      'What you build slowly cannot be taken quickly.',
      'A crowded field still has room for someone who does it differently.',
      'The work that feels like play is rarely work at all.',
      'Your hesitation is not weakness — it is intelligence gathering more data.',
      'What others do easily may not be what you are called to do.',
      'A title means less than the meaning you bring to it.',
      'The moment you commit, resources begin to appear.',
      'Not every delay is a denial — some are preparation.',
      'Your greatest professional strength is not yet fully used.',
      'The comparison that wounds you most points to a desire worth pursuing.',
      'A decision delayed is not always a decision avoided.',
      'What you know without training has value beyond what you know with it.',
      'The right environment changes everything — do not underestimate it.',
      'A step backward taken consciously is still forward movement.',
      'The recognition you seek will follow the contribution you make.',
      'What is built with integrity outlasts what is built with urgency.',
      'Not all success arrives on schedule — some arrives exactly on time.',
      'The path that looks impossible has already been walked by someone who doubted first.',
      'Your greatest challenge in this field contains your greatest lesson.',
      'What you are qualified for and what you are meant for are not always the same.',
      'A closed chapter was closed for a reason — resist reopening it.',
      'The skill others overlook in you is the one that will define you.',
      'Certainty is a luxury; forward movement is available now.',
      'What feels like starting over is usually starting correctly.',
      'A collaborator lost is sometimes a direction gained.',
      'The question is not whether you can — it is whether you will.',
      'Small consistent actions are more powerful than dramatic single efforts.',
      'What no longer challenges you no longer changes you.',
      'The answer about your career already lives in the work you do at midnight.',
      'A reputation built quietly is the most durable kind.',
      'Not every mentor appears as a teacher — some appear as obstacles.',
      'The thing you are most afraid to attempt is the most likely to succeed.',
      'What excites you at the idea level is worth testing at the real level.',
      'A plateau is not the end; it is the floor of the next level.',
      'The work that requires all of you is the work that gives all back.',
      'What you tolerate defines the ceiling of what you will achieve.',
      'A role that uses only half your capacity is costing you the other half.',
      'The path forward is rarely obvious at the start — it reveals itself to those who move.',
      'Not every opportunity with your name on it belongs to your current chapter.',
      'What you invest in learning now will compound for years.',
      'A bold move made from clarity is not reckless — it is necessary.',
      'The voice that says not yet and the voice that says not ever are not the same voice.',
      'Your next chapter requires you to leave something from this one behind.',
      'The problem you are best at solving is the career you are looking for.',
      'What thrives under pressure reveals what was always capable.',
      'A position that cannot grow with you will eventually grow past you.',
      'The opportunity disguised as inconvenience is still an opportunity.',
      'Not all open doors lead where they appear to lead — enter slowly.',
      'What the numbers cannot measure is sometimes the most valuable asset you have.',
      'The hardest part of your professional journey is already behind you.',
      'A vision that remains only in your head cannot be built by anyone.',
    ],

    // ── MONEY ────────────────────────────────────────────────────────────────
    AnswerCategory.money: [
      'What you spend your attention on, you will spend your money on.',
      'Abundance is not what you hold — it is what you allow to flow.',
      'The opportunity that appears risky may simply appear unfamiliar.',
      'A decision made from fear is rarely a sound financial decision.',
      'What you consistently invest in will consistently return — in some form.',
      'The money you seek is already in motion; your task is to align with it.',
      'Not every apparent loss is a loss — some are a redirection.',
      'A small amount treated with respect multiplies; a large amount treated carelessly disappears.',
      'The answer is not in more — it is in different.',
      'What you undervalue, others will purchase from you cheaply.',
      'A habit of patience around money creates opportunities invisible to the impatient.',
      'The wealth that lasts is built slowly and deliberately.',
      'Not all that glitters is solid — look for what endures.',
      'What you avoid knowing about your finances is costing you more than you know.',
      'A moment of restraint today creates space for abundance tomorrow.',
      'The number you are afraid to see is the number you most need to face.',
      'What flows toward you will also flow away if the vessel has no integrity.',
      'A risk calculated in full is different from a risk ignored.',
      'The answer you seek about money is often an answer about worth.',
      'Not every expense is a cost — some are investments in future capacity.',
      'What you rush toward financially, you will often rush past.',
      'A closed door in one financial avenue often redirects to a better one.',
      'The discipline you build now will choose your options later.',
      'What feels like scarcity is often a signal to look differently, not less.',
      'A deal that must be decided this minute is a deal worth questioning.',
      'The financial decision you have been postponing has already made itself.',
      'What others say cannot be done financially has been done before — quietly.',
      'A foundation built on solid decisions holds more than one built on fortunate ones.',
      'The answer about whether to proceed lies in what you can afford to lose.',
      'Not all that you have saved will be kept — but all that you have learned cannot be taken.',
      'What you are owed and what will arrive are sometimes the same thing on different timelines.',
      'A partnership that looks promising financially should also look promising ethically.',
      'The cost of inaction is not always visible — but it is always real.',
      'What arrives easily often departs the same way.',
      'A financial path chosen by the crowd is rarely the most prosperous for the individual.',
      'The number that troubles you is the number asking for your attention, not your avoidance.',
      'Not every gain is progress — examine what it requires of you in return.',
      'What you believe about money is the first thing determining how much of it you have.',
      'A sacrifice made now for greater stability is rarely a sacrifice at all.',
      'The financial answer you seek has been visible to you — you have simply been looking away.',
      'Not all that you give will be returned — but what is given generously always returns.',
      'What thrives in difficult seasons is built for all seasons.',
      'A patient investor outlasts a brilliant one who cannot wait.',
      'The answer about money is always also an answer about values.',
      'What you spend on comfort today may be borrowed from your future freedom.',
      'A windfall without wisdom is temporary; wisdom without a windfall is permanent.',
      'The financial fear you carry is rarely about the money itself.',
      'Not every open hand is offering freely — look at what it expects in return.',
      'What you build in small pieces cannot be lost in a single moment.',
      'A change in financial direction is not failure — it is navigation.',
      'The resource you are overlooking is the one already in your possession.',
      'What you negotiate for yourself sets the floor for what others will offer.',
      'A financial goal without a written form is a wish, not a plan.',
      'The discipline to say no now purchases the freedom to say yes later.',
      'Not every closed financial chapter is a loss — some are completions.',
      'What flows through your hands more easily than it stays reveals something important.',
      'A single financial decision made clearly is worth a thousand made anxiously.',
      'The question is not whether you have enough — it is whether you have clarity.',
      'What you delay deciding has already begun to decide itself.',
      'A door that opens only when money is present is a door worth examining carefully.',
    ],

    // ── EDUCATION ────────────────────────────────────────────────────────────
    AnswerCategory.education: [
      'The knowledge you resist most is often the knowledge that will free you.',
      'A credential proves you arrived at the door — wisdom is what you do inside.',
      'What you learn from failure cannot be taught in any other way.',
      'The path of study that feels heavy was chosen for the wrong reason.',
      'A teacher who challenges you is a teacher who believes in your capacity.',
      'What you already know is the foundation — not the ceiling.',
      'The answer to whether you belong in this field lives in your curiosity, not your grades.',
      'A discipline studied deeply transforms the way you see everything else.',
      'What cannot be learned in a classroom is waiting in experience.',
      'The question is not whether you are smart enough — it is whether you are curious enough.',
      'A field that bores you in the first year will exhaust you in the tenth.',
      'What you choose to study is also choosing a way of thinking.',
      'The lesson that keeps appearing has not yet been absorbed.',
      'A detour in your education is sometimes the most direct path.',
      'What you memorize fades; what you understand stays.',
      'The doors that studying opens are rarely the ones you were told to look for.',
      'A question asked clearly is already half answered.',
      'What you learn out of genuine interest will be remembered without effort.',
      'The path forward in your education requires a choice, not more information.',
      'A gap in knowledge is simply an invitation to learn — not an indictment.',
      'What is difficult to grasp now will feel obvious in a year — if you persist.',
      'The comparison to others in your program is the least useful data available to you.',
      'A slower pace that leads to mastery outperforms a faster pace that leads to confusion.',
      'What you are drawn to studying in your free time may be telling you something important.',
      'The degree matters less than what it changes in how you think.',
      'A question your professors cannot answer is where the real learning begins.',
      'What you resist in the curriculum often reveals an unexamined belief about yourself.',
      'The most important thing education can offer is not information — it is a way of asking.',
      'A change of direction in your studies is not failure — it is accuracy.',
      'What you build intellectually is yours in a way that nothing else can be.',
      'The subject that makes time disappear is worth more of your time.',
      'A foundation built carefully supports everything that follows — do not rush it.',
      'What you are about to learn will make something else make sense.',
      'The answer about which path to study lives in which question you cannot stop asking.',
      'A qualification gained is a door unlocked — it still requires you to walk through.',
      'What your mentors see in you and what you see in yourself are not yet the same.',
      'The right institution matters far less than the right intention.',
      'A year spent studying deeply is not a year behind — it is a year ahead.',
      'What you choose not to learn is as significant as what you choose to learn.',
      'The obstacle in your academic path contains the lesson it was placed there to teach.',
      'A question that haunts you between classes is a research project waiting to begin.',
      'What feels like starting over in education is often starting honestly.',
      'The discipline required to finish what you started will outlast the degree itself.',
      'Not every credential leads to its stated destination — your path may be a shortcut.',
      'What you learn in the margins is sometimes more important than what is in the center.',
      'A mind that cannot be still cannot learn — begin there.',
      'The course that changes you is not always the one you expected it to be.',
      'What others have mastered before you is proof that mastery is possible.',
      'A period of confusion in your learning is not failure — it is the mind reorganizing itself.',
      'The question of which institution to attend is smaller than the question of what you will do when you leave.',
      'What you study formally and what you teach yourself informally will eventually merge.',
      'A subject studied for status alone will teach you only the limits of status.',
      'The examination of your own thinking is the education beneath every education.',
      'What cannot be found in books has been waiting in the conversations you are afraid to begin.',
      'A degree completed is not the end of learning — it is permission to begin it differently.',
      'The intellectual risk worth taking scares and excites you simultaneously.',
      'What you are willing to be wrong about is the measure of how much you will eventually understand.',
      'A period away from formal study can teach what years inside it could not.',
      'The most dangerous assumption in education is that the answer is already known.',
      'What you are learning now is preparation for a question you have not yet been asked.',
    ],

    // ── PERSONAL GROWTH ──────────────────────────────────────────────────────
    AnswerCategory.personalGrowth: [
      'The version of you that hesitates is the version being asked to grow.',
      'What you keep returning to in your thoughts is where the work remains.',
      'A comfort zone that no longer challenges you has become a ceiling.',
      'What you cannot change in others you are being invited to examine in yourself.',
      'The change you want in your life requires a change in what you are willing to do.',
      'A season of stillness is not a season of stagnation — it is one of preparation.',
      'What frightens you about changing is less dangerous than what staying the same is costing you.',
      'The self you are becoming is not visible yet — but it is already forming.',
      'A boundary set clearly is not an act of closure — it is an act of honesty.',
      'What you have outgrown will feel smaller and smaller — this is the sign to move.',
      'The patterns that repeat in your life are not accidents — they are signals.',
      'A difficult feeling fully felt passes more quickly than one half-felt.',
      'What you are holding onto is holding you in place.',
      'The version of yourself you admire is available to you now, not later.',
      'A day spent in genuine effort is never a day lost, even when the result is invisible.',
      'What you say to yourself when no one is listening shapes everything else.',
      'The path you are on is more aligned than it appears from where you stand.',
      'A question asked of yourself honestly is the beginning of every transformation.',
      'What others think of your choices is their reflection, not your instruction.',
      'The strength you will need tomorrow is being built in today\'s difficulty.',
      'A repeated mistake is a question you have not yet answered honestly.',
      'What you allow to continue in your life is also what you have chosen.',
      'The growth you cannot see is still growth — trust the process beneath the surface.',
      'A season of confusion is often a season of reorganization.',
      'What feels like losing yourself is sometimes finding what was never truly you.',
      'The answer to your most persistent question lives in your most consistent action.',
      'A hard conversation postponed grows heavier with each passing day.',
      'What you envy in others is a map of what you have not yet allowed yourself to want.',
      'The goal that frightens you most is the goal most aligned with your true direction.',
      'A decision made from who you are becoming is wiser than one made from who you have been.',
      'What you cannot forgive is the part of you that requires the most attention.',
      'The version of your life you secretly want is not impossible — it simply requires honesty.',
      'A day of rest is not a day of retreat — it is a necessary part of movement.',
      'What you compare yourself to reveals the standard you believe you should meet.',
      'The most significant change in your life will begin with the smallest daily decision.',
      'A truth you have been avoiding is available to you whenever you are ready.',
      'What no longer serves you is simply waiting for your permission to leave.',
      'The feeling that you are behind is a story, not a measurement.',
      'A single honest conversation with yourself changes more than months of avoidance.',
      'What you are building in silence is often the most important thing you are building.',
      'The habit that feels small is either building or destroying — nothing in between.',
      'A relationship with yourself on firmer ground changes every other relationship.',
      'What you ask of others you must also ask of yourself.',
      'The thing you keep putting off is quietly defining your limits.',
      'A version of you that never fails is a version that never attempts.',
      'What the hardest period of your life taught you cannot be unlearned.',
      'The question is not whether you are enough — the question is whether you believe it.',
      'A dream returned to consistently is not a fantasy — it is a direction.',
      'What you are not saying out loud is having the loudest effect on your life.',
      'The work on yourself is never complete — that is not a flaw; that is the design.',
      'A moment of genuine stillness is worth more than a day of anxious motion.',
      'What you resist about your own nature will persist until you accept it.',
      'The life you are afraid to live is often the life you were meant to live.',
      'A small step taken honestly is worth more than a large one taken in performance.',
      'What feels like a setback in your growth is the growth itself — reframe it.',
      'The clarity you seek comes not from more thinking but from more honesty.',
      'A person who knows their values makes decisions quickly and easily.',
      'What you practice daily is who you become — choose what you practice.',
      'The most courageous thing you can do is continue when no one is watching.',
      'A year from now, the choice you keep delaying will be the one you most wish you had made.',
    ],
  };
}

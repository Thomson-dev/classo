class OnboardingPageData {
  final String tag;
  final String title;
  final String description;
  final String imagePath;
  final bool hasWarningCard;

  const OnboardingPageData({
    required this.tag,
    required this.title,
    required this.description,
    required this.imagePath,
    this.hasWarningCard = false,
  });

  static List<OnboardingPageData> get pages {
    return const [
      OnboardingPageData(
        tag: 'MAKE ROOM FOR YOUR WEEK',
        title: 'Your timetable,\nall together.',
        description:
            'Keep classes, rooms and free time in one color-coded week. Less juggling. More breathing room.',
        imagePath: 'assets/Feature.png',
      ),
      OnboardingPageData(
        tag: 'A LITTLE HEADS-UP',
        title: 'Less last-minute.\nMore on time.',
        description:
            'Get a nudge before class, with the time and room right there. You choose how early we remind you.',
         imagePath: 'assets/Feature.png',
      ),
      OnboardingPageData(
        tag: 'MAKE ROOM TO FOCUS',
        title: 'Be in class.\nNot in your phone.',
        description:
            'Schedule Android Do Not Disturb to start and end with your classes. Stay present, on your terms.',
         imagePath: 'assets/Feature.png',
        hasWarningCard: true,
      ),
    ];
  }
}


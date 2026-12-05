enum WhiteRoomStep {
  move('MOVE', 'Walk to the blue marker. Use the stick, WASD, or arrow keys.'),
  meet('MEET PING', 'Walk up to Ping. Tap the action button or press E.'),
  supplies('COLLECT CABLES', 'Follow the marker to the Supply Cabinet.'),
  link(
    'BUILD A LINK',
    'Open the Practice Rack. Check power and connect the computer.',
  ),
  address(
    'SET AN IP ADDRESS',
    'Open the Practice Rack and set the computer’s IPv4 address.',
  ),
  test(
    'TEST THE CONNECTION',
    'Open the Practice Rack and send a ping to the server.',
  ),
  exit(
    'GO TO CAMPUS',
    'Follow the marker to the Main Gate. Tap the action button or press E.',
  );

  const WhiteRoomStep(this.title, this.prompt);

  static const folder = 'rooms/tutorial_white_room';
  static const start = (7.0, 9.4);
  static const movementTarget = (7.0, 6.2);
  static const bounds = [0.3, 0.3, 13.7, 11.7];

  final String title;
  final String prompt;

  bool get usesRack => this == link || this == address || this == test;
}

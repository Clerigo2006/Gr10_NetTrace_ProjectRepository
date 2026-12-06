enum CampusTourStop {
  ping('Meet Ping by the main walkway for a campus tour.'),
  marco('Follow Ping’s blue route to meet Engr. Marco at the BSIT Building.'),
  entrance('Enter the BSIT Building through the front door.'),
  helpDesk('Use the HELP door to reach the Help Desk.'),
  firstLesson('Tap Start Lesson to begin at the Help Desk.'),
  hall('Take the HALL door back to the main corridor.'),
  firstFloor('Take the elevator to the first floor.'),
  campus('Use Exit to return to campus.');

  const CampusTourStop(this.prompt);
  final String prompt;
}

/// Represents a single action the AI wants to perform on the device.
class AutomationAction {
  final String type; // tap, swipe, type, done, back, home, launch_app
  final int? x;
  final int? y;
  final int? startX;
  final int? startY;
  final int? endX;
  final int? endY;
  final String? text;
  final String? summary;
  final String? packageName; // for launch_app action

  const AutomationAction({
    required this.type,
    this.x,
    this.y,
    this.startX,
    this.startY,
    this.endX,
    this.endY,
    this.text,
    this.summary,
    this.packageName,
  });

  factory AutomationAction.fromJson(Map<String, dynamic> json) {
    return AutomationAction(
      type: json['action'] as String,
      x: json['x'] as int?,
      y: json['y'] as int?,
      startX: json['startX'] as int?,
      startY: json['startY'] as int?,
      endX: json['endX'] as int?,
      endY: json['endY'] as int?,
      text: json['text'] as String?,
      summary: json['summary'] as String?,
      packageName: json['package'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'action': type,
        if (x != null) 'x': x,
        if (y != null) 'y': y,
        if (startX != null) 'startX': startX,
        if (startY != null) 'startY': startY,
        if (endX != null) 'endX': endX,
        if (endY != null) 'endY': endY,
        if (text != null) 'text': text,
        if (summary != null) 'summary': summary,
        if (packageName != null) 'package': packageName,
      };

  @override
  String toString() {
    switch (type) {
      case 'tap':
        return 'Tap at ($x, $y)';
      case 'swipe':
        return 'Swipe from ($startX, $startY) to ($endX, $endY)';
      case 'type':
        return 'Type: "$text"';
      case 'done':
        return 'Done: $summary';
      case 'back':
        return 'Press Back';
      case 'home':
        return 'Press Home';
      case 'launch_app':
        return 'Launch app: $packageName';
      case 'wait':
        return 'Waiting for screen to load';
      default:
        return 'Unknown action: $type';
    }
  }
}

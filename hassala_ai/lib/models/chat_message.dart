enum ChatRole { user, coach }

class ChatMessage {
  final ChatRole role;
  final String text;
  final DateTime at;
  ChatMessage({required this.role, required this.text, DateTime? at})
      : at = at ?? DateTime.now();
  bool get isUser => role == ChatRole.user;
}

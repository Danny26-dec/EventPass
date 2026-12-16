import 'package:flutter/foundation.dart';

import '../../../core/errors/error_message.dart';

/// Una persona con reserva activa en el evento.
class Participant {
  const Participant({required this.userId, this.reservedAt});
  final String userId;
  final DateTime? reservedAt;
}

/// Estado de "Personas inscritas" de un evento del organizador.
class ParticipantsViewModel extends ChangeNotifier {
  ParticipantsViewModel({required this._loadParticipants});

  final Future<List<Participant>> Function() _loadParticipants;

  List<Participant> participants = const [];
  bool isLoading = false;
  String? errorMessage;

  Future<void> load() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      participants = await _loadParticipants();
    } catch (error) {
      errorMessage = userMessage(
        error,
        fallback: 'No se pudieron cargar las inscripciones.',
      );
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}

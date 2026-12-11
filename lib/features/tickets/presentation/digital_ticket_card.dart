import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../data/digital_tickets_repository.dart';

class DigitalTicketCard extends StatelessWidget {
  const DigitalTicketCard({required this.ticket, super.key});
  final DigitalTicket ticket;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(ticket.eventTitle, style: Theme.of(context).textTheme.titleLarge, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text('${ticket.venue}\n${ticket.startsAt.day}/${ticket.startsAt.month}/${ticket.startsAt.year}', textAlign: TextAlign.center),
            const SizedBox(height: 18),
            if (ticket.status == 'reserved')
              QrImageView(data: ticket.qrPayload, size: 184, semanticsLabel: 'Código de entrada para ${ticket.eventTitle}')
            else
              const Text('Esta reserva está cancelada.'),
            const SizedBox(height: 10),
            Text('Entrada gratuita · ${ticket.status == 'reserved' ? 'Vigente' : 'Cancelada'}', style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 6),
            Text('La validación de acceso requiere confirmar esta entrada en EventPass.', style: Theme.of(context).textTheme.bodySmall, textAlign: TextAlign.center),
          ]),
        ),
      );
}

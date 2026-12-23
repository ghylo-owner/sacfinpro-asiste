// SacfinPro Asiste: chat (fondo, burbujas, entrada, botón de enviar y cabecera).
// 1.7.1: colores lisos; burbuja azul pastel para soporte y verde pastel para el cliente.
// Solo dibuja: chat_page.dart y overlay.dart lo llaman con ganchos de una línea.
// Código propio sobre RustDesk 1.5.4, misma licencia AGPL-3.0.

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'asiste_orbe.dart';

const Color _azul = Color(0xFF005FA4);
const Color _ambar = Color(0xFFF59E0B);

/// Fondo liso del área de mensajes.
BoxDecoration asisteChatFondo() =>
    const BoxDecoration(color: Color(0xFFF7FAFD));

/// Burbuja: el color depende de quién escribe ([soporte] o cliente) y es el mismo
/// en los dos equipos; [propio] solo decide hacia qué lado va la punta.
BoxDecoration asisteBurbuja({required bool soporte, required bool propio}) =>
    BoxDecoration(
      color: soporte ? const Color(0xFFD6E8F8) : const Color(0xFFDDF1D6),
      border: Border.all(
          color: soporte ? const Color(0xFFB3D2EE) : const Color(0xFFB9DDAD)),
      borderRadius: BorderRadius.only(
        topLeft: const Radius.circular(16),
        topRight: const Radius.circular(16),
        bottomLeft: Radius.circular(propio ? 16 : 4),
        bottomRight: Radius.circular(propio ? 4 : 16),
      ),
    );

/// Caja donde se escribe el mensaje.
InputDecoration asisteChatEntrada(String pista) => InputDecoration(
      isDense: true,
      hintText: pista,
      hintStyle: const TextStyle(color: Color(0xFF94A3B8)),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
      prefixIcon: const Icon(Icons.emoji_emotions_outlined,
          color: _ambar, size: 20),
      prefixIconConstraints: const BoxConstraints(minWidth: 38),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(22),
        borderSide: const BorderSide(color: Color(0xFFB9D8F7), width: 1.5),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(22),
        borderSide: const BorderSide(color: _azul, width: 1.5),
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(22),
        borderSide: const BorderSide(color: Color(0xFFB9D8F7), width: 1.5),
      ),
    );

/// Barra inferior donde va la caja de texto.
BoxDecoration asisteChatBarraEntrada() => BoxDecoration(
      color: Colors.white.withOpacity(.75),
      border: const Border(top: BorderSide(color: Color(0xFFDCE7F5))),
    );

/// Botón redondo de enviar.
class AsisteBotonEnviar extends StatelessWidget {
  final VoidCallback alEnviar;
  const AsisteBotonEnviar({Key? key, required this.alEnviar}) : super(key: key);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(left: 8),
        child: AsisteOrbe(
            icono: Icons.send_outlined,
            color: AsisteColores.verde,
            lado: 40,
            alPulsar: alEnviar),
      );
}

/// Texto y hora dentro de la burbuja.
class AsisteTextoMensaje extends StatelessWidget {
  final String texto;
  final DateTime hora;
  final bool propio;
  const AsisteTextoMensaje(
      {Key? key, required this.texto, required this.hora, required this.propio})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment:
          propio ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Text(texto,
            style: const TextStyle(
                color: Color(0xFF1E293B), fontSize: 14, height: 1.3)),
        const SizedBox(height: 3),
        Row(mainAxisSize: MainAxisSize.min, children: [
          Text('${hora.hour}:${hora.minute.toString().padLeft(2, '0')}',
              style: const TextStyle(color: Color(0xFF64748B), fontSize: 9.5)),
          if (propio) ...[
            const SizedBox(width: 3),
            const Icon(Icons.done_all, size: 12, color: Color(0xFF64748B)),
          ],
        ]),
      ],
    );
  }
}

/// Aviso cuando todavía no hay mensajes.
class AsisteChatVacio extends StatelessWidget {
  const AsisteChatVacio({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 70),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const AsisteOrbe(
                icono: Icons.forum_outlined,
                color: AsisteColores.azul,
                lado: 64),
            const SizedBox(height: 12),
            const Text('Escriba aquí su mensaje',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1E3A5F))),
            const SizedBox(height: 4),
            const Text(
                'El técnico y usted pueden conversar mientras dure la sesión.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
          ]),
        ),
      ),
    );
  }
}

/// Cabecera azul lisa del chat. Con [alCerrar] muestra la X; con [enfocado]
/// se atenúa cuando la ventana flotante no tiene el foco.
class AsisteChatCabecera extends StatelessWidget {
  final String titulo;
  final VoidCallback? alCerrar;
  final RxBool? enfocado;
  const AsisteChatCabecera(
      {Key? key, required this.titulo, this.alCerrar, this.enfocado})
      : super(key: key);

  Widget _contenido(double opacidad) => Container(
        height: 40,
        padding: const EdgeInsets.only(left: 12, right: 4),
        color: _azul.withOpacity(opacidad),
        child: Row(children: [
          const AsisteOrbe(
              icono: Icons.chat_bubble_outline_rounded,
              color: AsisteColores.verde,
              lado: 26),
          const SizedBox(width: 8),
          Expanded(
            child: Text(titulo,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 14)),
          ),
          if (alCerrar != null)
            IconButton(
              tooltip: 'Cerrar',
              splashRadius: 16,
              iconSize: 18,
              onPressed: alCerrar,
              icon: const Icon(Icons.close_rounded, color: Colors.white),
            )
          else
            const SizedBox(width: 8),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final e = enfocado;
    if (e == null) return _contenido(1);
    return Obx(() => _contenido(e.value ? 1 : .6));
  }
}

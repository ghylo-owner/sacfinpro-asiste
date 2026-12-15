// SacfinPro Asiste 1.6: chat colorido (fondo, burbujas, entrada, botón de enviar y cabecera).
// Solo dibuja: chat_page.dart y overlay.dart lo llaman con ganchos de una línea.
// Código propio sobre RustDesk 1.5.4, misma licencia AGPL-3.0.

import 'package:flutter/material.dart';
import 'package:get/get.dart';

const Color _azul = Color(0xFF005FA4);
const Color _azulClaro = Color(0xFF2E8BE6);
const Color _verde = Color(0xFF3F9A2C);
const Color _verdeClaro = Color(0xFF6CC04A);
const Color _naranja = Color(0xFFF97316);
const Color _ambar = Color(0xFFF59E0B);
const Color _morado = Color(0xFF7C3AED);

/// Fondo del área de mensajes: degradado suave cielo → lila → menta.
BoxDecoration asisteChatFondo() => const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFE6F2FF), Color(0xFFF1EBFF), Color(0xFFE7F7EA)],
      ),
    );

/// Burbuja de mensaje: azul para lo que escribo yo, verde para la otra parte.
BoxDecoration asisteBurbuja(bool propio) => BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: propio ? [_azul, _azulClaro] : [_verde, _verdeClaro],
      ),
      borderRadius: BorderRadius.only(
        topLeft: const Radius.circular(16),
        topRight: const Radius.circular(16),
        bottomLeft: Radius.circular(propio ? 16 : 4),
        bottomRight: Radius.circular(propio ? 4 : 16),
      ),
      boxShadow: [
        BoxShadow(
            color: (propio ? _azul : _verde).withOpacity(.28),
            blurRadius: 8,
            offset: const Offset(0, 3)),
      ],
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
        borderSide: const BorderSide(color: _naranja, width: 2),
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

/// Botón redondo de enviar, naranja como el distintivo de soporte.
class AsisteBotonEnviar extends StatelessWidget {
  final VoidCallback alEnviar;
  const AsisteBotonEnviar({Key? key, required this.alEnviar}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: alEnviar,
          child: Ink(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [_ambar, _naranja],
              ),
              boxShadow: [
                BoxShadow(
                    color: _naranja.withOpacity(.35),
                    blurRadius: 8,
                    offset: const Offset(0, 3)),
              ],
            ),
            child: const Icon(Icons.send_rounded, color: Colors.white, size: 20),
          ),
        ),
      ),
    );
  }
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
                color: Colors.white, fontSize: 14, height: 1.3)),
        const SizedBox(height: 3),
        Row(mainAxisSize: MainAxisSize.min, children: [
          Text('${hora.hour}:${hora.minute.toString().padLeft(2, '0')}',
              style: const TextStyle(color: Color(0xDDFFFFFF), fontSize: 9.5)),
          if (propio) ...[
            const SizedBox(width: 3),
            const Icon(Icons.done_all, size: 12, color: Color(0xDDFFFFFF)),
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
            Container(
              width: 64,
              height: 64,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [_azulClaro, _morado],
                ),
              ),
              child: const Icon(Icons.forum_rounded,
                  color: Colors.white, size: 32),
            ),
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

/// Cabecera de colores del chat. Con [alCerrar] muestra la X; con [enfocado]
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
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [
            _azul.withOpacity(opacidad),
            _morado.withOpacity(opacidad),
            _verde.withOpacity(opacidad),
          ]),
        ),
        child: Row(children: [
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
                color: Colors.white.withOpacity(.22),
                shape: BoxShape.circle),
            child: const Icon(Icons.chat_bubble_rounded,
                size: 15, color: Colors.white),
          ),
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

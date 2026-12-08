// SacfinPro Asiste 1.2: conecta la portada del cliente con los datos del motor.
// Código propio sobre RustDesk 1.5.4, misma licencia AGPL-3.0.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher_string.dart';

import '../common.dart';
import '../models/platform_model.dart';
import '../models/server_model.dart';
import 'asiste_portada_vista.dart';
import 'asiste_ui.dart';

const String _kOpcionModoTecnico = 'asiste-modo-tecnico';

/// Verdadero: se ve la pantalla de RustDesk para el técnico (conectar a otro equipo).
/// Falso: la portada del cliente. Se recuerda en este equipo.
final RxBool asisteModoTecnico =
    (bind.mainGetLocalOption(key: _kOpcionModoTecnico) == 'Y').obs;

void asisteCambiarModo(bool tecnico) {
  asisteModoTecnico.value = tecnico;
  bind.mainSetLocalOption(key: _kOpcionModoTecnico, value: tecnico ? 'Y' : '');
}

class AsistePortada extends StatelessWidget {
  const AsistePortada({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: gFFI.serverModel,
      child: Consumer<ServerModel>(builder: (context, model, _) {
        final deUnUso = model.approveMode != 'click' &&
            model.verificationMethod != kUsePermanentPassword;
        return ValueListenableBuilder<TextEditingValue>(
          valueListenable: model.serverId,
          builder: (context, id, _) => ValueListenableBuilder<TextEditingValue>(
            valueListenable: model.serverPasswd,
            builder: (context, clave, _) {
              final texto =
                  'Mi código de soporte SacfinPro Asiste: ${asisteAgruparCodigo(id.text)}'
                  '${deUnUso ? '\nClave: ${clave.text}' : ''}';
              return AsistePortadaVista(
                codigo: id.text,
                clave: clave.text,
                claveDeUnUso: deUnUso,
                estado: const AsisteEstado(),
                version: kAsisteVersion,
                // Quieto mientras alguien está conectado: no gasta ancho de banda.
                animar: model.clients.isEmpty,
                alCopiar: () {
                  Clipboard.setData(ClipboardData(text: texto));
                  showToast(translate('Copied'));
                },
                alWhatsApp: () => launchUrlString(
                    'https://wa.me/?text=${Uri.encodeComponent(texto)}',
                    mode: LaunchMode.externalApplication),
                alNuevaClave: () => bind.mainUpdateTemporaryPassword(),
                alPedirAyuda: () => launchUrlString(asisteUrlAyuda()),
                alSoyTecnico: () => asisteCambiarModo(true),
                alCodigoFuente: () => launchUrlString(kAsisteFuente),
              );
            },
          ),
        );
      }),
    );
  }
}
